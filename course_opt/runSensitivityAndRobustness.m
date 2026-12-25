%% Multi-Parameter Sensitivity & Monte Carlo Robustness Suite (Full 84-OD)
% Runs:
%   EXP 6: Multi-parameter sensitivity on full 84-OD BiLevel-Opt 8L
%          (a) Dispatch cost weight eta
%          (b) Minimum safe headway h_min
%          (c) Logit route-choice sensitivity theta
%   EXP 7: Monte Carlo demand-uncertainty robustness test (N = 30 samples)
%          comparing Fault Base, Discrete Enum 3L, Single-Level Dual 8L,
%          BiLevel-Opt 3L, and BiLevel-Opt 18L under joint global + OD shocks.
%   Also exports exact Single-Level Dual 8L metrics (lineLoads, headways,
%   topTransfers) for the publication-grade Shanghai Metro map figure.

clear; clc;
thisDir = fileparts(mfilename('fullpath'));
repoDir = fileparts(thisDir);
addpath(repoDir);
addpath(thisDir);
rng(20260610);

outDir = fullfile(repoDir, 'output', 'course_opt');
load(fullfile(outDir, 'course_opt_results.mat'), 'suite', 'params');

%% 0. Rebuild Identical Network, Disruption & Full 84-OD Demand
net = buildShanghaiNetwork();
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

[~, baselineTimes] = assignPassengers(normalNet, demand, baseHeadways, [], params);
lineNetFast = prepareFastNet(lineNet);
[fastAssignBefore, ~] = assignPassengersFast(lineNetFast, demand, baseHeadways, baselineTimes, params);

lines3  = [2, 8, 10];
lines8  = [1, 2, 4, 8, 9, 10, 12, 14];

% Recover exact Single-Level Dual 8L solution (Stage 1 fixed-flow dual on fault base)
prob8Base = buildConvexSubproblem(lineNet, fastAssignBefore, baseHeadways, baselineTimes, lines8, params, 0.05);
dual8Base = solveLagrangianDualKKT(prob8Base, 'newton');
dualTrap8H = baseHeadways;
dualTrap8H(lines8) = dual8Base.hStar;
[dualTrapAssign, ~] = assignPassengersFast(lineNetFast, demand, dualTrap8H, baselineTimes, params);
dualTrapMetrics = simulateQueues(lineNetFast, dualTrapAssign, dualTrap8H, baseHeadways, baselineTimes, params);
fprintf('[DualTrap8L] obj=%.1f, avgLoss=%.3f, trEx=%.1f, L9_h=%.2f, L2_h=%.2f\n', ...
    dualTrapMetrics.objective, dualTrapMetrics.systemAverageLoss, dualTrapMetrics.transferExcess, ...
    dualTrap8H(9), dualTrap8H(2));

% Extract key plans from saved suite
origEnum3H = suite.exp3_mainline.origEnum3L.bestHeadways(:);
course3H   = suite.exp3_mainline.course3L.bestHeadways(:);
course8H   = suite.exp3_mainline.course8L.bestHeadways(:);
course18H  = suite.exp3_mainline.course18L.bestHeadways(:);

%% ==================== EXP 6: Multi-Parameter Sensitivity (Full 84-OD) ====================
fprintf('\n--- EXP 6: Multi-Parameter Sensitivity Analysis (eta, h_min, theta) ---\n');
fastOpts3 = struct('stage1Iters', 2, 'stage2Iters', 3, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 3);
fastOpts8 = struct('stage1Iters', 2, 'stage2Iters', 3, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 8);

% 6A. Dispatch cost weight eta
etaList = [20, 50, 100, 250, 500, 750]';
nEta = numel(etaList);
etaObj = zeros(nEta,1); etaLoss = zeros(nEta,1); etaTrEx = zeros(nEta,1);
etaExtra = zeros(nEta,1); etaLam = zeros(nEta,1);
etaH2 = zeros(nEta,1); etaH10 = zeros(nEta,1); etaH14 = zeros(nEta,1);

