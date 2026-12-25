function plotResults(net, demand, results)
%PLOTRESULTS Create separated mainline, extension, and diagnostic figures.

rootDir = fullfile(pwd, 'output');
mainDir = fullfile(rootDir, 'mainline');
extDir = fullfile(rootDir, 'extensions');
diagDir = fullfile(rootDir, 'diagnostics');
ensureDir(rootDir);
ensureDir(mainDir);
ensureDir(extDir);
ensureDir(diagDir);

plotMainlineResults(net, results, mainDir);
plotExtensionResults(results, extDir);
plotDiagnosticResults(net, demand, results, diagDir);
end

function plotMainlineResults(net, results, outDir)
mainLabels = {'Normal','Fault base','Headway opt'};
mainMetrics = [results.normal, results.lineBefore, results.lineAfter];

figure('Color', 'w', 'Name', 'Mainline fault impact', 'Position', [100 100 1050 520]);
subplot(1,3,1);
bar(categorical(mainLabels(1:2)), [results.normal.systemAverageLoss, results.lineBefore.systemAverageLoss]);
ylabel('min/passenger');
title('System loss rises after fault');
grid on;
subplot(1,3,2);
bar(categorical(mainLabels(1:2)), [results.normal.avgCongestionDelay, results.lineBefore.avgCongestionDelay]);
ylabel('min/passenger');
title('Queue delay rises after fault');
grid on;
subplot(1,3,3);
bar(categorical(mainLabels(1:2)), [results.normal.transferExcess, results.lineBefore.transferExcess]);
ylabel('passengers/hour');
title('Transfer overload rises after fault');
grid on;
saveas(gcf, fullfile(outDir, 'mainline_01_fault_impact.png'));

figure('Color', 'w', 'Name', 'Mainline optimization effect', 'Position', [100 100 1150 620]);
metricNames = {'System loss','Queue delay','Transfer overload','Objective'};
beforeVals = [results.lineBefore.systemAverageLoss, results.lineBefore.avgCongestionDelay, ...
    results.lineBefore.transferExcess, results.lineBefore.objective];
afterVals = [results.lineAfter.systemAverageLoss, results.lineAfter.avgCongestionDelay, ...
    results.lineAfter.transferExcess, results.lineAfter.objective];
bar(categorical(metricNames), [beforeVals(:), afterVals(:)]);
ylabel('metric value');
title('Fault scenario: headway optimization improves main indicators');
legend({'fault base','headway optimized'}, 'Location', 'northwest');
grid on;
addImprovementLabels(beforeVals, afterVals);
saveas(gcf, fullfile(outDir, 'mainline_02_optimization_effect.png'));

figure('Color', 'w', 'Name', 'Mainline headway changes', 'Position', [120 120 1000 500]);
changed = find(abs(results.baseHeadways(:) - results.bestHeadways(:)) > 1e-9);
labels = arrayfun(@(x) sprintf('Line %d', x), changed, 'UniformOutput', false);
subplot(1,2,1);
bar(categorical(labels), [results.baseHeadways(changed), results.bestHeadways(changed)]);
ylabel('headway (minutes)');
title('Optimized headways on affected lines');
legend({'base timetable','optimized'}, 'Location', 'northeast');
grid on;
subplot(1,2,2);
bar(categorical(labels), results.lineAfter.extraTripsByLine(changed));
ylabel('extra trains/hour');
title('Additional dispatch resource');
grid on;
saveas(gcf, fullfile(outDir, 'mainline_03_headway_changes.png'));

figure('Color', 'w', 'Name', 'Mainline transfer relief', 'Position', [90 90 1120 540]);
plotTopTransfers(net, {results.lineBefore, results.lineAfter}, {'fault base','headway optimized'}, 'Top transfer stations: overload relief');
saveas(gcf, fullfile(outDir, 'mainline_04_transfer_relief.png'));

