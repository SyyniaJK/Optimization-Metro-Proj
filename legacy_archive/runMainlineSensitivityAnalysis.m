function mainlineSensitivity = runMainlineSensitivityAnalysis(net, demand, lineNet, baseHeadways, affectedLineNames, baselineTimes, params)
%RUNMAINLINESENSITIVITYANALYSIS Sensitivity analysis for the paper mainline.

outDir = fullfile(pwd, 'output', 'mainline');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

etaValues = [20 50 100 200];
resourceValues = [10 15 20 25];
minHeadwayValues = [1.5 2.0 2.5];

mainlineSensitivity = struct();
mainlineSensitivity.eta = evaluateSweep(net, demand, lineNet, baseHeadways, affectedLineNames, ...
    baselineTimes, params, 'eta', etaValues);
mainlineSensitivity.resource = evaluateSweep(net, demand, lineNet, baseHeadways, affectedLineNames, ...
    baselineTimes, params, 'maxExtraTripsPerHour', resourceValues);
mainlineSensitivity.minHeadway = evaluateSweep(net, demand, lineNet, baseHeadways, affectedLineNames, ...
    baselineTimes, params, 'minSafeHeadway', minHeadwayValues);

plotSensitivityFigure(mainlineSensitivity.eta, affectedLineNames, ...
    'dispatch cost weight eta', 'Mainline: dispatch-cost sensitivity', ...
    fullfile(outDir, 'mainline_09_eta_sensitivity.png'), true);
plotSensitivityFigure(mainlineSensitivity.resource, affectedLineNames, ...
    'max extra trains per hour', 'Mainline: emergency resource sensitivity', ...
    fullfile(outDir, 'mainline_10_resource_budget_sensitivity.png'), false);
plotSensitivityFigure(mainlineSensitivity.minHeadway, affectedLineNames, ...
    'minimum safe headway (min)', 'Mainline: minimum-headway sensitivity', ...
    fullfile(outDir, 'mainline_11_min_headway_sensitivity.png'), false);
end

function result = evaluateSweep(net, demand, lineNet, baseHeadways, affectedLineNames, baselineTimes, params, fieldName, values)
affectedIdx = lineNameToIdx(net, affectedLineNames);
pBase = params;
pBase.optimizationSampleSize = min(getParam(params, 'mainlineSensitivitySampleSize', 12), height(demand));
pBase.numCandidatePaths = 1;
pBase.optimizationCandidatePaths = 1;
pBase.congestionFeedbackIterations = 1;
pBase.optimizationFeedbackIterations = 1;
result = struct();
result.parameter = values(:);
result.systemAverageLoss = zeros(numel(values), 1);
result.objective = zeros(numel(values), 1);
result.dispatchCost = zeros(numel(values), 1);
result.totalExtraTrips = zeros(numel(values), 1);
result.transferExcess = zeros(numel(values), 1);
result.headways = zeros(numel(values), numel(affectedIdx));
result.affectedLineIdx = affectedIdx(:);

for i = 1:numel(values)
    p = pBase;
    p.(fieldName) = values(i);
    [headways, ~] = optimizeHeadways(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, p);
    [assignment, ~] = assignPassengers(lineNet, demand, headways, baselineTimes, p);
    metrics = simulateQueues(lineNet, assignment, headways, baseHeadways, baselineTimes, p);

    result.systemAverageLoss(i) = metrics.systemAverageLoss;
    result.objective(i) = metrics.objective;
    result.dispatchCost(i) = metrics.dispatchCost;
    result.totalExtraTrips(i) = metrics.totalExtraTrips;
    result.transferExcess(i) = metrics.transferExcess;
    result.headways(i, :) = headways(affectedIdx);
end
end

function plotSensitivityFigure(result, affectedLineNames, xLabelText, chartTitle, fileName, showDispatchCost)
fig = figure('Color', 'w', 'Name', chartTitle, 'Position', [100 100 1120 520]);

subplot(1,2,1);
yyaxis left;
plot(result.parameter, result.systemAverageLoss, '-o', 'LineWidth', 1.5);
ylabel('system average loss');
yyaxis right;
if showDispatchCost
    plot(result.parameter, result.dispatchCost, '-s', 'LineWidth', 1.5);
    ylabel('dispatch cost');
else
    plot(result.parameter, result.totalExtraTrips, '-s', 'LineWidth', 1.5);
    ylabel('extra trains/hour');
end
xlabel(xLabelText);
title('Loss and resource use');
grid on;

subplot(1,2,2);
plot(result.parameter, result.headways, '-o', 'LineWidth', 1.5);
xlabel(xLabelText);
ylabel('optimized headway (min)');
title('Optimal headway plan');
legend(cleanLineLabels(result.affectedLineIdx, affectedLineNames), 'Location', 'best');
grid on;

drawnow;
saveas(fig, fileName);
end

function idx = lineNameToIdx(net, lineNames)
idx = zeros(numel(lineNames), 1);
for i = 1:numel(lineNames)
    found = find(strcmp(net.lineNames, lineNames{i}), 1);
    if isempty(found)
        error('Unknown line name in sensitivity analysis.');
    end
    idx(i) = found;
end
end

function labels = cleanLineLabels(affectedLineIdx, lineNames)
labels = cell(numel(affectedLineIdx), 1);
for i = 1:numel(affectedLineIdx)
    labels{i} = sprintf('Line %d', affectedLineIdx(i));
end
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
