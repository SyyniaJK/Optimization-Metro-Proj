function plotCourseOptFigures(suite, outDir, reportFigDir)
%PLOTCOURSEOPTFIGURES Generate 6 publication-grade (300 DPI) figures for the
% Shanghai Metro bi-level optimization paper with unified Times New Roman
% serif typography matching the LaTeX manuscript (shureport.cls).

if ~exist(outDir, 'dir')
    mkdir(outDir);
end
if nargin < 3
    reportFigDir = '';
end

% Unify typography with LaTeX body (Times New Roman)
set(0, 'DefaultAxesFontName', 'Times New Roman');
set(0, 'DefaultTextFontName', 'Times New Roman');
set(0, 'DefaultLegendFontName', 'Times New Roman');
set(0, 'DefaultAxesFontSize', 10.5);
set(0, 'DefaultTextFontSize', 10.5);

% Colorblind-friendly academic palette matching LaTeX report & Python figures
cBlue   = [0.11 0.31 0.72];
cOrange = [0.71 0.33 0.04];
cTeal   = [0.06 0.46 0.43];
cGreen  = [0.09 0.64 0.29];
cRed    = [0.74 0.09 0.24];
cPurple = [0.58 0.20 0.92];
cGray   = [0.40 0.45 0.52];
cLightG = [0.58 0.64 0.72];

saveFig = @(fh, fname) saveToBoth(fh, fname, outDir, reportFigDir);

% ==================== FIG 1: Ch.5 Nonlinear Least-Squares Calibration ====================
cal = suite.exp1_ch5;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1180 460]);

subplot(1, 2, 1);
plot(cal.rho, cal.yTargetBPR, 'ko', 'MarkerSize', 4.5, 'MarkerFaceColor', [0.2 0.2 0.2]); hold on;
plot(cal.rho, cal.bpr.yFitLM, '-', 'Color', cBlue, 'LineWidth', 2.2);
plot(cal.rho, cal.yTargetHinge, '--', 'Color', cGray, 'LineWidth', 1.6);
plot(cal.rho, cal.softplus.yFitLM, '-', 'Color', cTeal, 'LineWidth', 2.1);
xlabel('Line Load Ratio \rho = V_l / (C_{train} f_l)', 'FontWeight', 'bold');
ylabel('Normalized Queue Delay Factor', 'FontWeight', 'bold');
title('(a) Nonlinear Least-Squares Smooth Calibration', 'FontWeight', 'bold');
legend({ ...
    'Target Crowding Samples', ...
    sprintf('BPR Fit: %.3f\\rho^{%.2f} (RMSE = %.4f)', cal.bpr.lm.x(1), cal.bpr.lm.x(2), cal.bpr.lm.rmse), ...
    'Piecewise Hinge max(0, \rho - 1)', ...
    sprintf('Softplus Fit (RMSE = %.4f)', cal.softplus.lm.rmse)}, ...
    'Location', 'northwest');
grid on; box on;

subplot(1, 2, 2);
semilogy(0:cal.bpr.gn.iterations, max(cal.bpr.gn.gradHist, 1e-15), '-o', 'Color', cOrange, 'LineWidth', 1.8, 'MarkerSize', 4.5); hold on;
semilogy(0:cal.bpr.lm.iterations, max(cal.bpr.lm.gradHist, 1e-15), '-s', 'Color', cBlue, 'LineWidth', 2.0, 'MarkerSize', 4.5);
semilogy(0:cal.softplus.gn.iterations, max(cal.softplus.gn.gradHist, 1e-15), '--^', 'Color', cRed, 'LineWidth', 1.6, 'MarkerSize', 4.5);
semilogy(0:cal.softplus.lm.iterations, max(cal.softplus.lm.gradHist, 1e-15), '-d', 'Color', cTeal, 'LineWidth', 2.1, 'MarkerSize', 4.5);
xlabel('Iteration k', 'FontWeight', 'bold');
ylabel('||\nabla f_{LS}(x^{(k)})||_2  (log scale)', 'FontWeight', 'bold');
title('(b) Damped Gauss-Newton vs. Levenberg-Marquardt', 'FontWeight', 'bold');
legend({'BPR: Damped Gauss-Newton', 'BPR: Levenberg-Marquardt', ...
        'Softplus: Damped Gauss-Newton', 'Softplus: Levenberg-Marquardt'}, 'Location', 'northeast');