figure('Color', 'w', 'Name', 'Mainline candidate objectives', 'Position', [120 120 900 520]);
scatter(1:numel(results.optTrace.objective), results.optTrace.objective, 42, 'filled');
hold on;
[bestObjective, bestIdx] = min(results.optTrace.objective);
scatter(bestIdx, bestObjective, 120, 'r', 'filled');
xlabel('candidate plan index');
ylabel('objective value');
title('Enumerated headway candidates');
legend({'candidate','best candidate'}, 'Location', 'best');
grid on;
saveas(gcf, fullfile(outDir, 'mainline_05_candidate_objectives.png'));

if isfield(results.optTrace, 'systemLoss') && isfield(results.optTrace, 'adjustmentCost')
    figure('Color', 'w', 'Name', 'Mainline Pareto tradeoff', 'Position', [120 120 900 520]);
    scatter(results.optTrace.adjustmentCost, results.optTrace.systemLoss, 60, results.optTrace.objective, 'filled');
    xlabel('extra trains/hour');
    ylabel('system loss');
    title('Cost-loss tradeoff among headway candidates');
    colorbar; grid on;
    saveas(gcf, fullfile(outDir, 'mainline_06_pareto_tradeoff.png'));
end

figure('Color', 'w', 'Name', 'Mainline feedback effect', 'Position', [100 100 1120 520]);
subplot(1,2,1);
feedbackLabels = {'no feedback','with feedback'};
feedbackBefore = results.lineAfterNoFeedback;
feedbackAfter = results.lineAfter;
bar(categorical({'System loss','Queue delay','Transfer overload'}), ...
    [feedbackBefore.systemAverageLoss, feedbackAfter.systemAverageLoss; ...
     feedbackBefore.avgCongestionDelay, feedbackAfter.avgCongestionDelay; ...
     feedbackBefore.transferExcess, feedbackAfter.transferExcess]);
legend(feedbackLabels, 'Location', 'northwest');
title('Optimized plan: feedback changes evaluation');
grid on;
subplot(1,2,2);
if isfield(results, 'feedbackTrace') && ~isempty(results.feedbackTrace.systemAverageLoss)
    yyaxis left;
    plot(results.feedbackTrace.systemAverageLoss, '-o', 'LineWidth', 1.5);
    ylabel('system average loss');
    yyaxis right;
    plot(results.feedbackTrace.transferExcess, '-s', 'LineWidth', 1.5);
    ylabel('transfer overload');
    xlabel('feedback iteration');
    title('Congestion feedback iteration');
else
    text(0.1, 0.5, 'No feedback trace available');
    axis off;
end
grid on;
saveas(gcf, fullfile(outDir, 'mainline_07_feedback_effect.png'));

figure('Color', 'w', 'Name', 'Mainline line load capacity', 'Position', [80 80 1150 520]);
x = categorical(net.lineNames);
x = reordercats(x, net.lineNames);
bar(x, [results.lineAfter.lineLoads(:), results.lineAfter.lineCapacity(:)]);
ylabel('passengers/hour');
title('Optimized segment fault: line load and capacity');
legend({'line load','line capacity'}, 'Location', 'northwest');
xtickangle(45); grid on;
saveas(gcf, fullfile(outDir, 'mainline_08_line_load_capacity.png'));
end

function plotExtensionResults(results, outDir)
figure('Color', 'w', 'Name', 'Extension old mixed overview', 'Position', [80 80 1200 720]);
labels = {'Normal','Segment base','Segment opt','Segment opt+bus', ...
    'Station base','Station opt','Station+access'};
metrics = [results.normal, results.lineBefore, results.lineAfter, ...
    results.lineShuttle, results.stationBefore, results.stationAfter, results.stationAccess];
