function [bestHeadways, trace] = optimizeHeadways(net, demand, baseHeadways, affectedLineNames, baselineTimes, params)
%OPTIMIZEHEADWAYS Enumerate emergency headways for affected lines.
% The search is still a finite enumeration, but candidates are now generated
% with a configurable headway step and a total extra-trips resource limit.

affectedIdx = [];
for i = 1:numel(affectedLineNames)
    idx = find(strcmp(net.lineNames, affectedLineNames{i}), 1);
    if ~isempty(idx)
        affectedIdx(end+1) = idx; %#ok<AGROW>
    end
end
affectedIdx = unique(affectedIdx);

optDemand = demand;
optBaselineTimes = baselineTimes;
sampleSize = getParam(params, 'optimizationSampleSize', inf);
if isfinite(sampleSize) && height(demand) > sampleSize
    [~, sampleOrder] = sort(demand.volume, 'descend');
    sampleIdx = sort(sampleOrder(1:sampleSize));
    optDemand = demand(sampleIdx, :);
    optBaselineTimes = baselineTimes(sampleIdx);
end

minSafeHeadway = getParam(params, 'minSafeHeadway', 1.5);
headwayStep = getParam(params, 'headwayStep', 0.5);
maxExtraTrips = getParam(params, 'maxExtraTripsPerHour', inf);

candidates = cell(numel(affectedIdx), 1);
for i = 1:numel(affectedIdx)
    l = affectedIdx(i);
    candidates{i} = buildHeadwayCandidates(baseHeadways(l), minSafeHeadway, headwayStep);
end

bestHeadways = baseHeadways(:);
bestObjective = inf;
tested = 0;
skippedResource = 0;

traceObjective = [];
traceSystemLoss = [];
traceAdjustmentCost = [];
traceDispatchCost = [];
traceTotalExtraTrips = [];
traceNoPath = [];
traceTransferExcess = [];
traceHeadways = {};

current = baseHeadways(:);
enumerate(1);

trace = struct();
trace.affectedLineIdx = affectedIdx(:);
trace.affectedLineNames = net.lineNames(affectedIdx);
trace.objective = traceObjective(:);
trace.systemLoss = traceSystemLoss(:);
trace.adjustmentCost = traceAdjustmentCost(:);
trace.dispatchCost = traceDispatchCost(:);
trace.totalExtraTrips = traceTotalExtraTrips(:);
trace.noPathPassengers = traceNoPath(:);
trace.transferExcess = traceTransferExcess(:);
trace.headways = traceHeadways(:);
trace.bestObjective = bestObjective;
trace.bestHeadways = bestHeadways;
trace.numTested = tested;
trace.numSkippedResource = skippedResource;
trace.minSafeHeadway = minSafeHeadway;
trace.headwayStep = headwayStep;
trace.maxExtraTripsPerHour = maxExtraTrips;
trace.optimizationSampleSize = height(optDemand);

    function enumerate(pos)
        [~, partialExtraTrips] = computeExtraTrips(current, baseHeadways);
        if partialExtraTrips > maxExtraTrips + 1e-9
            skippedResource = skippedResource + 1;
            return;
        end

        if pos > numel(affectedIdx)
            totalExtraTrips = partialExtraTrips;

            tested = tested + 1;
            optParams = params;
            optParams.numCandidatePaths = getParam(params, 'optimizationCandidatePaths', 1);
            optParams.congestionFeedbackIterations = getParam(params, 'optimizationFeedbackIterations', 1);
            [assignment, ~] = assignPassengers(net, optDemand, current, optBaselineTimes, optParams);
            m = simulateQueues(net, assignment, current, baseHeadways, optBaselineTimes, optParams);

            traceObjective(end+1,1) = m.objective; %#ok<AGROW>
            traceSystemLoss(end+1,1) = m.systemLoss; %#ok<AGROW>
            traceAdjustmentCost(end+1,1) = m.adjustmentCost; %#ok<AGROW>
            traceDispatchCost(end+1,1) = m.dispatchCost; %#ok<AGROW>
            traceTotalExtraTrips(end+1,1) = m.totalExtraTrips; %#ok<AGROW>
            traceNoPath(end+1,1) = m.noPathPassengers; %#ok<AGROW>
            traceTransferExcess(end+1,1) = m.transferExcess; %#ok<AGROW>
            traceHeadways{end+1,1} = current; %#ok<AGROW>

            if m.objective < bestObjective
                bestObjective = m.objective;
                bestHeadways = current;
            end
            return;
        end

        lineIdx = affectedIdx(pos);
        vals = candidates{pos};
        for v = reshape(vals, 1, [])
            current(lineIdx) = v;
            enumerate(pos + 1);
        end
        current(lineIdx) = baseHeadways(lineIdx);
    end
end

function candidates = buildHeadwayCandidates(baseHeadway, minSafeHeadway, step)
lo = max(0.1, minSafeHeadway);
hi = baseHeadway;
first = ceil(lo / step - 1e-9) * step;
candidates = first:step:hi;
if isempty(candidates) || abs(candidates(end) - hi) > 1e-9
    candidates = [candidates, hi];
end
candidates = unique(round(candidates(:) * 10) / 10)';
end

function [extraTripsByLine, totalExtraTrips] = computeExtraTrips(headways, baseHeadways)
baseFrequency = 60 ./ baseHeadways(:);
currentFrequency = 60 ./ headways(:);
extraTripsByLine = max(0, currentFrequency - baseFrequency);
totalExtraTrips = sum(extraTripsByLine);
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