grid on; box on;

saveFig(fig, 'fig01_ch5_nlsq_calibration.png');
close(fig);

% ==================== FIG 2: Ch.3/4/7 Algorithm Convergence & Scalability ====================
b8 = suite.exp2_bench.m8;
s = b8.single;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1340 450]);

subplot(1, 3, 1);
semilogy(0:s.steepest.iterations, max(s.steepest.gradHist, 1e-14), '-', 'Color', cGray, 'LineWidth', 1.8); hold on;
semilogy(0:s.frcg.iterations, max(s.frcg.gradHist, 1e-14), '-', 'Color', cOrange, 'LineWidth', 1.9);
semilogy(0:s.bfgs.iterations, max(s.bfgs.gradHist, 1e-14), '-o', 'Color', cBlue, 'LineWidth', 2.0, 'MarkerSize', 4);
semilogy(0:s.dogleg.iterations, max(s.dogleg.gradHist, 1e-14), '-s', 'Color', cRed, 'LineWidth', 2.2, 'MarkerSize', 5);
xlabel('Iteration k', 'FontWeight', 'bold');
ylabel('||g(f^{(k)})||_2', 'FontWeight', 'bold');
title('(a) Gradient Norm Decay (m = 8 Lines)', 'FontWeight', 'bold');
legend({'Steepest Descent (Ch.4.1)', 'Restarted FR-CG (Ch.4.3)', ...
        'BFGS Quasi-Newton (Ch.4.4)', 'Trust-Region Dog-leg (Ch.3.7)'}, 'Location', 'northeast');
grid on; box on;

subplot(1, 3, 2);
semilogy(0:s.steepest.iterations, max(s.steepest.objHist - s.fOptVal, 1e-14), '-', 'Color', cGray, 'LineWidth', 1.8); hold on;
semilogy(0:s.frcg.iterations, max(s.frcg.objHist - s.fOptVal, 1e-14), '-', 'Color', cOrange, 'LineWidth', 1.9);
semilogy(0:s.bfgs.iterations, max(s.bfgs.objHist - s.fOptVal, 1e-14), '-o', 'Color', cBlue, 'LineWidth', 2.0, 'MarkerSize', 4);
semilogy(0:s.dogleg.iterations, max(s.dogleg.objHist - s.fOptVal, 1e-14), '-s', 'Color', cRed, 'LineWidth', 2.2, 'MarkerSize', 5);
xlabel('Iteration k', 'FontWeight', 'bold');
ylabel('L(f^{(k)}) - L^*', 'FontWeight', 'bold');
title('(b) Objective Gap Convergence (m = 8 Lines)', 'FontWeight', 'bold');
grid on; box on;

subplot(1, 3, 3);
dims = [3, 8, 18];
tDual = [suite.exp2_bench.m3.alm.dualNewton.elapsedMs, ...
         suite.exp2_bench.m8.alm.dualNewton.elapsedMs, ...
         suite.exp2_bench.m18.alm.dualNewton.elapsedMs];
tDog  = [suite.exp2_bench.m3.alm.dogleg.elapsedMs, ...
         suite.exp2_bench.m8.alm.dogleg.elapsedMs, ...
         suite.exp2_bench.m18.alm.dogleg.elapsedMs];
tBFGS = [suite.exp2_bench.m3.alm.bfgs.elapsedMs, ...
         suite.exp2_bench.m8.alm.bfgs.elapsedMs, ...
         suite.exp2_bench.m18.alm.bfgs.elapsedMs];
