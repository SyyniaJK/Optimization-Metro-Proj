function metrics = simulateQueues(net, assignment, headways, baseHeadways, baselineTimes, params)
%SIMULATEQUEUES Evaluate service quality, queuing and system loss.

numLines = numel(net.lineNames);
lineLoads = zeros(numLines, 1);
transferLoadByStation = containers.Map('KeyType', 'char', 'ValueType', 'double');
totalPassengers = sum(assignment.volume);
servedPassengers = 0;
noPathPassengers = 0;
shuttleEdgeIds = find(strcmp(net.edgeType, 'shuttle'));
shuttleEdgeLoads = zeros(numel(shuttleEdgeIds), 1);

% First pass: aggregate loads.
for p = 1:height(assignment)
    vol = assignment.volume(p);
    if ~assignment.hasPath(p)
        noPathPassengers = noPathPassengers + vol;
        continue;
    end
    servedPassengers = servedPassengers + vol;
    usedLines = assignment.boardLines{p};
    for i = 1:numel(usedLines)
        lineLoads(usedLines(i)) = lineLoads(usedLines(i)) + vol;
    end
    transfers = assignment.transferStations{p};
    for i = 1:numel(transfers)
        key = transfers{i};
        if ~isKey(transferLoadByStation, key)
            transferLoadByStation(key) = 0;
        end
        transferLoadByStation(key) = transferLoadByStation(key) + vol;
    end
    pathEdges = assignment.pathEdges{p};
    for i = 1:numel(pathEdges)
        if pathEdges(i) > 0 && strcmp(net.edgeType{pathEdges(i)}, 'shuttle')
            idx = find(shuttleEdgeIds == pathEdges(i), 1);
            if ~isempty(idx)
                shuttleEdgeLoads(idx) = shuttleEdgeLoads(idx) + vol;
            end
        end
    end
end

if isempty(shuttleEdgeLoads)
    shuttleLoad = 0;
    shuttlePassengerSegments = 0;
else
    shuttleLoad = max(shuttleEdgeLoads);
    shuttlePassengerSegments = sum(shuttleEdgeLoads);
end

lineCapacity = params.trainCapacity * params.periodMinutes ./ headways(:);
lineExcessByLine = max(0, lineLoads - lineCapacity);
lineExcess = sum(lineExcessByLine);
lineLoadRatio = lineLoads ./ max(1, lineCapacity);
lineQueueDelay = headways(:) .* max(0, lineLoadRatio - 1);

stationNames = keys(transferLoadByStation);
stationLoads = zeros(numel(stationNames), 1);
stationExcess = zeros(numel(stationNames), 1);
stationQueueDelay = containers.Map('KeyType', 'char', 'ValueType', 'double');
stationDelayFactor = getParam(params, 'stationDelayFactor', 6);
for i = 1:numel(stationNames)
    stationLoads(i) = transferLoadByStation(stationNames{i});
    stationExcess(i) = max(0, stationLoads(i) - params.stationTransferCapacity);
    ratio = stationLoads(i) / max(1, params.stationTransferCapacity);
    stationQueueDelay(stationNames{i}) = stationDelayFactor * max(0, ratio - 1)^2;
end

shuttleCapacity = getParam(params, 'shuttleCapacity', inf);
shuttleHeadway = getParam(params, 'shuttleHeadway', 5);
shuttleExcess = max(0, shuttleLoad - shuttleCapacity);
shuttleQueueDelay = shuttleHeadway * max(0, shuttleLoad / max(1, shuttleCapacity) - 1);

totalDelay = 0;
totalEmergencyTime = 0;
totalGeneralizedTime = 0;
totalQueueDelay = 0;

% Second pass: apply congestion feedback to each served path.
for p = 1:height(assignment)
    vol = assignment.volume(p);
    if ~assignment.hasPath(p)
        continue;
    end

    congestionDelay = 0;
    usedLines = assignment.boardLines{p};
    for i = 1:numel(usedLines)
        congestionDelay = congestionDelay + lineQueueDelay(usedLines(i));
    end

    transfers = assignment.transferStations{p};
    for i = 1:numel(transfers)
        key = transfers{i};
        if isKey(stationQueueDelay, key)
            congestionDelay = congestionDelay + stationQueueDelay(key);
        end
    end

    pathEdges = assignment.pathEdges{p};
    for i = 1:numel(pathEdges)
        if pathEdges(i) > 0 && strcmp(net.edgeType{pathEdges(i)}, 'shuttle')
            congestionDelay = congestionDelay + shuttleQueueDelay;
        end
    end

    currentGeneralizedTime = assignment.generalizedTime(p) + congestionDelay;
    baseT = baselineTimes(assignment.odIndex(p));
    if isinf(baseT)
        baseT = currentGeneralizedTime;
    end
    odDelay = max(0, currentGeneralizedTime - baseT);
    totalDelay = totalDelay + vol * odDelay;
    totalEmergencyTime = totalEmergencyTime + vol * currentGeneralizedTime;
    totalGeneralizedTime = totalGeneralizedTime + vol * currentGeneralizedTime;
    totalQueueDelay = totalQueueDelay + vol * congestionDelay;
