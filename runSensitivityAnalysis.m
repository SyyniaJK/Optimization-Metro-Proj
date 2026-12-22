function sensitivity = runSensitivityAnalysis(net, demand, lineNet, baseHeadways, affectedLineNames, baselineTimes, params)
%RUNSENSITIVITYANALYSIS Fixed-policy and small re-optimization sensitivity.

outDir = fullfile(pwd, 'output', 'extensions');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

fprintf('Running sensitivity analysis...\n');

sampleSize = min(getParam(params, 'sensitivitySampleSize', 35), height(demand));
demand = demand(1:sampleSize, :);
pBase = params;
pBase.numCandidatePaths = getParam(params, 'sensitivityCandidatePaths', 1);
pBase.congestionFeedbackIterations = getParam(params, 'sensitivityFeedbackIterations', 1);
[~, baselineTimes] = assignPassengers(net, demand, baseHeadways, [], pBase);

demandFactors = [0.7 0.9 1.0 1.1 1.3];
trainCaps = [500 700 900 1100 1400];
stationCaps = [3000 4000 5000 6000 7000];
shuttleCaps = [0 100 300 500 800 1200 2400];
durations = [15 30 45 60 90];

[referenceHeadways, ~] = optimizeHeadways(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, pBase);
sensitivity.demand = evaluateDemandFactors(net, demand, lineNet, baseHeadways, referenceHeadways, pBase, demandFactors);
sensitivity.trainCapacity = evaluateParamSweep(net, lineNet, demand, baseHeadways, referenceHeadways, pBase, 'trainCapacity', trainCaps);
sensitivity.stationCapacity = evaluateParamSweep(net, lineNet, demand, baseHeadways, referenceHeadways, pBase, 'stationTransferCapacity', stationCaps);
sensitivity.shuttleCapacity = evaluateShuttleSweep(net, lineNet, demand, baseHeadways, referenceHeadways, pBase, shuttleCaps);
sensitivity.duration = evaluateDurationSweep(net, lineNet, demand, baseHeadways, referenceHeadways, pBase, durations);
sensitivity.reoptimizedDemand = evaluateReoptimizedDemand(net, lineNet, demand, baseHeadways, affectedLineNames, pBase, demandFactors);

plotSensitivity(sensitivity.demand.factor, sensitivity.demand.beforeObjective, sensitivity.demand.afterObjective, ...
    'demand factor', 'objective value', 'Extension: fixed policy demand intensity', fullfile(outDir, 'extensions_sensitivity_demand_objective.png'), {'base','fixed optimized'});
plotSensitivity(sensitivity.demand.factor, sensitivity.demand.beforeSystemLoss, sensitivity.demand.afterSystemLoss, ...
    'demand factor', 'system average loss', 'Extension: fixed policy demand and system loss', fullfile(outDir, 'extensions_sensitivity_demand_delay.png'), {'base','fixed optimized'});
plotSensitivity(sensitivity.trainCapacity.value, sensitivity.trainCapacity.beforeObjective, sensitivity.trainCapacity.afterObjective, ...
    'train capacity (passengers/train)', 'objective value', 'Extension: fixed policy train capacity', fullfile(outDir, 'extensions_sensitivity_train_capacity.png'), {'base','fixed optimized'});
plotSensitivity(sensitivity.stationCapacity.value, sensitivity.stationCapacity.beforeTransferExcess, sensitivity.stationCapacity.afterTransferExcess, ...
    'station transfer capacity (passengers/hour)', 'overloaded transfer passengers', 'Extension: fixed policy station capacity', fullfile(outDir, 'extensions_sensitivity_station_capacity.png'), {'base','fixed optimized'});
plotSensitivity(sensitivity.shuttleCapacity.value, sensitivity.shuttleCapacity.objective, sensitivity.shuttleCapacity.systemLoss, ...
    'bus shuttle capacity (passengers/hour)', 'value', 'Extension: shuttle capacity near binding range', fullfile(outDir, 'extensions_sensitivity_shuttle_capacity.png'), {'objective','system loss'});
plotSensitivity(sensitivity.duration.value, sensitivity.duration.beforeLoss, sensitivity.duration.afterLoss, ...
    'disruption duration (min)', 'system loss', 'Extension: fixed policy disruption duration', fullfile(outDir, 'extensions_sensitivity_disruption_duration.png'), {'base','fixed optimized'});

plotSensitivity(sensitivity.reoptimizedDemand.factor, sensitivity.reoptimizedDemand.fixedLoss, sensitivity.reoptimizedDemand.reoptimizedLoss, ...
    'demand factor', 'system average loss', 'Extension: fixed vs re-optimized policy', ...
    fullfile(outDir, 'extensions_sensitivity_reoptimized_demand.png'), {'fixed optimized','re-optimized'});
end

function result = evaluateDemandFactors(net, demand, lineNet, baseHeadways, referenceHeadways, params, factors)
result.factor = factors(:);
result.beforeObjective = zeros(numel(factors), 1);
result.afterObjective = zeros(numel(factors), 1);
result.beforeSystemLoss = zeros(numel(factors), 1);
result.afterSystemLoss = zeros(numel(factors), 1);
result.noPath = zeros(numel(factors), 1);
for i = 1:numel(factors)
    p = params;
    d = demand;
    d.volume = max(1, round(d.volume * factors(i)));
    [~, scaledBaseline] = assignPassengers(net, d, baseHeadways, [], p);
    [assignBefore, ~] = assignPassengers(lineNet, d, baseHeadways, scaledBaseline, p);
    before = simulateQueues(lineNet, assignBefore, baseHeadways, baseHeadways, scaledBaseline, p);
    [assignAfter, ~] = assignPassengers(lineNet, d, referenceHeadways, scaledBaseline, p);
    after = simulateQueues(lineNet, assignAfter, referenceHeadways, baseHeadways, scaledBaseline, p);
    result.beforeObjective(i) = before.objective;
    result.afterObjective(i) = after.objective;
    result.beforeSystemLoss(i) = before.systemAverageLoss;
    result.afterSystemLoss(i) = after.systemAverageLoss;
    result.noPath(i) = after.noPathPassengers;
