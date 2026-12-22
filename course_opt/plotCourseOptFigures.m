function plotCourseOptFigures(suite, outDir)
%PLOTCOURSEOPTFIGURES Generate 6 publication-grade figures for the upgraded
% Shanghai Metro optimization study (Ch.1, Ch.3, Ch.4, Ch.5, Ch.7).

if ~exist(outDir, 'dir')
    mkdir(outDir);
end

set(0, 'DefaultAxesFontSize', 10.5);
set(0, 'DefaultTextFontSize', 10.5);

% Colorblind-friendly academic palette
cBlue   = [0.12 0.40 0.72];
cOrange = [0.85 0.37 0.05];
cGreen  = [0.13 0.62 0.45];
cRed    = [0.78 0.16 0.22];
cPurple = [0.48 0.28 0.68];
cGray   = [0.42 0.46 0.52];

% ==================== FIG 1: Ch.5 Nonlinear Least-Squares Calibration ====================
cal = suite.exp1_ch5;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1180 470]);

subplot(1, 2, 1);
plot(cal.rho, cal.yTargetBPR, 'ko', 'MarkerSize', 4.5, 'MarkerFaceColor', [0.2 0.2 0.2]); hold on;
plot(cal.rho, cal.bpr.yFitLM, '-', 'Color', cBlue, 'LineWidth', 2.2);
plot(cal.rho, cal.yTargetHinge, '--', 'Color', cGray, 'LineWidth', 1.6);
plot(cal.rho, cal.softplus.yFitLM, '-', 'Color', cGreen, 'LineWidth', 2.0);
xlabel('Line Load Ratio \rho = V_l / (C \cdot f_l)');
ylabel('Normalized Queue Delay Factor');
title('Ch.5 Nonlinear Least-Squares Smooth Calibration');
legend({ ...
    'Target Crowding Data', ...
    sprintf('BPR Fit: %.3f \\rho^{%.2f} (RMSE=%.4f)', cal.bpr.lm.x(1), cal.bpr.lm.x(2), cal.bpr.lm.rmse), ...
    'Piecewise Hinge max(0, \rho - 1)', ...
    sprintf('Softplus Fit (RMSE=%.4f)', cal.softplus.lm.rmse)}, ...
    'Location', 'northwest');
grid on;

subplot(1, 2, 2);
semilogy(0:cal.bpr.gn.iterations, max(cal.bpr.gn.gradHist, 1e-15), '-o', 'Color', cOrange, 'LineWidth', 1.8, 'MarkerSize', 4); hold on;
semilogy(0:cal.bpr.lm.iterations, max(cal.bpr.lm.gradHist, 1e-15), '-s', 'Color', cBlue, 'LineWidth', 2.0, 'MarkerSize', 4);
semilogy(0:cal.softplus.gn.iterations, max(cal.softplus.gn.gradHist, 1e-15), '--^', 'Color', cRed, 'LineWidth', 1.6, 'MarkerSize', 4);
semilogy(0:cal.softplus.lm.iterations, max(cal.softplus.lm.gradHist, 1e-15), '-d', 'Color', cGreen, 'LineWidth', 2.0, 'MarkerSize', 4);
xlabel('Iteration k');
ylabel('||\nabla f(x^{(k)})||_2 (log scale)');
title('Ch.5 Gauss-Newton vs Levenberg-Marquardt Convergence');
legend({'BPR: Damped Gauss-Newton', 'BPR: Levenberg-Marquardt', ...
        'Softplus: Damped Gauss-Newton', 'Softplus: Levenberg-Marquardt'}, 'Location', 'northeast');
grid on;

exportgraphics(fig, fullfile(outDir, 'fig01_ch5_nlsq_calibration.png'), 'Resolution', 220);
close(fig);

% ==================== FIG 2: Ch.3/4/7 Algorithm Convergence & Scalability ====================
b8 = suite.exp2_bench.m8;
s = b8.single;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1320 460]);