end

baseFrequency = 60 ./ baseHeadways(:);
currentFrequency = 60 ./ headways(:);
extraTripsByLine = max(0, currentFrequency - baseFrequency);
totalExtraTrips = sum(extraTripsByLine);
dispatchCost = params.eta * totalExtraTrips;
adjustmentCost = totalExtraTrips;
maxExtraTrips = getParam(params, 'maxExtraTripsPerHour', inf);
resourceFeasible = totalExtraTrips <= maxExtraTrips + 1e-9;
shuttleActivationCost = getParam(params, 'shuttleActivationCost', 0);
hasActiveShuttle = any(strcmp(net.edgeType, 'shuttle')) && shuttleLoad > 0;
shuttleCost = hasActiveShuttle * shuttleActivationCost;
noPathPenaltyMinutes = getParam(params, 'noPathPenaltyMinutes', params.gamma);
queuePenaltyWeight = getParam(params, 'queuePenaltyWeight', 0.3);
delayWeight = getParam(params, 'alpha', 1.0);
queueWeight = getParam(params, 'beta', 1.0) * queuePenaltyWeight;

systemLoss = delayWeight * totalDelay ...
    + noPathPenaltyMinutes * noPathPassengers ...
    + queueWeight * (lineExcess + sum(stationExcess) + shuttleExcess);
objective = systemLoss + dispatchCost + shuttleCost;
if ~resourceFeasible
    objective = inf;
end

metrics = struct();
metrics.totalPassengers = totalPassengers;
metrics.servedPassengers = servedPassengers;
metrics.noPathPassengers = noPathPassengers;
metrics.totalDelay = totalDelay;
metrics.totalEmergencyTime = totalEmergencyTime;
metrics.avgDelay = totalDelay / max(1, servedPassengers);
metrics.avgCongestionDelay = metrics.avgDelay;
metrics.systemLoss = systemLoss;
metrics.systemAverageLoss = systemLoss / max(1, totalPassengers);
metrics.totalGeneralizedTime = totalGeneralizedTime;
metrics.avgGeneralizedTime = totalGeneralizedTime / max(1, servedPassengers);
metrics.totalQueueDelay = totalQueueDelay;
metrics.avgQueueDelay = totalQueueDelay / max(1, servedPassengers);
metrics.lineLoads = lineLoads;
metrics.lineCapacity = lineCapacity;
metrics.lineLoadRatio = lineLoadRatio;
metrics.maxLineLoadRatio = max([0; lineLoadRatio(:)]);
metrics.lineExcessByLine = lineExcessByLine;
metrics.lineExcess = lineExcess;
metrics.transferStationNames = stationNames(:);
metrics.transferLoads = stationLoads;
metrics.transferExcessByStation = stationExcess;
metrics.transferExcess = sum(stationExcess);
metrics.maxTransferLoad = max([0; stationLoads]);
metrics.maxStationQueueDelay = max([0; cell2mat(values(stationQueueDelay))']);
metrics.adjustmentCost = adjustmentCost;
metrics.dispatchCost = dispatchCost;
metrics.extraTripsByLine = extraTripsByLine;
metrics.totalExtraTrips = totalExtraTrips;
metrics.maxExtraTripsPerHour = maxExtraTrips;
metrics.resourceFeasible = resourceFeasible;
metrics.shuttleLoad = shuttleLoad;
metrics.shuttlePassengerSegments = shuttlePassengerSegments;
metrics.shuttleEdgeLoads = shuttleEdgeLoads;
metrics.shuttleCapacity = shuttleCapacity;
metrics.shuttleExcess = shuttleExcess;
metrics.shuttleCost = shuttleCost;
metrics.shuttleUtilization = shuttleLoad / max(1, shuttleCapacity);
metrics.objective = objective;
metrics.headways = headways(:);
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
