function ablation = runAblationAnalysis(lineNet, shuttleNet, demand, baseHeadways, bestHeadways, shuttleHeadways, baselineTimes, params)
%RUNABLATIONANALYSIS Compare each emergency module's marginal contribution.

outDir = fullfile(pwd, 'output', 'extensions');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

pNoFeedback = params;
pNoFeedback.congestionFeedbackIterations = 1;

cases = {
    'base only', lineNet, baseHeadways, pNoFeedback;
    'headway only', lineNet, bestHeadways, pNoFeedback;
    'bus only', shuttleNet, baseHeadways, pNoFeedback;
    'headway+bus', shuttleNet, shuttleHeadways, pNoFeedback;
    'headway+bus+feedback', shuttleNet, shuttleHeadways, params
};

metrics = cell(size(cases, 1), 1);
for i = 1:size(cases, 1)
    caseNet = cases{i, 2};
    caseHeadways = cases{i, 3};
    caseParams = cases{i, 4};
    [assign, ~] = assignPassengers(caseNet, demand, caseHeadways, baselineTimes, caseParams);
    metrics{i} = simulateQueues(caseNet, assign, caseHeadways, baseHeadways, baselineTimes, caseParams);
end

ablation = struct();
ablation.labels = cases(:, 1);
ablation.metrics = metrics;
ablation.systemAverageLoss = cellfun(@(m) m.systemAverageLoss, metrics);
ablation.noPathPassengers = cellfun(@(m) m.noPathPassengers, metrics);
ablation.transferExcess = cellfun(@(m) m.transferExcess, metrics);
ablation.objective = cellfun(@(m) m.objective, metrics);

fig = figure('Color', 'w', 'Name', 'Extension ablation comparison', 'Position', [120 120 1100 640]);
x = categorical(ablation.labels);
x = reordercats(x, ablation.labels);
subplot(2,2,1);
bar(x, ablation.systemAverageLoss);
ylabel('min/passenger'); title('System average loss'); xtickangle(25); grid on;
subplot(2,2,2);
bar(x, ablation.noPathPassengers);
ylabel('passengers/hour'); title('Unserved demand'); xtickangle(25); grid on;
subplot(2,2,3);
bar(x, ablation.transferExcess);
ylabel('passengers/hour'); title('Transfer overload'); xtickangle(25); grid on;
subplot(2,2,4);
bar(x, ablation.objective);
ylabel('objective'); title('Composite objective'); xtickangle(25); grid on;
drawnow;
saveas(fig, fullfile(outDir, 'extensions_ablation_comparison.png'));
end
