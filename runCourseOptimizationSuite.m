%% Shanghai Metro Disruption Optimization — Course Methods Upgrade Suite
% Integrates Chapters 1, 3, 4, 5, and 7 of the Optimization Method course
% into the Shanghai Metro Line 2 ("People's Square - East Nanjing Rd")
% short-segment disruption problem while keeping all original baseline files
% untouched for strict apples-to-apples verification.
%
% Author: ShawdeanDory
% Output: output/course_opt/{course_opt_results.mat, *.csv, fig01..fig06.png}

clear; clc; close all;
addpath(fullfile(pwd, 'course_opt'));
rng(20260610);

outDir = fullfile(pwd, 'output', 'course_opt');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

fprintf('======================================================================\n');
fprintf('  Shanghai Metro Disruption Optimization — Course Methods Suite\n');
fprintf('======================================================================\n');

%% 0. Build Identical Network, Disruption & Full-OD Demand as main.m
net = buildShanghaiNetwork();
params = struct();
params.periodMinutes = 60;
params.timeStepMinutes = 5;
params.trainCapacity = 850;
params.stationTransferCapacity = 4300;
params.alpha = 1.0;
params.beta = 3.0;
params.gamma = 120.0;
params.eta = 50.0;
params.noPathPenaltyMinutes = 75;
params.queuePenaltyWeight = 0.35;
params.stationDelayFactor = 8;
params.numCandidatePaths = 2;
params.optimizationCandidatePaths = 1;
params.congestionFeedbackIterations = 3;
params.optimizationFeedbackIterations = 1;
params.optimizationSampleSize = 8;
params.minSafeHeadway = 1.5;
params.headwayStep = 0.5;
params.maxExtraTripsPerHour = 20;
params.feedbackDamping = 0.65;
params.linePenaltyPerRideEdgeFactor = 0.30;
params.logitTheta = 0.22;
params.pathShareCutoff = 0.01;
params.pathPenaltyMinutes = 18;
params.shuttleCapacity = 1200;
params.shuttleHeadway = 5;
params.shuttleActivationCost = 800;

baseHeadways = net.defaultHeadways(:);

line2 = 2;
line2Name   = net.lineNames{line2};
people      = net.routes{line2}{12};
nanjingEast = net.routes{line2}{13};
lujiazui    = net.routes{line2}{14};
dongchang   = net.routes{line2}{15};
xujiahui    = net.routes{1}{8};
shRailway   = net.routes{1}{16};

rawDemand = generateDemand(net, params, 80, 40000);
extra = table({lujiazui; dongchang; lujiazui; dongchang}, ...
              {xujiahui; shRailway; shRailway; xujiahui}, ...
              [20; 25; 30; 35], [520; 460; 380; 340], ...
              'VariableNames', {'origin','destination','departMinute','volume'});
rawDemand = [rawDemand; extra];

normalNet = applyDisruption(net, struct('type', 'normal', 'name', 'normal'));
lineScenario = struct('type', 'lineSegment', 'name', 'short segment fault', ...
    'line', line2Name, 'fromStation', people, 'toStation', nanjingEast);
lineNet = applyDisruption(net, lineScenario);
shortShuttleNet = addBusShuttle(lineNet, people, nanjingEast, line2Name, 6);

connectivity = validateConnectivity(normalNet, lineNet, shortShuttleNet, rawDemand);
keepDemand = connectivity.normalReachable & ~(connectivity.causedByDisruption & ~connectivity.shuttleReachable);
demand = rawDemand(keepDemand, :);

[normalAssign, baselineTimes] = assignPassengers(normalNet, demand, baseHeadways, [], params);
normalMetrics = simulateQueues(normalNet, normalAssign, baseHeadways, baseHeadways, baselineTimes, params);
[lineAssignBefore, ~] = assignPassengers(lineNet, demand, baseHeadways, baselineTimes, params);
lineBefore = simulateQueues(lineNet, lineAssignBefore, baseHeadways, baseHeadways, baselineTimes, params);

% Prepare precomputed integer-index graph & verify BIT-FOR-BIT match with assignPassengers.m
lineNetFast = prepareFastNet(lineNet);
tVerify0 = tic;
[fastAssignBefore, ~] = assignPassengersFast(lineNetFast, demand, baseHeadways, baselineTimes, params);
tFastOne = toc(tVerify0);
fastBefore = simulateQueues(lineNetFast, fastAssignBefore, baseHeadways, baseHeadways, baselineTimes, params);
verifyDiff = abs(fastBefore.objective - lineBefore.objective);
fprintf('[Verify] Fast evaluator match error = %.2e (1 full-OD eval = %.3f s)\n', verifyDiff, tFastOne);
assert(verifyDiff < 1e-6, 'assignPassengersFast mismatch with assignPassengers!');