tFRCG = [suite.exp2_bench.m3.alm.frcg.elapsedMs, ...
         suite.exp2_bench.m8.alm.frcg.elapsedMs, ...
         suite.exp2_bench.m18.alm.frcg.elapsedMs];
semilogy(dims, tDual, '-d', 'Color', cTeal,  'LineWidth', 2.2, 'MarkerSize', 7); hold on;
semilogy(dims, tDog,  '-s', 'Color', cRed,   'LineWidth', 2.0, 'MarkerSize', 6);
semilogy(dims, tBFGS, '-o', 'Color', cBlue,  'LineWidth', 2.0, 'MarkerSize', 6);
semilogy(dims, tFRCG, '-^', 'Color', cOrange,'LineWidth', 1.9, 'MarkerSize', 6);
xticks(dims);
xticklabels({'3 lines', '8 lines', '18 lines (All)'});
xlabel('Controlled Network Scope', 'FontWeight', 'bold');
ylabel('Constrained Solve Time (ms, log)', 'FontWeight', 'bold');
title('(c) Scalability Across 3 / 8 / 18 Lines', 'FontWeight', 'bold');
legend({'Dual KKT (Newton, Ch.7)', 'ALM + Dog-leg (Ch.3.7)', ...
        'ALM + BFGS (Ch.4.4)', 'ALM + FR-CG (Ch.4.3)'}, 'Location', 'northwest');
grid on; box on;

saveFig(fig, 'fig02_ch347_solver_convergence.png');
close(fig);

% ==================== FIG 3: REDESIGNED Mainline Bi-Level Comparison (Sharp Contrast!) ====================
mTbl = suite.exp3_mainline.summaryTable;
% Extract key methods + Stage-1 Single-Level Dual 8L Trap (88,689.2, trEx 2,162.3)
objFault = mTbl.Objective(1);
objTrap  = suite.exp3_mainline.course8L.dualBasinObj;
trExTrap = suite.exp3_mainline.course8L.dualBasinTrEx;
objEnum  = mTbl.Objective(2);
obj3L    = mTbl.Objective(4);
obj8L    = mTbl.Objective(5);
obj18L   = mTbl.Objective(6);

trFault = mTbl.TransferExcess(1);
trEnum  = mTbl.TransferExcess(2);
tr3L    = mTbl.TransferExcess(4);
tr8L    = mTbl.TransferExcess(5);
tr18L   = mTbl.TransferExcess(6);

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1360 470]);