for i = 1:nEta
    p = params;
    p.eta = etaList(i);
    pr = buildConvexSubproblem(lineNet, fastAssignBefore, baseHeadways, baselineTimes, lines8, p, 0.05);
    dr = solveLagrangianDualKKT(pr, 'newton');
    etaLam(i) = dr.lamStar;

    r3 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines3, p, fastOpts3);
    o8 = fastOpts8; o8.warmStartHeadways = r3.bestHeadways;
    r8 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines8, p, o8);

    etaObj(i)   = r8.metrics.objective;
    etaLoss(i)  = r8.metrics.systemAverageLoss;
    etaTrEx(i)  = r8.metrics.transferExcess;
    etaExtra(i) = r8.metrics.totalExtraTrips;
    etaH2(i)    = r8.bestHeadways(2);
    etaH10(i)   = r8.bestHeadways(10);
    etaH14(i)   = r8.bestHeadways(14);
    fprintf('  [eta=%3d] obj=%.1f, avgLoss=%.3f, trEx=%.1f, extra=%.2f, lam*=%.1f, h=(L2:%.2f, L10:%.2f, L14:%.2f)\n', ...
        etaList(i), etaObj(i), etaLoss(i), etaTrEx(i), etaExtra(i), etaLam(i), etaH2(i), etaH10(i), etaH14(i));
end
tEta = table(etaList, etaObj, etaLoss, etaTrEx, etaExtra, etaLam, etaH2, etaH10, etaH14, ...
    'VariableNames', {'Eta','Objective','AvgLoss','TransferExcess','ExtraTrips','ShadowPrice','H2','H10','H14'});
writetable(tEta, fullfile(outDir, 'exp6_sensitivity_eta.csv'));

% 6B. Minimum safe headway h_min
hminList = [1.5, 1.8, 2.0, 2.2, 2.5]';
nHmin = numel(hminList);
hObj = zeros(nHmin,1); hLoss = zeros(nHmin,1); hTrEx = zeros(nHmin,1);
hExtra = zeros(nHmin,1); hH2 = zeros(nHmin,1); hH10 = zeros(nHmin,1); hH14 = zeros(nHmin,1);
hEnumObj = zeros(nHmin,1);

for i = 1:nHmin
    p = params;
    p.minSafeHeadway = hminList(i);
    r3 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines3, p, fastOpts3);
    o8 = fastOpts8; o8.warmStartHeadways = r3.bestHeadways;
    r8 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baselineTimes, lines8, p, o8);

    % Discrete baseline under same h_min
    [eh3, ~] = optimizeHeadways(lineNet, demand, baseHeadways, net.lineNames(lines3), baselineTimes, p);
    [ea3, ~] = assignPassengersFast(lineNetFast, demand, eh3, baselineTimes, p);
    em3 = simulateQueues(lineNetFast, ea3, eh3, baseHeadways, baselineTimes, p);

    hObj(i)     = r8.metrics.objective;
    hLoss(i)    = r8.metrics.systemAverageLoss;
    hTrEx(i)    = r8.metrics.transferExcess;
    hExtra(i)   = r8.metrics.totalExtraTrips;
    hH2(i)      = r8.bestHeadways(2);
    hH10(i)     = r8.bestHeadways(10);
    hH14(i)     = r8.bestHeadways(14);
    hEnumObj(i) = em3.objective;
    fprintf('  [hmin=%.1f] BiLevel8L=%.1f (Enum3L=%.1f), avgLoss=%.3f, trEx=%.1f, extra=%.2f, h=(L2:%.2f, L10:%.2f, L14:%.2f)\n', ...
        hminList(i), hObj(i), hEnumObj(i), hLoss(i), hTrEx(i), hExtra(i), hH2(i), hH10(i), hH14(i));
end
tHmin = table(hminList, hObj, hEnumObj, hLoss, hTrEx, hExtra, hH2, hH10, hH14, ...
    'VariableNames', {'Hmin','Objective8L','ObjectiveEnum3L','AvgLoss','TransferExcess','ExtraTrips','H2','H10','H14'});
writetable(tHmin, fullfile(outDir, 'exp6_sensitivity_hmin.csv'));

% 6C. Logit sensitivity theta (use mainline stage2Iters=6 + warm-start continuation)
thetaList = [0.10, 0.16, 0.22, 0.30, 0.40]';
nTh = numel(thetaList);
thBaseObj = zeros(nTh,1); thEnumObj = zeros(nTh,1); thOptObj = zeros(nTh,1);
thBaseTrEx = zeros(nTh,1); thOptTrEx = zeros(nTh,1);
thH2 = zeros(nTh,1); thH10 = zeros(nTh,1); thH14 = zeros(nTh,1);
thOpts3 = struct('stage1Iters', 3, 'stage2Iters', 6, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 3);
thOpts8 = struct('stage1Iters', 3, 'stage2Iters', 6, 'fdStepCoarse', 1.4, 'fdStepFine', 0.35, 'activeSubDim', 8);