subplot(2,3,1);
bar(categorical(labels), [metrics.systemAverageLoss]); title('System average loss'); ylabel('min/passenger'); xtickangle(25); grid on;
subplot(2,3,2);
bar(categorical(labels), [metrics.avgCongestionDelay]); title('Queue delay'); ylabel('min/passenger'); xtickangle(25); grid on;
subplot(2,3,3);
bar(categorical(labels), [metrics.noPathPassengers]); title('Unserved demand'); ylabel('passengers/hour'); xtickangle(25); grid on;
subplot(2,3,4);
bar(categorical(labels), [metrics.transferExcess]); title('Transfer overload'); ylabel('passengers/hour'); xtickangle(25); grid on;
subplot(2,3,5);
bar(categorical(labels), [metrics.maxLineLoadRatio]); title('Max line load ratio'); ylabel('load/capacity'); xtickangle(25); grid on;
subplot(2,3,6);
bar(categorical(labels), [metrics.objective]); title('Composite objective'); ylabel('objective'); xtickangle(25); grid on;
saveas(gcf, fullfile(outDir, 'old_overview_mixed.png'));

figure('Color', 'w', 'Name', 'Extension short bus tradeoff', 'Position', [100 100 1050 620]);
shortLabels = {'headway opt','forced bus'};
shortMetrics = [results.lineAfter, results.lineShuttle];
subplot(2,2,1);
bar(categorical(shortLabels), [shortMetrics.systemAverageLoss]); ylabel('min/passenger'); title('Short fault: system loss tradeoff'); grid on;
subplot(2,2,2);
bar(categorical(shortLabels), [shortMetrics.transferExcess]); ylabel('passengers/hour'); title('Short fault: bus overload risk'); grid on;
subplot(2,2,3);
bar(categorical(shortLabels), [shortMetrics.maxLineLoadRatio]); ylabel('load/capacity'); title('Max line load ratio'); grid on;
subplot(2,2,4);
bar(categorical(shortLabels), [shortMetrics.shuttleLoad]); ylabel('max shuttle edge load'); title('Shuttle demand attracted'); grid on;
saveas(gcf, fullfile(outDir, 'extensions_bus_short_tradeoff.png'));

figure('Color', 'w', 'Name', 'Extension long bus restoration', 'Position', [100 100 1050 520]);
longLabels = {'long fault base','long fault+bus'};
longMetrics = [results.longBefore, results.longShuttle];
subplot(1,3,1);
bar(categorical(longLabels), [longMetrics.systemAverageLoss]); ylabel('min/passenger'); title('System loss'); xtickangle(15); grid on;
subplot(1,3,2);
bar(categorical(longLabels), [longMetrics.noPathPassengers]); ylabel('passengers/hour'); title('Unserved demand restored'); xtickangle(15); grid on;
subplot(1,3,3);
bar(categorical(longLabels), [longMetrics.shuttleLoad]); ylabel('max shuttle edge load'); title('Bus use'); xtickangle(15); grid on;
saveas(gcf, fullfile(outDir, 'extensions_bus_long_restoration.png'));

figure('Color', 'w', 'Name', 'Extension station access tradeoff', 'Position', [100 100 1050 620]);
stationLabels = {'station base','headway opt','nearby access'};
stationMetrics = [results.stationBefore, results.stationAfter, results.stationAccess];
subplot(2,2,1);
bar(categorical(stationLabels), [stationMetrics.systemAverageLoss]); ylabel('min/passenger'); title('Station closure: system loss'); xtickangle(15); grid on;
subplot(2,2,2);
bar(categorical(stationLabels), [stationMetrics.noPathPassengers]); ylabel('passengers/hour'); title('Unserved demand'); xtickangle(15); grid on;
subplot(2,2,3);
bar(categorical(stationLabels), [stationMetrics.transferExcess]); ylabel('passengers/hour'); title('Transfer overload'); xtickangle(15); grid on;
subplot(2,2,4);
bar(categorical(stationLabels), [stationMetrics.maxLineLoadRatio]); ylabel('load/capacity'); title('Max line load ratio'); xtickangle(15); grid on;
saveas(gcf, fullfile(outDir, 'extensions_station_access_tradeoff.png'));
end

function plotDiagnosticResults(net, demand, results, outDir)
fig = figure('Color', 'w', 'Name', 'Physical network', 'Position', [120 120 820 640]);
p = plot(net.physicalGraph, 'Layout', 'force');
p.NodeLabel = {};
p.MarkerSize = 3;
p.EdgeAlpha = 0.25;
title('Simplified Shanghai metro physical network');
highlightKeyStation(p, net, results.keyStations.people, [0.85 0.10 0.10]);
highlightKeyStation(p, net, results.keyStations.century, [0.10 0.35 0.85]);
highlightKeyStation(p, net, results.keyStations.nanjingEast, [0.10 0.55 0.20]);
drawnow;
saveas(fig, fullfile(outDir, 'diagnostics_network_overview.png'));

