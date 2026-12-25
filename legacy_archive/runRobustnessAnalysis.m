function robustness = runRobustnessAnalysis(net, demand, baseHeadways, params)
%RUNROBUSTNESSANALYSIS Compare base, single-scenario, and robust headways.

outDir = fullfile(pwd, 'output', 'extensions');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

sampleSize = min(getParam(params, 'robustnessSampleSize', 25), height(demand));
demand = demand(1:sampleSize, :);
p = params;
p.numCandidatePaths = getParam(params, 'robustnessCandidatePaths', 1);
p.congestionFeedbackIterations = getParam(params, 'robustnessFeedbackIterations', 1);
[~, baselineTimes] = assignPassengers(net, demand, baseHeadways, [], p);

lineName = net.lineNames{2};
people = net.routes{2}{12};
nanjingEast = net.routes{2}{13};
century = net.routes{2}{16};

scenarios = {
    struct('type','lineSegment','name','short segment','line',lineName,'fromStation',people,'toStation',nanjingEast,'demandFactor',1.0)
    struct('type','lineSegment','name','long corridor','line',lineName,'fromStation',people,'toStation',century,'demandFactor',1.0)
    struct('type','stationClosure','name','People Sq closed','station',people,'demandFactor',1.0)
    struct('type','stationClosure','name','Century Ave closed','station',century,'demandFactor',1.0)
    struct('type','lineSegment','name','high demand shock','line',lineName,'fromStation',people,'toStation',nanjingEast,'demandFactor',1.3)
};

affectedLineNames = net.lineNames([1 2 8 10 12]);
referenceNet = applyDisruption(net, scenarios{1});
[singleHeadways, ~] = optimizeHeadways(referenceNet, demand, baseHeadways, affectedLineNames, baselineTimes, p);
robustHeadways = optimizeRobustHeadways(net, scenarios, demand, baseHeadways, affectedLineNames, baselineTimes, p);

baseLoss = zeros(numel(scenarios), 1);
singleLoss = zeros(numel(scenarios), 1);
robustLoss = zeros(numel(scenarios), 1);
baseNoPath = zeros(numel(scenarios), 1);
singleNoPath = zeros(numel(scenarios), 1);
robustNoPath = zeros(numel(scenarios), 1);

for i = 1:numel(scenarios)
    d = scaledDemand(demand, scenarios{i}.demandFactor);
    scenarioNet = applyDisruption(net, scenarios{i});
    [~, b] = assignPassengers(net, d, baseHeadways, [], p);

    baseMetrics = evaluateScenario(scenarioNet, d, baseHeadways, baseHeadways, b, p);
    singleMetrics = evaluateScenario(scenarioNet, d, singleHeadways, baseHeadways, b, p);
    robustMetrics = evaluateScenario(scenarioNet, d, robustHeadways, baseHeadways, b, p);

    baseLoss(i) = baseMetrics.systemAverageLoss;
    singleLoss(i) = singleMetrics.systemAverageLoss;
    robustLoss(i) = robustMetrics.systemAverageLoss;
    baseNoPath(i) = baseMetrics.noPathPassengers;
    singleNoPath(i) = singleMetrics.noPathPassengers;
    robustNoPath(i) = robustMetrics.noPathPassengers;
end

robustness = struct();
robustness.scenarioNames = cellfun(@(s) s.name, scenarios, 'UniformOutput', false);
robustness.baseLoss = baseLoss;
robustness.singleLoss = singleLoss;
robustness.robustLoss = robustLoss;
robustness.baseNoPath = baseNoPath;
robustness.singleNoPath = singleNoPath;
robustness.robustNoPath = robustNoPath;
robustness.baseMean = mean(baseLoss);
robustness.singleMean = mean(singleLoss);
robustness.robustMean = mean(robustLoss);
robustness.baseWorst = max(baseLoss);
robustness.singleWorst = max(singleLoss);
robustness.robustWorst = max(robustLoss);
robustness.singleHeadways = singleHeadways;
robustness.robustHeadways = robustHeadways;

fig = figure('Color', 'w', 'Name', 'Robustness comparison', 'Position', [120 120 1050 560]);
x = categorical(robustness.scenarioNames);
x = reordercats(x, robustness.scenarioNames);
bar(x, [baseLoss, singleLoss, robustLoss]);
ylabel('system average loss');
title('Extension: robustness across disruption scenarios');
legend({'base timetable','single-scenario opt','robust opt'}, 'Location', 'northwest');
xtickangle(25); grid on;
drawnow;
saveas(fig, fullfile(outDir, 'extensions_robustness.png'));

fig = figure('Color', 'w', 'Name', 'Robustness summary', 'Position', [120 120 860 480]);
bar(categorical({'mean loss','worst loss'}), ...
    [robustness.baseMean, robustness.singleMean, robustness.robustMean; ...
     robustness.baseWorst, robustness.singleWorst, robustness.robustWorst]);
ylabel('system average loss');
title('Extension: mean and worst-case robustness summary');
legend({'base','single opt','robust opt'}, 'Location', 'northwest');
grid on;
drawnow;
saveas(fig, fullfile(outDir, 'extensions_robustness_summary.png'));

save(fullfile(outDir, 'robustness.mat'), 'robustness');
end

function robustHeadways = optimizeRobustHeadways(net, scenarios, demand, baseHeadways, affectedLineNames, baselineTimes, params)
affectedIdx = [];
for i = 1:numel(affectedLineNames)
    idx = find(strcmp(net.lineNames, affectedLineNames{i}), 1);
    if ~isempty(idx)
        affectedIdx(end+1) = idx; %#ok<AGROW>
    end
end
affectedIdx = unique(affectedIdx);

candidates = cell(numel(affectedIdx), 1);
minSafeHeadway = getParam(params, 'minSafeHeadway', 1.5);
headwayStep = getParam(params, 'headwayStep', 0.5);
for i = 1:numel(affectedIdx)
    l = affectedIdx(i);
    candidates{i} = buildHeadwayCandidates(baseHeadways(l), minSafeHeadway, headwayStep);
end

bestLoss = inf;
robustHeadways = baseHeadways(:);
current = baseHeadways(:);
enumerate(1);

    function enumerate(pos)
        [~, totalExtraTrips] = computeExtraTrips(current, baseHeadways);
        if totalExtraTrips > getParam(params, 'maxExtraTripsPerHour', inf) + 1e-9
            return;
        end
        if pos > numel(affectedIdx)
            losses = zeros(numel(scenarios), 1);
            for s = 1:numel(scenarios)
                d = scaledDemand(demand, scenarios{s}.demandFactor);
                scenarioNet = applyDisruption(net, scenarios{s});
                [assign, ~] = assignPassengers(scenarioNet, d, current, baselineTimes, params);
                m = simulateQueues(scenarioNet, assign, current, baseHeadways, baselineTimes, params);
                losses(s) = m.systemAverageLoss;
            end
            meanLoss = mean(losses);
            if meanLoss < bestLoss
                bestLoss = meanLoss;
                robustHeadways = current;
            end
            return;
        end
        lineIdx = affectedIdx(pos);
        for v = reshape(candidates{pos}, 1, [])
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

function metrics = evaluateScenario(scenarioNet, demand, headways, baseHeadways, baselineTimes, params)
[assign, ~] = assignPassengers(scenarioNet, demand, headways, baselineTimes, params);
metrics = simulateQueues(scenarioNet, assign, headways, baseHeadways, baselineTimes, params);
end

function d = scaledDemand(demand, factor)
d = demand;
d.volume = max(1, round(d.volume * factor));
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