for i = 1:nTh
    p = params;
    p.logitTheta = thetaList(i);
    [~, baseT_th] = assignPassengersFast(prepareFastNet(normalNet), demand, baseHeadways, [], p);
    [ab_th, ~] = assignPassengersFast(lineNetFast, demand, baseHeadways, baseT_th, p);
    mb_th = simulateQueues(lineNetFast, ab_th, baseHeadways, baseHeadways, baseT_th, p);

    [eh3, ~] = optimizeHeadways(lineNet, demand, baseHeadways, net.lineNames(lines3), baseT_th, p);
    [ea3, ~] = assignPassengersFast(lineNetFast, demand, eh3, baseT_th, p);
    em3 = simulateQueues(lineNetFast, ea3, eh3, baseHeadways, baseT_th, p);

    r3 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baseT_th, lines3, p, thOpts3);
    o8 = thOpts8;
    % Hierarchical warm start from best lower-dim / nominal corridor solution
    if r3.metrics.objective <= em3.objective
        o8.warmStartHeadways = r3.bestHeadways;
    else
        o8.warmStartHeadways = course8H;
    end
    r8 = optimizeBiLevelCourse(lineNetFast, demand, baseHeadways, baseT_th, lines8, p, o8);

    thBaseObj(i)  = mb_th.objective;
    thEnumObj(i)  = em3.objective;
    thOptObj(i)   = r8.metrics.objective;
    thBaseTrEx(i) = mb_th.transferExcess;
    thOptTrEx(i)  = r8.metrics.transferExcess;
    thH2(i)       = r8.bestHeadways(2);
    thH10(i)      = r8.bestHeadways(10);
    thH14(i)      = r8.bestHeadways(14);
    fprintf('  [theta=%.2f] Base=%.1f, Enum3L=%.1f, BiLevel8L=%.1f, trEx=(%.1f->%.1f), h14=%.2f\n', ...
        thetaList(i), thBaseObj(i), thEnumObj(i), thOptObj(i), thBaseTrEx(i), thOptTrEx(i), thH14(i));
end
tTheta = table(thetaList, thBaseObj, thEnumObj, thOptObj, thBaseTrEx, thOptTrEx, thH2, thH10, thH14, ...
    'VariableNames', {'Theta','BaseObj','Enum3LObj','BiLevel8LObj','BaseTrEx','OptTrEx','H2','H10','H14'});
writetable(tTheta, fullfile(outDir, 'exp6_sensitivity_theta.csv'));

%% ==================== EXP 7: Monte Carlo Demand-Uncertainty Robustness (N = 30) ====================
fprintf('\n--- EXP 7: Monte Carlo Demand Robustness Test (N=30, global [-8%%,+12%%] + OD [-15%%,+15%%]) ---\n');
rng(20261225);
nMC = 30;
planNames = {'FaultBase', 'DualTrap8L', 'Enum3L', 'BiLevel3L', 'BiLevel18L'};
planHeadways = {baseHeadways, dualTrap8H, origEnum3H, course3H, course18H};
nPlans = numel(planNames);

mcObj  = zeros(nMC, nPlans);
mcLoss = zeros(nMC, nPlans);
mcTrEx = zeros(nMC, nPlans);
mcLineEx = zeros(nMC, nPlans);
mcTotalPax = zeros(nMC, 1);

for s = 1:nMC
    globalShock = -0.08 + 0.20 * rand();                     % U[-8%, +12%]
    odNoise     = -0.15 + 0.30 * rand(height(demand), 1);    % U[-15%, +15%]
    dSample = demand;
    dSample.volume = max(20, round(demand.volume .* (1 + globalShock) .* (1 + odNoise)));
    mcTotalPax(s) = sum(dSample.volume);

    for pIdx = 1:nPlans
        hw = planHeadways{pIdx};
        [aS, ~] = assignPassengersFast(lineNetFast, dSample, hw, baselineTimes, params);
        mS = simulateQueues(lineNetFast, aS, hw, baseHeadways, baselineTimes, params);
        mcObj(s, pIdx)    = mS.objective;
        mcLoss(s, pIdx)   = mS.systemAverageLoss;
        mcTrEx(s, pIdx)   = mS.transferExcess;
        mcLineEx(s, pIdx) = mS.lineExcess;
    end
end