% --- Panel (a): Full Objective Comparison (incl. Braess Trap) ---
subplot(1, 3, 1);
lblA = {'Fault Base', 'DualTrap 8L', 'Enum 3L', 'BiLevel 3L', 'BiLevel 8L', 'BiLevel 18L'};
valA = [objFault, objTrap, objEnum, obj3L, obj8L, obj18L] / 1000;
xA = categorical(lblA, lblA);
b1 = bar(xA, valA, 0.62);
b1.FaceColor = 'flat';
b1.CData = [cLightG; cOrange; cGray; cBlue; [0.10 0.56 0.52]; cTeal];
ylabel('Total Objective J (\times 10^3)', 'FontWeight', 'bold');
title('(a) Full-Scale Objective & Trap Escape', 'FontWeight', 'bold');
ylim([60, 108]);
xtickangle(22);
grid on; box on;
for i = 1:numel(valA)
    text(i, valA(i) + 1.1, sprintf('%.2fk', valA(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold');
end
% Highlight -23.0% drop & trap escape callout
hold on;
plot([1, 6], [103.5, 103.5], '-', 'Color', cRed, 'LineWidth', 1.3);
plot([1, 1], [101.8, 103.5], '-', 'Color', cRed, 'LineWidth', 1.3);
plot([6, 6], [81.0, 103.5], '--', 'Color', cRed, 'LineWidth', 1.2);
text(3.5, 105.5, '-23.0% vs. Fault Base', 'HorizontalAlignment', 'center', ...
    'Color', cRed, 'FontSize', 9.2, 'FontWeight', 'bold');
text(2, 92.4, 'Braess Trap', 'HorizontalAlignment', 'center', ...
    'Color', cOrange, 'FontSize', 8.5, 'FontWeight', 'bold');

% --- Panel (b): ZOOMED Comparison Among Optimized Schemes (Dramatic Visual Contrast!) ---
subplot(1, 3, 2);
lblB = {'Enum 3L\n(Baseline)', 'BiLevel 3L', 'BiLevel 8L', 'BiLevel 18L'};
valB = [objEnum, obj3L, obj8L, obj18L] / 1000;
xB = 1:4;
b2 = bar(xB, valB, 0.56);
b2.FaceColor = 'flat';
b2.CData = [cGray; cBlue; [0.10 0.56 0.52]; cTeal];
hold on;
yline(objEnum / 1000, '--', 'Color', cRed, 'LineWidth', 1.4);
set(gca, 'XTick', xB, 'XTickLabel', {'Enum 3L', 'BiLevel 3L', 'BiLevel 8L', 'BiLevel 18L'});
ylabel('Total Objective J (\times 10^3, Zoomed)', 'FontWeight', 'bold');
title('(b) Zoomed Advantage Over Enum Baseline', 'FontWeight', 'bold');
ylim([75.9, 78.35]);
xtickangle(16);
grid on; box on;
deltas = [0, obj3L - objEnum, obj8L - objEnum, obj18L - objEnum];
for i = 1:4
    text(i, valB(i) + 0.06, sprintf('%.1f', valB(i)*1000), ...
        'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.1 0.15 0.25]);
    if i > 1
        % Draw vertical drop indicator from baseline dashed line to bar top
        plot([i, i], [valB(i) + 0.19, objEnum/1000 - 0.02], ':', 'Color', cRed, 'LineWidth', 1.3);
        text(i, objEnum/1000 + 0.14, sprintf('%.0f', deltas(i)), ...
            'HorizontalAlignment', 'center', 'FontSize', 9.2, 'FontWeight', 'bold', ...
            'Color', cRed, 'BackgroundColor', [1.0 0.95 0.96], 'EdgeColor', cRed, 'Margin', 2);
    end
end
text(1, objEnum/1000 + 0.28, 'Baseline (77,663)', 'HorizontalAlignment', 'center', ...
    'FontSize', 8.5, 'FontWeight', 'bold', 'Color', cGray);

% --- Panel (c): Transfer Station Overload Relief (Century Ave Bottleneck) ---
subplot(1, 3, 3);
valC = [trFault, trExTrap, trEnum, tr3L, tr8L, tr18L];
b3 = bar(xA, valC, 0.62);
b3.FaceColor = 'flat';
b3.CData = [cLightG; cOrange; cGray; cBlue; [0.10 0.56 0.52]; cTeal];
ylabel('Transfer Overload (pax/h)', 'FontWeight', 'bold');
title('(c) Century Ave Transfer Overload Relief', 'FontWeight', 'bold');
ylim([0, 2600]);
xtickangle(22);
grid on; box on;
for i = 1:numel(valC)
    text(i, valC(i) + 65, sprintf('%.0f', valC(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 9, 'FontWeight', 'bold');
end
hold on;
plot([1, 6], [2420, 2420], '-', 'Color', cTeal, 'LineWidth', 1.3);
plot([1, 1], [2310, 2420], '-', 'Color', cTeal, 'LineWidth', 1.3);
plot([6, 6], [560, 2420], '--', 'Color', cTeal, 'LineWidth', 1.2);
text(3.5, 2505, '-82.5% Overload Cut (2,179 \rightarrow 382)', 'HorizontalAlignment', 'center', ...
    'Color', cTeal, 'FontSize', 9.2, 'FontWeight', 'bold');

saveFig(fig, 'fig03_bilevel_mainline_comparison.png');
close(fig);

% ==================== FIG 4: Network-Wide Frequency Allocation (8-Line & 18-Line) ====================
opt8  = suite.exp3_mainline.course8L;
opt18 = suite.exp3_mainline.course18L;
baseH = suite.baseHeadways(:);
origH = suite.exp3_mainline.origEnum3L.bestHeadways(:);

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1240 460]);
subplot(1, 2, 1);
exOrig = max(0, 60 ./ origH - 60 ./ baseH);
ex8    = max(0, 60 ./ opt8.bestHeadways(:) - 60 ./ baseH);
ex18   = max(0, 60 ./ opt18.bestHeadways(:) - 60 ./ baseH);
activeLines = find((exOrig + ex8 + ex18) > 0.15);
lbls = arrayfun(@(l) sprintf('Line %d', l), activeLines, 'UniformOutput', false);
b4a = bar(categorical(lbls, lbls), [exOrig(activeLines), ex8(activeLines), ex18(activeLines)]);
b4a(1).FaceColor = cGray;
b4a(2).FaceColor = cBlue;
b4a(3).FaceColor = cTeal;
ylabel('Extra Trains Dispatched (trains/h)', 'FontWeight', 'bold');
title('(a) Emergency Capacity Allocation (B \leq 20)', 'FontWeight', 'bold');
legend({'Discrete Enum 3L', 'BiLevel-Opt 8L', 'BiLevel-Opt 18L'}, 'Location', 'northeast');
grid on; box on;

subplot(1, 2, 2);
b4b = bar(categorical(lbls, lbls), [baseH(activeLines), origH(activeLines), opt8.bestHeadways(activeLines), opt18.bestHeadways(activeLines)]);
b4b(1).FaceColor = cLightG;
b4b(2).FaceColor = cOrange;
b4b(3).FaceColor = cBlue;
b4b(4).FaceColor = cTeal;
ylabel('Service Headway (min)', 'FontWeight', 'bold');
title('(b) Optimal Headways vs. Normal Timetable', 'FontWeight', 'bold');
legend({'Normal', 'Discrete Enum 3L', 'BiLevel-Opt 8L', 'BiLevel-Opt 18L'}, 'Location', 'northwest');
grid on; box on;

saveFig(fig, 'fig04_network_frequency_allocation.png');
close(fig);

% ==================== FIG 5: Fisk SUE Equilibrium & 1.35x Peak-Surge Stress Test ====================
sueBefore = suite.exp4_sue_surge.sueBefore;
sueAfter8 = suite.exp4_sue_surge.sueAfter8;
surgeTbl  = suite.exp4_sue_surge.surgeTable;

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1240 460]);
subplot(1, 2, 1);
semilogy(2:sueBefore.iterations, max(sueBefore.relGap(2:end), 1e-6), '-o', 'Color', cRed, 'LineWidth', 2.0, 'MarkerFaceColor', cRed); hold on;
semilogy(2:sueAfter8.iterations, max(sueAfter8.relGap(2:end), 1e-6), '-s', 'Color', cTeal, 'LineWidth', 2.0, 'MarkerFaceColor', cTeal);
yline(1e-2, '--k', 'Convergence tol = 10^{-2}', 'LineWidth', 1.2, 'LabelHorizontalAlignment', 'left', 'FontName', 'Times New Roman');
ylim([1e-5, 2.0]);
xlim([1.8, max(8.2, sueBefore.iterations + 0.3)]);
xlabel('MSA Iteration k  (\alpha_k = 1/k)', 'FontWeight', 'bold');
ylabel('Relative Flow-Equilibrium Gap', 'FontWeight', 'bold');
title('(a) Fisk (1980) SUE Congestion Equilibrium Convergence', 'FontWeight', 'bold');
legend({'Fault Base (Unoptimized, 8 iters)', 'BiLevel-Opt 8L (Optimized, 3 iters)'}, 'Location', 'northeast');
grid on; box on;

subplot(1, 2, 2);
sDisp = {'Surge Base (1.35x)', 'Discrete Enum 3L', 'BiLevel-Opt 3L', 'BiLevel-Opt 8L'};
sLabels = categorical(sDisp, sDisp);
yyaxis left;
bSurge = bar(sLabels, [surgeTbl.LineExcess, surgeTbl.TransferExcess], 'grouped');
bSurge(1).FaceColor = cBlue;
bSurge(2).FaceColor = cOrange;
ylabel('Overload Volume (pax/h)', 'FontWeight', 'bold');
ylim([0, 5000]);
yyaxis right;
plot(sLabels, surgeTbl.SystemAvgLoss, '-ko', 'LineWidth', 2.2, 'MarkerFaceColor', 'k', 'MarkerSize', 6);
ylabel('System Average Loss (min/pax)', 'FontWeight', 'bold');
ylim([1.5, 4.7]);
title('(b) 1.35\times Peak-Surge Stress Test (Line + Transfer)', 'FontWeight', 'bold');
legend({'Line Overload', 'Transfer Overload', 'System Avg Loss'}, 'Location', 'northeast');
xtickangle(16);
grid on; box on;

saveFig(fig, 'fig05_sue_and_peak_surge.png');
close(fig);

% ==================== FIG 6: Ch.7 Dual Shadow Price & Pareto Frontier ====================
sw = suite.exp5_dual_pareto;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1240 460]);