end
end

function result = evaluateParamSweep(net, lineNet, demand, baseHeadways, referenceHeadways, params, fieldName, values)
result.value = values(:);
result.beforeObjective = zeros(numel(values), 1);
result.afterObjective = zeros(numel(values), 1);
result.beforeTransferExcess = zeros(numel(values), 1);
result.afterTransferExcess = zeros(numel(values), 1);
for i = 1:numel(values)
    p = params;
    p.(fieldName) = values(i);
    [~, b] = assignPassengers(net, demand, baseHeadways, [], p);
    [assignBefore, ~] = assignPassengers(lineNet, demand, baseHeadways, b, p);
    before = simulateQueues(lineNet, assignBefore, baseHeadways, baseHeadways, b, p);
    [assignAfter, ~] = assignPassengers(lineNet, demand, referenceHeadways, b, p);
    after = simulateQueues(lineNet, assignAfter, referenceHeadways, baseHeadways, b, p);
    result.beforeObjective(i) = before.objective;
    result.afterObjective(i) = after.objective;
    result.beforeTransferExcess(i) = before.transferExcess;
    result.afterTransferExcess(i) = after.transferExcess;
end
end

function result = evaluateDurationSweep(net, lineNet, demand, baseHeadways, referenceHeadways, params, durations)
result.value = durations(:);
result.beforeLoss = zeros(numel(durations), 1);
result.afterLoss = zeros(numel(durations), 1);
[~, b] = assignPassengers(net, demand, baseHeadways, [], params);
[assignBefore, ~] = assignPassengers(lineNet, demand, baseHeadways, b, params);
before60 = simulateQueues(lineNet, assignBefore, baseHeadways, baseHeadways, b, params);
[assignAfter, ~] = assignPassengers(lineNet, demand, referenceHeadways, b, params);
after60 = simulateQueues(lineNet, assignAfter, referenceHeadways, baseHeadways, b, params);
for i = 1:numel(durations)
    scale = durations(i) / params.periodMinutes;
    result.beforeLoss(i) = before60.systemLoss * scale;
    result.afterLoss(i) = after60.systemLoss * scale;
end
end

function result = evaluateShuttleSweep(net, lineNet, demand, baseHeadways, referenceHeadways, params, capacities)
result.value = capacities(:);
result.objective = zeros(numel(capacities), 1);
result.systemLoss = zeros(numel(capacities), 1);
lineName = net.lineNames{2};
fromStation = net.routes{2}{12};
toStation = net.routes{2}{13};
shuttleNet = addBusShuttle(lineNet, fromStation, toStation, lineName, 6);
[~, b] = assignPassengers(net, demand, baseHeadways, [], params);
for i = 1:numel(capacities)
    p = params;
    p.shuttleCapacity = capacities(i);
    if capacities(i) <= 0
        [assign, ~] = assignPassengers(lineNet, demand, referenceHeadways, b, p);
        m = simulateQueues(lineNet, assign, referenceHeadways, baseHeadways, b, p);
    else
        [assign, ~] = assignPassengers(shuttleNet, demand, referenceHeadways, b, p);
        m = simulateQueues(shuttleNet, assign, referenceHeadways, baseHeadways, b, p);
    end
    result.objective(i) = m.objective;
    result.systemLoss(i) = m.systemLoss;
end
end

function result = evaluateReoptimizedDemand(net, lineNet, demand, baseHeadways, affectedLineNames, params, factors)
result.factor = factors(:);
result.fixedLoss = zeros(numel(factors), 1);
result.reoptimizedLoss = zeros(numel(factors), 1);
[~, b0] = assignPassengers(net, demand, baseHeadways, [], params);
[fixedHeadways, ~] = optimizeHeadways(lineNet, demand, baseHeadways, affectedLineNames, b0, params);
for i = 1:numel(factors)
    d = demand;
    d.volume = max(1, round(d.volume * factors(i)));
    [~, b] = assignPassengers(net, d, baseHeadways, [], params);
    [assignFixed, ~] = assignPassengers(lineNet, d, fixedHeadways, b, params);
    fixedMetric = simulateQueues(lineNet, assignFixed, fixedHeadways, baseHeadways, b, params);
    [reHeadways, ~] = optimizeHeadways(lineNet, d, baseHeadways, affectedLineNames, b, params);
    [assignRe, ~] = assignPassengers(lineNet, d, reHeadways, b, params);
    reMetric = simulateQueues(lineNet, assignRe, reHeadways, baseHeadways, b, params);
    result.fixedLoss(i) = fixedMetric.systemAverageLoss;
    result.reoptimizedLoss(i) = reMetric.systemAverageLoss;
end
end

function plotSensitivity(x, yBefore, yAfter, xLabelText, yLabelText, chartTitle, fileName, labels)
fig = figure('Color', 'w', 'Name', chartTitle, 'Position', [120 120 860 500]);
plot(x, yBefore, '-o', 'LineWidth', 1.4, 'MarkerSize', 5);
hold on;
plot(x, yAfter, '-s', 'LineWidth', 1.4, 'MarkerSize', 5);
xlabel(xLabelText);
ylabel(yLabelText);
title(chartTitle);
legend(labels, 'Location', 'best');
grid on;
drawnow;
saveas(fig, fileName);
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