fprintf('[Base] OD pairs: %d (total pax: %.0f)\n', height(demand), sum(demand.volume));
fprintf('[Base] Normal     : obj=%.1f, avgLoss=%.3f, trEx=%.1f\n', ...
    normalMetrics.objective, normalMetrics.systemAverageLoss, normalMetrics.transferExcess);
fprintf('[Base] Fault Base : obj=%.1f, avgLoss=%.3f, trEx=%.1f, lineEx=%.1f\n', ...
    lineBefore.objective, lineBefore.systemAverageLoss, lineBefore.transferExcess, lineBefore.lineExcess);

%% ==================== EXP 1: Ch.5 Nonlinear Least-Squares Calibration ====================
fprintf('\n--- EXP 1: Ch.5 Nonlinear Least-Squares Calibration (GN vs L-M) ---\n');
exp1_ch5 = fitSmoothCongestionCh5();
tExp1 = table( ...
    {'BPR (GN)'; 'BPR (LM)'; 'Softplus (GN)'; 'Softplus (LM)'}, ...
    [exp1_ch5.bpr.gn.iterations; exp1_ch5.bpr.lm.iterations; exp1_ch5.softplus.gn.iterations; exp1_ch5.softplus.lm.iterations], ...
    [exp1_ch5.bpr.gn.rmse; exp1_ch5.bpr.lm.rmse; exp1_ch5.softplus.gn.rmse; exp1_ch5.softplus.lm.rmse], ...
    [exp1_ch5.bpr.gn.gradNorm; exp1_ch5.bpr.lm.gradNorm; exp1_ch5.softplus.gn.gradNorm; exp1_ch5.softplus.lm.gradNorm], ...
    [exp1_ch5.bpr.gn.elapsedMs; exp1_ch5.bpr.lm.elapsedMs; exp1_ch5.softplus.gn.elapsedMs; exp1_ch5.softplus.lm.elapsedMs], ...
    'VariableNames', {'ModelSolver','Iterations','RMSE','FinalGradNorm','TimeMs'});
disp(tExp1);
writetable(tExp1, fullfile(outDir, 'exp1_ch5_nlsq.csv'));

%% ==================== EXP 2: Ch.1 / Ch.3 / Ch.4 / Ch.7 Solver Benchmark ====================
fprintf('\n--- EXP 2: Ch.1/3/4/7 Convex Solver Benchmark & Scalability (m=3, 8, 18) ---\n');
lines3  = [2, 8, 10];
lines8  = [1, 2, 4, 8, 9, 10, 12, 14];
lines18 = 1:18;

prob3  = buildConvexSubproblem(lineNet, lineAssignBefore, baseHeadways, baselineTimes, lines3,  params, 0.05);
prob8  = buildConvexSubproblem(lineNet, lineAssignBefore, baseHeadways, baselineTimes, lines8,  params, 0.05);
prob18 = buildConvexSubproblem(lineNet, lineAssignBefore, baseHeadways, baselineTimes, lines18, params, 0.05);

fprintf('Convexity Check (Ch.1 Thm 1.2.19): m=3 minEig=%.3f, m=8 minEig=%.3f, m=18 minEig=%.3f (strictly convex=%d)\n', ...
    prob3.convexityCheck.minEigAtUpper, prob8.convexityCheck.minEigAtUpper, prob18.convexityCheck.minEigAtUpper, ...
    prob18.convexityCheck.isStrictlyConvex);

bench3  = solveCourseBenchmarkCh4(prob3);
bench8  = solveCourseBenchmarkCh4(prob8);
bench18 = solveCourseBenchmarkCh4(prob18);

exp2_bench = struct('m3', bench3, 'm8', bench8, 'm18', bench18, ...
    'prob3', prob3, 'prob8', prob8, 'prob18', prob18);