fig = figure('Color', 'w', 'Name', 'Demand profile', 'Position', [120 120 860 500]);
edges = 0:5:60;
binCounts = accumarray(demand.departMinute/5 + 1, demand.volume, [12 1]);
histogram('BinEdges', edges, 'BinCounts', binCounts);
xlabel('departure minute in peak hour');
ylabel('synthetic passengers');
title('Synthetic OD departure profile');
grid on;
saveas(fig, fullfile(outDir, 'diagnostics_demand_profile.png'));
end

function plotTopTransfers(net, metricsList, legendLabels, chartTitle)
allNames = {};
for m = 1:numel(metricsList)
    allNames = [allNames; metricsList{m}.transferStationNames(:)]; %#ok<AGROW>
end
allNames = unique(allNames, 'stable');
loads = zeros(numel(allNames), numel(metricsList));
excess = zeros(numel(allNames), numel(metricsList));
for m = 1:numel(metricsList)
    metric = metricsList{m};
    for i = 1:numel(allNames)
        idx = find(strcmp(metric.transferStationNames, allNames{i}), 1);
        if ~isempty(idx)
            loads(i, m) = metric.transferLoads(idx);
            excess(i, m) = metric.transferExcessByStation(idx);
        end
    end
end
[~, order] = sort(max(loads, [], 2), 'descend');
order = order(1:min(10, numel(order)));
displayNames = cell(numel(order), 1);
for i = 1:numel(order)
    displayNames{i} = stationDisplayName(net, allNames{order(i)}, i);
end

subplot(1,2,1);
bar(categorical(displayNames), loads(order, :));
ylabel('transfer passengers/hour');
title(chartTitle);
legend(legendLabels, 'Location', 'northwest');
xtickangle(35); grid on;

subplot(1,2,2);
bar(categorical(displayNames), excess(order, :));
ylabel('overloaded passengers/hour');
title('Overload at the same stations');
legend(legendLabels, 'Location', 'northwest');
xtickangle(35); grid on;
end

function addImprovementLabels(beforeVals, afterVals)
ax = gca;
cats = ax.XTick;
yl = ylim;
for i = 1:numel(beforeVals)
    if beforeVals(i) <= 0
        continue;
    end
    pct = (beforeVals(i) - afterVals(i)) / beforeVals(i) * 100;
    text(cats(i), max(beforeVals(i), afterVals(i)) + 0.04 * (yl(2) - yl(1)), ...
        sprintf('%.0f%%', pct), 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
end
end

function label = stationDisplayName(net, station, fallbackIndex)
keys = {
    net.routes{2}{12}, 'People Sq';
    net.routes{2}{13}, 'Nanjing E';
    net.routes{2}{14}, 'Lujiazui';
    net.routes{2}{15}, 'Dongchang Rd';
    net.routes{2}{16}, 'Century Ave';
    net.routes{1}{8}, 'Xujiahui';
    net.routes{1}{16}, 'Shanghai Rail';
    net.routes{2}{8}, 'Zhongshan Park';
    net.routes{2}{10}, 'Jingan Temple';
    net.routes{2}{11}, 'Nanjing W';
    net.routes{2}{19}, 'Longyang Rd'
    };
label = sprintf('T%d', fallbackIndex);
for i = 1:size(keys, 1)
    if strcmp(station, keys{i, 1})
        label = keys{i, 2};
        return;
    end
end
end

function highlightKeyStation(p, net, station, color)
idx = find(strcmp(net.stations, station), 1);
if ~isempty(idx)
    highlight(p, idx, 'NodeColor', color, 'MarkerSize', 8);
end
end

function ensureDir(pathName)
if ~exist(pathName, 'dir')
    mkdir(pathName);
end
end
