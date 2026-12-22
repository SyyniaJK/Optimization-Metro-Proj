function weightSensitivity = runWeightSensitivityAnalysis(net, lineNet, demand, baseHeadways, affectedLineNames, params)
%RUNWEIGHTSENSITIVITYANALYSIS Re-optimize a small sample under weight changes.

outDir = fullfile(pwd, 'output', 'extensions');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

sampleSize = min(getParam(params, 'weightSampleSize', 25), height(demand));
demand = demand(1:sampleSize, :);
p = params;
p.numCandidatePaths = getParam(params, 'weightCandidatePaths', 1);
p.congestionFeedbackIterations = getParam(params, 'weightFeedbackIterations', 1);
[~, baselineTimes] = assignPassengers(net, demand, baseHeadways, [], p);

noPathPenalties = [30 60 90 120];
queueWeights = [0.1 0.3 0.5 1.0];
etaWeights = [20 50 100 200];

weightSensitivity.noPath = evaluateWeightSweep(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, p, ...
    'noPathPenaltyMinutes', noPathPenalties);
weightSensitivity.queue = evaluateWeightSweep(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, p, ...
    'queuePenaltyWeight', queueWeights);
weightSensitivity.eta = evaluateWeightSweep(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, p, ...
    'eta', etaWeights);

plotWeightSweep(weightSensitivity.noPath.value, weightSensitivity.noPath.systemAverageLoss, weightSensitivity.noPath.objective, ...
    'unserved penalty (min/passenger)', 'Extension: no-path penalty sensitivity', fullfile(outDir, 'extensions_weight_nopath.png'));
plotWeightSweep(weightSensitivity.queue.value, weightSensitivity.queue.systemAverageLoss, weightSensitivity.queue.objective, ...
    'queue penalty weight', 'Extension: queue penalty sensitivity', fullfile(outDir, 'extensions_weight_queue.png'));
plotWeightSweep(weightSensitivity.eta.value, weightSensitivity.eta.systemAverageLoss, weightSensitivity.eta.objective, ...
    'headway adjustment weight', 'Extension: adjustment-cost sensitivity', fullfile(outDir, 'extensions_weight_eta.png'));
end

function result = evaluateWeightSweep(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, params, fieldName, values)
result.value = values(:);
result.systemAverageLoss = zeros(numel(values), 1);
result.objective = zeros(numel(values), 1);
result.adjustmentCost = zeros(numel(values), 1);
result.noPathPassengers = zeros(numel(values), 1);
for i = 1:numel(values)
    p = params;
    p.(fieldName) = values(i);
    [headways, ~] = optimizeHeadways(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, p);
    [assign, ~] = assignPassengers(lineNet, demand, headways, baselineTimes, p);
    m = simulateQueues(lineNet, assign, headways, baseHeadways, baselineTimes, p);
    result.systemAverageLoss(i) = m.systemAverageLoss;
    result.objective(i) = m.objective;
    result.adjustmentCost(i) = m.adjustmentCost;
    result.noPathPassengers(i) = m.noPathPassengers;
end
end

function plotWeightSweep(x, loss, objective, xLabelText, chartTitle, fileName)
fig = figure('Color', 'w', 'Name', chartTitle, 'Position', [120 120 860 500]);
yyaxis left;
plot(x, loss, '-o', 'LineWidth', 1.4);
ylabel('system average loss');
yyaxis right;
plot(x, objective, '-s', 'LineWidth', 1.4);
ylabel('objective');
xlabel(xLabelText);
title(chartTitle);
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