% Export sample-level table
tMCSamples = table((1:nMC)', mcTotalPax, ...
    mcObj(:,1), mcObj(:,2), mcObj(:,3), mcObj(:,4), mcObj(:,5), ...
    mcTrEx(:,1), mcTrEx(:,2), mcTrEx(:,3), mcTrEx(:,4), mcTrEx(:,5), ...
    mcLoss(:,1), mcLoss(:,2), mcLoss(:,3), mcLoss(:,4), mcLoss(:,5), ...
    'VariableNames', {'Sample','TotalPax', ...
    'Obj_FaultBase','Obj_DualTrap8L','Obj_Enum3L','Obj_BiLevel3L','Obj_BiLevel18L', ...
    'TrEx_FaultBase','TrEx_DualTrap8L','TrEx_Enum3L','TrEx_BiLevel3L','TrEx_BiLevel18L', ...
    'Loss_FaultBase','Loss_DualTrap8L','Loss_Enum3L','Loss_BiLevel3L','Loss_BiLevel18L'});
writetable(tMCSamples, fullfile(outDir, 'exp7_mc_robustness_samples.csv'));

% Compute summary statistics (Mean, Std, CVaR90 = mean of top 10% worst, Max, WinRate vs Enum3L)
meanObj = mean(mcObj, 1)';
stdObj  = std(mcObj, 0, 1)';
cvar90Obj = zeros(nPlans, 1);
maxObj  = max(mcObj, [], 1)';
meanTrEx = mean(mcTrEx, 1)';
cvar90TrEx = zeros(nPlans, 1);
meanLoss = mean(mcLoss, 1)';
winVsEnum = zeros(nPlans, 1);

kTop = max(1, ceil(0.10 * nMC)); % top 3 worst out of 30
for pIdx = 1:nPlans
    so = sort(mcObj(:, pIdx), 'descend');
    cvar90Obj(pIdx) = mean(so(1:kTop));
    st = sort(mcTrEx(:, pIdx), 'descend');
    cvar90TrEx(pIdx) = mean(st(1:kTop));
    winVsEnum(pIdx) = 100 * mean(mcObj(:, pIdx) < mcObj(:, 3));
end

tMCSummary = table(planNames', meanObj, stdObj, cvar90Obj, maxObj, meanLoss, meanTrEx, cvar90TrEx, winVsEnum, ...
    'VariableNames', {'Method','MeanObj','StdObj','CVaR90Obj','MaxObj','MeanAvgLoss','MeanTrEx','CVaR90TrEx','WinRateVsEnumPct'});
disp(tMCSummary);
writetable(tMCSummary, fullfile(outDir, 'exp7_mc_robustness_summary.csv'));

%% Export DualTrap8L detailed JSON for Shanghai Metro Map plotting
dualTrapExport = struct();
dualTrapExport.objective = dualTrapMetrics.objective;
dualTrapExport.systemAvgLoss = dualTrapMetrics.systemAverageLoss;
dualTrapExport.transferExcess = dualTrapMetrics.transferExcess;
dualTrapExport.lineExcess = dualTrapMetrics.lineExcess;
dualTrapExport.totalExtraTrips = dualTrapMetrics.totalExtraTrips;
dualTrapExport.headways = dualTrap8H(:)';
dualTrapExport.extraTripsByLine = max(0, 60 ./ dualTrap8H(:)' - 60 ./ baseHeadways(:)');
dualTrapExport.lineLoads = dualTrapMetrics.lineLoads(:)';

% Extract top transfers by name (decode station names cleanly)
stLoads = dualTrapMetrics.transferLoads;
stNames = dualTrapMetrics.transferStationNames;
stEx    = dualTrapMetrics.transferExcessByStation;
[~, sOrd] = sort(stLoads, 'descend');
topN = min(12, numel(sOrd));
topTr = cell(topN, 1);
for i = 1:topN
    idxS = sOrd(i);
    topTr{i} = struct('name', stNames{idxS}, 'load', stLoads(idxS), 'excess', stEx(idxS));
end
dualTrapExport.topTransfers = topTr;

fid = fopen(fullfile(outDir, 'dual_trap8_metrics.json'), 'w', 'n', 'UTF-8');
fwrite(fid, jsonencode(dualTrapExport), 'char');
fclose(fid);

save(fullfile(outDir, 'sensitivity_robustness_results.mat'), 'tEta', 'tHmin', 'tTheta', 'tMCSamples', 'tMCSummary', 'dualTrapExport');
fprintf('\nEXP 6 & EXP 7 ALL DONE!\n');