subplot(1, 2, 1);
yyaxis left;
plot(sw.budgets, sw.lam8L, '-o', 'Color', cBlue, 'LineWidth', 2.2, 'MarkerFaceColor', cBlue); hold on;
plot(sw.budgets, sw.lam3L, '--s', 'Color', cOrange, 'LineWidth', 1.9);
ylabel('Dual Shadow Price \lambda^*(B) (loss saved / train)', 'FontWeight', 'bold');
yyaxis right;
plot(sw.budgets, sw.relGap8L, ':^', 'Color', cTeal, 'LineWidth', 1.6, 'MarkerFaceColor', cTeal);
ylabel('Relative Duality Gap  |v(P)-v(D)| / |v(P)|', 'FontWeight', 'bold');
ylim([0, 4.8e-14]);
xlabel('Emergency Fleet Budget B (extra trains/h)', 'FontWeight', 'bold');
title('(a) Lagrangian Shadow Price \lambda^*(B) & Strong Duality', 'FontWeight', 'bold');
legend({'\lambda^*(B) — 8-Line Corridor', '\lambda^*(B) — 3-Line Mainline', 'Rel. Duality Gap (8L)'}, 'Location', 'southwest');
grid on; box on;

subplot(1, 2, 2);
plot(sw.extraTrips3L, sw.trueAvgLoss3L, '--s', 'Color', cOrange, 'LineWidth', 2.0, 'MarkerSize', 6); hold on;
plot(sw.extraTrips8L, sw.trueAvgLoss8L, '-o', 'Color', cTeal, 'LineWidth', 2.2, 'MarkerFaceColor', cTeal, 'MarkerSize', 6);
xlabel('Actual Extra Trains Dispatched (trains/h)', 'FontWeight', 'bold');
ylabel('True Full-OD System Average Loss (min/pax)', 'FontWeight', 'bold');
title('(b) Bi-Level Pareto Frontier: 3-Line vs. 8-Line', 'FontWeight', 'bold');
legend({'BiLevel-Opt 3L (Lines 2, 8, 10)', 'BiLevel-Opt 8L (Corridor Network)'}, 'Location', 'northeast');
grid on; box on;

saveFig(fig, 'fig06_dual_shadow_price_pareto.png');
close(fig);

end

function saveToBoth(fh, fname, outDir, reportFigDir)
exportgraphics(fh, fullfile(outDir, fname), 'Resolution', 300);
if ~isempty(reportFigDir) && exist(reportFigDir, 'dir')
    exportgraphics(fh, fullfile(reportFigDir, fname), 'Resolution', 300);
end
end