% Build clean benchmark comparison CSV across m=3, 8, 18
rows = {};
for tag = {'m3', 'm8', 'm18'}
    b = exp2_bench.(tag{1});
    a = b.alm;
    dRef = a.dualNewton;
    rows(end+1, :) = {b.m, 'DualKKT_Newton (Ch.7+4.2)', dRef.primalVal, dRef.relDualityGap, 0.0, dRef.kkt.stationarity, dRef.kkt.primalViolation, dRef.outerIters, dRef.innerEvals, dRef.elapsedMs, dRef.lamStar}; %#ok<SAGROW>
    rows(end+1, :) = {b.m, 'DualKKT_Golden (Ch.7+3.2)', a.dualGolden.primalVal, a.dualGolden.relDualityGap, norm(a.dualGolden.fStar - dRef.fStar, inf), a.dualGolden.kkt.stationarity, a.dualGolden.kkt.primalViolation, a.dualGolden.outerIters, a.dualGolden.innerEvals, a.dualGolden.elapsedMs, a.dualGolden.lamStar}; %#ok<SAGROW>
    rows(end+1, :) = {b.m, 'DualKKT_Quad3  (Ch.7+3.3)', a.dualQuad3.primalVal, a.dualQuad3.relDualityGap, norm(a.dualQuad3.fStar - dRef.fStar, inf), a.dualQuad3.kkt.stationarity, a.dualQuad3.kkt.primalViolation, a.dualQuad3.outerIters, a.dualQuad3.innerEvals, a.dualQuad3.elapsedMs, a.dualQuad3.lamStar}; %#ok<SAGROW>
    for nm = {'dogleg', 'bfgs', 'frcg', 'steepest'}
        s = a.(nm{1});
        rows(end+1, :) = {b.m, s.name, s.primalVal, s.relErrVsDual, s.fInfErrVsDual, s.kktStationarity, s.primalViolation, s.totalInnerIters, s.totalEvals, s.elapsedMs, s.lamStar}; %#ok<SAGROW>
    end
end
tExp2 = cell2table(rows, 'VariableNames', ...
    {'NumLines','Solver','PrimalObj','RelGapOrErr','MaxFreqErr','KKTStationarity','PrimalViol','Iters','Evals','TimeMs','ShadowPriceLam'});
disp(tExp2);
writetable(tExp2, fullfile(outDir, 'exp2_solver_benchmark.csv'));

%% ==================== EXP 3: Bi-Level Mainline Upgrade (Exact Full-OD Simulator) ====================
fprintf('\n--- EXP 3: Mainline Bi-Level Upgrade (Exact Full-OD Simulator, B <= 20) ---\n');

% 3.1 Original baseline: 3-line brute force with 8-OD sampling (exact main.m call)
t0 = tic;
[origH3, origTrace3] = optimizeHeadways(lineNet, demand, baseHeadways, net.lineNames(lines3), baselineTimes, params);
tOrigEnum = toc(t0);
[origAssign3, ~] = assignPassengersFast(lineNetFast, demand, origH3, baselineTimes, params);
origMetrics3 = simulateQueues(lineNetFast, origAssign3, origH3, baseHeadways, baselineTimes, params);
fprintf('  [3.1] Orig 3L Enum (8-OD) : obj=%.1f, avgLoss=%.3f, trEx=%.1f (%.2fs)\n', ...
    origMetrics3.objective, origMetrics3.systemAverageLoss, origMetrics3.transferExcess, tOrigEnum);

% 3.2 Diagnostic baseline: 3-line discrete enum on FULL OD (fixing 8-OD distortion)
t0 = tic;
[fullEnumH3, fullEnumMetrics3, fullEnumTested] = runFastFullODEnum3L(lineNetFast, demand, baseHeadways, lines3, baselineTimes, params);
tFullEnum = toc(t0);
fprintf('  [3.2] Full-OD 3L Enum     : obj=%.1f, avgLoss=%.3f, trEx=%.1f (%d evals, %.2fs)\n', ...
    fullEnumMetrics3.objective, fullEnumMetrics3.systemAverageLoss, fullEnumMetrics3.transferExcess, fullEnumTested, tFullEnum);

% 3.3 CourseOpt 3L (continuous f_l on lines {2, 8, 10})
opt3Opts = struct('stage1Iters', 3, 'stage2Iters', 6, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 3);
course3L = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines3, params, opt3Opts);
fprintf('  [3.3] CourseOpt 3L        : obj=%.1f, avgLoss=%.3f, trEx=%.1f (%d evals, %.2fs)\n', ...
    course3L.metrics.objective, course3L.metrics.systemAverageLoss, course3L.metrics.transferExcess, course3L.evalCount, course3L.elapsedSec);