subplot(1, 3, 1);
semilogy(0:s.steepest.iterations, max(s.steepest.gradHist, 1e-14), '-', 'Color', cGray, 'LineWidth', 1.8); hold on;
semilogy(0:s.frcg.iterations, max(s.frcg.gradHist, 1e-14), '-', 'Color', cOrange, 'LineWidth', 1.9);
semilogy(0:s.bfgs.iterations, max(s.bfgs.gradHist, 1e-14), '-o', 'Color', cBlue, 'LineWidth', 2.0, 'MarkerSize', 4);
semilogy(0:s.dogleg.iterations, max(s.dogleg.gradHist, 1e-14), '-s', 'Color', cRed, 'LineWidth', 2.2, 'MarkerSize', 5);
xlabel('Iteration k');
ylabel('||g(f^{(k)})||_2');
title('Gradient Norm Decay (m = 8 Lines)');
legend({'Steepest Descent (Ch.4.1)', 'Restarted FR-CG (Ch.4.3)', ...
        'BFGS Quasi-Newton (Ch.4.4)', 'Trust-Region Dog-leg (Ch.3.7)'}, 'Location', 'northeast');
grid on;

subplot(1, 3, 2);
semilogy(0:s.steepest.iterations, max(s.steepest.objHist - s.fOptVal, 1e-14), '-', 'Color', cGray, 'LineWidth', 1.8); hold on;
semilogy(0:s.frcg.iterations, max(s.frcg.objHist - s.fOptVal, 1e-14), '-', 'Color', cOrange, 'LineWidth', 1.9);
semilogy(0:s.bfgs.iterations, max(s.bfgs.objHist - s.fOptVal, 1e-14), '-o', 'Color', cBlue, 'LineWidth', 2.0, 'MarkerSize', 4);
semilogy(0:s.dogleg.iterations, max(s.dogleg.objHist - s.fOptVal, 1e-14), '-s', 'Color', cRed, 'LineWidth', 2.2, 'MarkerSize', 5);
xlabel('Iteration k');
ylabel('L(f^{(k)}) - L^*');
title('Objective Gap Convergence (m = 8 Lines)');
grid on;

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
semilogy(dims, tDual, '-d', 'Color', cGreen, 'LineWidth', 2.2, 'MarkerSize', 7); hold on;
semilogy(dims, tDog,  '-s', 'Color', cRed,   'LineWidth', 2.0, 'MarkerSize', 6);
semilogy(dims, tBFGS, '-o', 'Color', cBlue,  'LineWidth', 2.0, 'MarkerSize', 6);
semilogy(dims, tFRCG, '-^', 'Color', cOrange,'LineWidth', 1.9, 'MarkerSize', 6);
xticks(dims);
xticklabels({'3 lines', '8 lines', '18 lines (All)'});
xlabel('Controlled Network Scope');
ylabel('Constrained Solve Time (ms, log)');
title('Scalability Across 3 / 8 / 18 Metro Lines');
legend({'Ch.7 Dual KKT (Newton)', 'ALM + Trust-Region Dog-leg', ...
        'ALM + BFGS', 'ALM + FR-CG'}, 'Location', 'northwest');
grid on;

exportgraphics(fig, fullfile(outDir, 'fig02_ch347_solver_convergence.png'), 'Resolution', 220);
close(fig);

% ==================== FIG 3: Mainline Bi-Level Performance Comparison ====================
mTbl = suite.exp3_mainline.summaryTable;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1280 500]);
xLabels = categorical(mTbl.Method, mTbl.Method);

subplot(1, 3, 1);
b1 = bar(xLabels, mTbl.Objective / 1000);
b1.FaceColor = 'flat';
barColors = [cGray; cOrange; cPurple; cBlue; cGreen; cRed];
for i = 1:min(height(mTbl), size(barColors, 1))
    b1.CData(i, :) = barColors(i, :);
end
ylabel('Total Objective (\times 10^3)');
title('True Full-OD Simulator Objective (B \leq 20)');
ylim([0, 112]);
xtickangle(22);
grid on;
for i = 1:height(mTbl)
    text(i, mTbl.Objective(i)/1000 + 2.2, sprintf('%.1fk', mTbl.Objective(i)/1000), ...
        'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold');