% 3.4 CourseOpt 8L (8 corridor lines {1,2,4,8,9,10,12,14}, SAME B=20, hierarchical warm-start)
opt8Opts = struct('stage1Iters', 3, 'stage2Iters', 6, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, ...
    'activeSubDim', 8, 'warmStartHeadways', course3L.bestHeadways);
course8L = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines8, params, opt8Opts);
fprintf('  [3.4] CourseOpt 8L        : obj=%.1f (pure-dual basin=%.1f), avgLoss=%.3f, trEx=%.1f (%d evals, %.2fs)\n', ...
    course8L.metrics.objective, course8L.dualBasinObj, course8L.metrics.systemAverageLoss, course8L.metrics.transferExcess, course8L.evalCount, course8L.elapsedSec);

% 3.5 CourseOpt 18L (ALL 18 Shanghai Metro lines, SAME B=20, hierarchical warm-start)
opt18Opts = struct('stage1Iters', 3, 'stage2Iters', 6, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, ...
    'activeSubDim', 10, 'warmStartHeadways', course8L.bestHeadways);
course18L = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines18, params, opt18Opts);
fprintf('  [3.5] CourseOpt 18L       : obj=%.1f (pure-dual basin=%.1f), avgLoss=%.3f, trEx=%.1f (%d evals, %.2fs)\n', ...
    course18L.metrics.objective, course18L.dualBasinObj, course18L.metrics.systemAverageLoss, course18L.metrics.transferExcess, course18L.evalCount, course18L.elapsedSec);

mMethods = {'Fault Base'; 'Orig 3L Enum (8-OD)'; 'Full-OD 3L Enum'; 'CourseOpt 3L'; 'CourseOpt 8L'; 'CourseOpt 18L'};
mArr = [lineBefore, origMetrics3, fullEnumMetrics3, course3L.metrics, course8L.metrics, course18L.metrics];
mEvals = [1; origTrace3.numTested; fullEnumTested; course3L.evalCount; course8L.evalCount; course18L.evalCount];
mTimes = [0; tOrigEnum; tFullEnum; course3L.elapsedSec; course8L.elapsedSec; course18L.elapsedSec];

summaryTable = table( ...
    mMethods, ...
    arrayfun(@(x) x.objective, mArr)', ...
    arrayfun(@(x) x.systemLoss, mArr)', ...
    arrayfun(@(x) x.systemAverageLoss, mArr)', ...
    arrayfun(@(x) x.avgCongestionDelay, mArr)', ...
    arrayfun(@(x) x.transferExcess, mArr)', ...
    arrayfun(@(x) x.lineExcess, mArr)', ...
    arrayfun(@(x) x.totalExtraTrips, mArr)', ...
    arrayfun(@(x) x.dispatchCost, mArr)', ...
    mEvals, mTimes, ...
    'VariableNames', {'Method','Objective','SystemLoss','SystemAvgLoss','AvgDelay','TransferExcess','LineExcess','ExtraTrips','DispatchCost','SimEvals','WallTimeSec'});
disp(summaryTable);
writetable(summaryTable, fullfile(outDir, 'exp3_mainline_comparison.csv'));

% Print detailed optimal headway plans
fprintf('\nOptimal Headway Comparison (changed lines):\n');
allOptTable = table((1:18)', baseHeadways, origH3(:), fullEnumH3(:), ...
    course3L.bestHeadways(:), course8L.bestHeadways(:), course18L.bestHeadways(:), ...
    'VariableNames', {'Line','NormalH','OrigEnum3L','FullEnum3L','Course3L','Course8L','Course18L'});
disp(allOptTable);
writetable(allOptTable, fullfile(outDir, 'exp3_optimal_headways.csv'));

exp3_mainline = struct( ...
    'summaryTable', summaryTable, ...
    'headwayTable', allOptTable, ...
    'origEnum3L', struct('bestHeadways', origH3, 'metrics', origMetrics3, 'trace', origTrace3, 'timeSec', tOrigEnum), ...
    'fullEnum3L', struct('bestHeadways', fullEnumH3, 'metrics', fullEnumMetrics3, 'numTested', fullEnumTested, 'timeSec', tFullEnum), ...
    'course3L', course3L, ...
    'course8L', course8L, ...
    'course18L', course18L);