end

subplot(1, 3, 2);
b2 = bar(xLabels, mTbl.SystemAvgLoss);
b2.FaceColor = 'flat';
for i = 1:min(height(mTbl), size(barColors, 1))
    b2.CData(i, :) = barColors(i, :);
end
ylabel('System Average Loss (min/pax)');
title('System Average Loss');
ylim([0, 2.7]);
xtickangle(22);
grid on;
for i = 1:height(mTbl)
    text(i, mTbl.SystemAvgLoss(i) + 0.06, sprintf('%.3f', mTbl.SystemAvgLoss(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold');
end

subplot(1, 3, 3);
b3 = bar(xLabels, mTbl.TransferExcess);
b3.FaceColor = 'flat';
for i = 1:min(height(mTbl), size(barColors, 1))
    b3.CData(i, :) = barColors(i, :);
end
ylabel('Transfer Overload (pax/h)');
title('Transfer Station Overload Relief');
ylim([0, 2500]);
xtickangle(22);
grid on;
for i = 1:height(mTbl)
    text(i, mTbl.TransferExcess(i) + 60, sprintf('%.0f', mTbl.TransferExcess(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold');
end

exportgraphics(fig, fullfile(outDir, 'fig03_bilevel_mainline_comparison.png'), 'Resolution', 220);
close(fig);

% ==================== FIG 4: Network-Wide Frequency Allocation (8-Line & 18-Line) ====================
opt8  = suite.exp3_mainline.course8L;
opt18 = suite.exp3_mainline.course18L;
baseH = suite.baseHeadways(:);
origH = suite.exp3_mainline.origEnum3L.bestHeadways(:);

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1240 480]);
subplot(1, 2, 1);
exOrig = max(0, 60 ./ origH - 60 ./ baseH);
ex8    = max(0, 60 ./ opt8.bestHeadways(:) - 60 ./ baseH);
ex18   = max(0, 60 ./ opt18.bestHeadways(:) - 60 ./ baseH);
activeLines = find((exOrig + ex8 + ex18) > 0.15);
lbls = arrayfun(@(l) sprintf('L%d', l), activeLines, 'UniformOutput', false);
bar(categorical(lbls, lbls), [exOrig(activeLines), ex8(activeLines), ex18(activeLines)]);
ylabel('Extra Trains Dispatched (trains/hour)');
title('Emergency Resource Allocation Across Shanghai Metro Lines (B \leq 20)');
legend({'Orig 3L Enum (8-OD)', 'CourseOpt 8L (Full-OD)', 'CourseOpt 18L (Full-OD)'}, 'Location', 'northeast');
grid on;

subplot(1, 2, 2);
bar(categorical(lbls, lbls), [baseH(activeLines), origH(activeLines), opt8.bestHeadways(activeLines), opt18.bestHeadways(activeLines)]);
ylabel('Headway (minutes)');
title('Resulting Optimal Headways vs Normal Timetable');
legend({'Normal', 'Orig 3L Enum', 'CourseOpt 8L', 'CourseOpt 18L'}, 'Location', 'northwest');
grid on;

exportgraphics(fig, fullfile(outDir, 'fig04_network_frequency_allocation.png'), 'Resolution', 220);
close(fig);

% ==================== FIG 5: Fisk SUE Equilibrium & 1.35x Peak-Surge Stress Test ====================
sueBefore = suite.exp4_sue_surge.sueBefore;
sueAfter8 = suite.exp4_sue_surge.sueAfter8;
surgeTbl  = suite.exp4_sue_surge.surgeTable;

fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1220 470]);
subplot(1, 2, 1);
semilogy(2:sueBefore.iterations, max(sueBefore.relGap(2:end), 1e-6), '-o', 'Color', cRed, 'LineWidth', 2.0, 'MarkerFaceColor', cRed); hold on;
semilogy(2:sueAfter8.iterations, max(sueAfter8.relGap(2:end), 1e-6), '-s', 'Color', cGreen, 'LineWidth', 2.0, 'MarkerFaceColor', cGreen);
yline(1e-2, '--k', 'Convergence tol = 10^{-2}', 'LineWidth', 1.2, 'LabelHorizontalAlignment', 'left');
ylim([1e-5, 2.0]);
xlim([1.8, max(8.2, sueBefore.iterations + 0.3)]);
xlabel('MSA Iteration k (step size \alpha_k = 1/k)');
ylabel('Relative Flow-Equilibrium Gap');
title('Fisk (1980) SUE Congestion Equilibrium Convergence');
legend({'Fault Base (Unoptimized, 8 iters)', 'CourseOpt 8L (Optimized, 3 iters)'}, 'Location', 'northeast');
grid on;

subplot(1, 2, 2);
sLabels = categorical(surgeTbl.Method, surgeTbl.Method);
yyaxis left;
bSurge = bar(sLabels, [surgeTbl.LineExcess, surgeTbl.TransferExcess], 'grouped');
bSurge(1).FaceColor = cBlue;
bSurge(2).FaceColor = cOrange;
ylabel('Overload Volume (pax/hour)');
ylim([0, 5000]);
yyaxis right;
plot(sLabels, surgeTbl.SystemAvgLoss, '-ko', 'LineWidth', 2.2, 'MarkerFaceColor', 'k', 'MarkerSize', 6);
ylabel('System Average Loss (min/pax)');
ylim([1.5, 4.7]);
title('1.35\times Peak-Surge Stress Test (Line + Transfer Queuing)');
legend({'Line Overload', 'Transfer Overload', 'System Avg Loss'}, 'Location', 'northeast');
xtickangle(18);
grid on;

exportgraphics(fig, fullfile(outDir, 'fig05_sue_and_peak_surge.png'), 'Resolution', 220);
close(fig);

% ==================== FIG 6: Ch.7 Dual Shadow Price & Pareto Frontier ====================
sw = suite.exp5_dual_pareto;
fig = figure('Visible', 'off', 'Color', 'w', 'Position', [80 80 1220 470]);

subplot(1, 2, 1);
yyaxis left;
plot(sw.budgets, sw.lam8L, '-o', 'Color', cBlue, 'LineWidth', 2.2, 'MarkerFaceColor', cBlue); hold on;
plot(sw.budgets, sw.lam3L, '--s', 'Color', cOrange, 'LineWidth', 1.9);
ylabel('Dual Shadow Price \lambda^*(B) (loss saved / extra train)');
yyaxis right;
plot(sw.budgets, sw.relGap8L, ':^', 'Color', cGreen, 'LineWidth', 1.6, 'MarkerFaceColor', cGreen);
ylabel('Relative Duality Gap (|v(P)-v(D)| / |v(P)|)');
ylim([0, 4.8e-14]);
xlabel('Emergency Fleet Budget B (extra trains/hour)');
title('Ch.7 Lagrangian Shadow Price \lambda^*(B) & Strong Duality');
legend({'\lambda^*(B) — 8-Line Network', '\lambda^*(B) — 3-Line Mainline', 'Rel. Duality Gap (8L)'}, 'Location', 'southwest');
grid on;

subplot(1, 2, 2);
plot(sw.extraTrips3L, sw.trueAvgLoss3L, '--s', 'Color', cOrange, 'LineWidth', 2.0, 'MarkerSize', 6); hold on;
plot(sw.extraTrips8L, sw.trueAvgLoss8L, '-o', 'Color', cBlue, 'LineWidth', 2.2, 'MarkerFaceColor', cBlue, 'MarkerSize', 6);
xlabel('Actual Extra Trains Dispatched (trains/hour)');
ylabel('True Full-OD System Average Loss (min/pax)');
title('Pareto Tradeoff: 3-Line vs 8-Line Network Optimization');
legend({'CourseOpt 3L (Lines 2,8,10)', 'CourseOpt 8L (Corridor Network)'}, 'Location', 'northeast');
grid on;

exportgraphics(fig, fullfile(outDir, 'fig06_dual_shadow_price_pareto.png'), 'Resolution', 220);
close(fig);
end