%% ==================== EXP 4: Fisk SUE Equilibrium & 1.35x Peak-Surge Stress Test ====================
fprintf('\n--- EXP 4: Fisk (1980) SUE Convergence & 1.35x Peak-Surge Stress Test ---\n');
[~, sueMetricsBefore, sueBefore] = assignPassengersSUE(lineNetFast, demand, baseHeadways, baseHeadways, baselineTimes, params, 25, 1e-2);
[~, sueMetricsAfter8, sueAfter8] = assignPassengersSUE(lineNetFast, demand, course8L.bestHeadways, baseHeadways, baselineTimes, params, 25, 1e-2);
fprintf('SUE MSA Convergence: FaultBase iters=%d (gap=%.2e, eqTrEx=%.1f) | CourseOpt8L iters=%d (gap=%.2e, eqTrEx=%.1f)\n', ...
    sueBefore.iterations, sueBefore.relGap(end), sueMetricsBefore.equilibriumTransferExcess, ...
    sueAfter8.iterations, sueAfter8.relGap(end), sueMetricsAfter8.equilibriumTransferExcess);

% 1.35x Peak-Surge Stress Test (activates BOTH line capacity overload and transfer overload!)
surgeDemand = demand;
surgeDemand.volume = round(1.35 * demand.volume);
[surgeBeforeAssign, ~] = assignPassengersFast(lineNetFast, surgeDemand, baseHeadways, baselineTimes, params);
surgeBefore = simulateQueues(lineNetFast, surgeBeforeAssign, baseHeadways, baseHeadways, baselineTimes, params);

[surgeOrigH3, ~] = optimizeHeadways(lineNet, surgeDemand, baseHeadways, net.lineNames(lines3), baselineTimes, params);
[surgeOrigAssign3, ~] = assignPassengersFast(lineNetFast, surgeDemand, surgeOrigH3, baselineTimes, params);
surgeOrig3 = simulateQueues(lineNetFast, surgeOrigAssign3, surgeOrigH3, baseHeadways, baselineTimes, params);

surgeCourse3L = optimizeBiLevelCourse(lineNetFast, surgeDemand, baseHeadways, baselineTimes, lines3, params, opt3Opts);
surgeOpts8 = opt8Opts;
surgeOpts8.warmStartHeadways = surgeCourse3L.bestHeadways;
surgeCourse8L = optimizeBiLevelCourse(lineNetFast, surgeDemand, baseHeadways, baselineTimes, lines8, params, surgeOpts8);

surgeMethods = {'Surge Base (1.35x)'; 'Orig 3L Enum (8-OD)'; 'CourseOpt 3L'; 'CourseOpt 8L'};
sArr = [surgeBefore, surgeOrig3, surgeCourse3L.metrics, surgeCourse8L.metrics];
surgeTable = table( ...
    surgeMethods, ...
    arrayfun(@(x) x.objective, sArr)', ...
    arrayfun(@(x) x.systemAverageLoss, sArr)', ...
    arrayfun(@(x) x.lineExcess, sArr)', ...
    arrayfun(@(x) x.transferExcess, sArr)', ...
    arrayfun(@(x) x.totalExtraTrips, sArr)', ...
    'VariableNames', {'Method','Objective','SystemAvgLoss','LineExcess','TransferExcess','ExtraTrips'});
disp(surgeTable);
writetable(surgeTable, fullfile(outDir, 'exp4_surge_stress_test.csv'));

exp4_sue_surge = struct('sueBefore', sueBefore, 'sueAfter8', sueAfter8, ...
    'sueMetricsBefore', sueMetricsBefore, 'sueMetricsAfter8', sueMetricsAfter8, ...
    'surgeTable', surgeTable, 'surgeCourse8L', surgeCourse8L);

%% ==================== EXP 5: Ch.7 Dual Shadow Price & Pareto Frontier ====================
fprintf('\n--- EXP 5: Ch.7 Dual Shadow Price lam*(B) & Budget Pareto Frontier ---\n');
budgets = [5, 10, 15, 20, 25, 30, 35]';
nB = numel(budgets);
lam3L = zeros(nB, 1); lam8L = zeros(nB, 1);
relGap8L = zeros(nB, 1);
extraTrips3L = zeros(nB, 1); extraTrips8L = zeros(nB, 1);
trueAvgLoss3L = zeros(nB, 1); trueAvgLoss8L = zeros(nB, 1);
trueObj3L = zeros(nB, 1); trueObj8L = zeros(nB, 1);

fastOpts3 = struct('stage1Iters', 2, 'stage2Iters', 3, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 3);
fastOpts8 = struct('stage1Iters', 2, 'stage2Iters', 3, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 8);

for i = 1:nB
    pB = params;
    pB.maxExtraTripsPerHour = budgets(i);

    % Fixed-flow dual shadow prices at fault base
    pr3 = buildConvexSubproblem(lineNet, lineAssignBefore, baseHeadways, baselineTimes, lines3, pB, 0.05);
    d3  = solveLagrangianDualKKT(pr3, 'newton');
    lam3L(i) = d3.lamStar;

    pr8 = buildConvexSubproblem(lineNet, lineAssignBefore, baseHeadways, baselineTimes, lines8, pB, 0.05);
    d8  = solveLagrangianDualKKT(pr8, 'newton');
    lam8L(i) = d8.lamStar;
    relGap8L(i) = d8.relDualityGap;

    % Bi-level true Pareto evaluation (hierarchical warm-start r3 -> r8)
    r3 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines3, pB, fastOpts3);
    opts8B = fastOpts8;
    opts8B.warmStartHeadways = r3.bestHeadways;
    r8 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines8, pB, opts8B);

    extraTrips3L(i)  = r3.metrics.totalExtraTrips;
    trueAvgLoss3L(i) = r3.metrics.systemAverageLoss;
    trueObj3L(i)     = r3.metrics.objective;

    extraTrips8L(i)  = r8.metrics.totalExtraTrips;
    trueAvgLoss8L(i) = r8.metrics.systemAverageLoss;
    trueObj8L(i)     = r8.metrics.objective;
end

tExp5 = table(budgets, lam3L, lam8L, relGap8L, extraTrips3L, trueAvgLoss3L, trueObj3L, ...
    extraTrips8L, trueAvgLoss8L, trueObj8L, ...
    'VariableNames', {'BudgetB','ShadowPrice3L','ShadowPrice8L','RelDualGap8L', ...
    'ExtraTrips3L','AvgLoss3L','Obj3L','ExtraTrips8L','AvgLoss8L','Obj8L'});
disp(tExp5);
writetable(tExp5, fullfile(outDir, 'exp5_dual_shadow_pareto.csv'));

exp5_dual_pareto = struct('budgets', budgets, 'lam3L', lam3L, 'lam8L', lam8L, ...
    'relGap8L', relGap8L, 'extraTrips3L', extraTrips3L, 'trueAvgLoss3L', trueAvgLoss3L, ...
    'extraTrips8L', extraTrips8L, 'trueAvgLoss8L', trueAvgLoss8L, 'table', tExp5);

%% ==================== Save Everything & Render 6 Figures ====================
suite = struct();
suite.baseHeadways = baseHeadways;
suite.normalMetrics = normalMetrics;
suite.lineBefore = lineBefore;
suite.exp1_ch5 = exp1_ch5;
suite.exp2_bench = exp2_bench;
suite.exp3_mainline = exp3_mainline;
suite.exp4_sue_surge = exp4_sue_surge;
suite.exp5_dual_pareto = exp5_dual_pareto;

save(fullfile(outDir, 'course_opt_results.mat'), 'suite', 'params');
fprintf('\nRendering 6 publication-grade figures into %s ...\n', outDir);
plotCourseOptFigures(suite, outDir);
fprintf('ALL DONE! Outputs saved to %s\n', outDir);

function [bestH, bestM, tested] = runFastFullODEnum3L(fastNet, demand, baseH, lines3, baselineTimes, params)
% Exact discrete enumeration over 0.5-min grid on FULL OD (2 paths, 3 feedback iters)
cands = cell(3, 1);
for i = 1:3
    hi = baseH(lines3(i));
    vals = params.minSafeHeadway:params.headwayStep:hi;
    if abs(vals(end) - hi) > 1e-9, vals = [vals, hi]; end %#ok<AGROW>
    cands{i} = vals;
end
bestH = baseH(:);
bestObj = inf;
bestM = [];
tested = 0;
fBase = 60 ./ baseH(:);
for h1 = cands{1}
    for h2 = cands{2}
        for h3 = cands{3}
            hw = baseH(:);
            hw(lines3(1)) = h1;
            hw(lines3(2)) = h2;
            hw(lines3(3)) = h3;
            extra = sum(max(0, 60 ./ hw - fBase));
            if extra > params.maxExtraTripsPerHour + 1e-9
                continue;
            end
            tested = tested + 1;
            [a, ~] = assignPassengersFast(fastNet, demand, hw, baselineTimes, params);
            m = simulateQueues(fastNet, a, hw, baseH, baselineTimes, params);
            if m.objective < bestObj
                bestObj = m.objective;
                bestH = hw;
                bestM = m;
            end
        end
    end
end
end
