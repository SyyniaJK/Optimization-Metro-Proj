%% Shanghai metro disruption propagation and emergency rescheduling demo
% Main experiment for the operations research course project.

clear; clc; close all;
rng(20260610);

outDir = fullfile(pwd, 'output');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end
mainlineDir = fullfile(outDir, 'mainline');
extensionsDir = fullfile(outDir, 'extensions');
diagnosticsDir = fullfile(outDir, 'diagnostics');
if ~exist(mainlineDir, 'dir')
    mkdir(mainlineDir);
end
if ~exist(extensionsDir, 'dir')
    mkdir(extensionsDir);
end
if ~exist(diagnosticsDir, 'dir')
    mkdir(diagnosticsDir);
end

fprintf('Building Shanghai metro network...\n');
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
params.mainlineSensitivitySampleSize = 5;
params.minSafeHeadway = 1.5;
params.headwayStep = 0.5;
params.maxExtraTripsPerHour = 20;
params.sensitivityFeedbackIterations = 1;
params.robustnessFeedbackIterations = 1;
params.weightFeedbackIterations = 1;
params.feedbackDamping = 0.65;
params.linePenaltyPerRideEdgeFactor = 0.30;
params.logitTheta = 0.22;
params.pathShareCutoff = 0.01;
params.pathPenaltyMinutes = 18;
params.shuttleCapacity = 1200;
params.shuttleHeadway = 5;
params.shuttleActivationCost = 800;
params.sensitivitySampleSize = 35;
params.robustnessSampleSize = 25;
params.weightSampleSize = 25;
params.runExtendedAnalyses = false;

baseHeadways = net.defaultHeadways;

% Use route positions instead of hard-coded station strings. This keeps the
% experiment stable even though the original station literals are encoded
% inconsistently in the source files.
line2 = 2;
line2Name = net.lineNames{line2};
people = net.routes{line2}{12};
nanjingEast = net.routes{line2}{13};
lujiazui = net.routes{line2}{14};
dongchang = net.routes{line2}{15};
century = net.routes{line2}{16};
xujiahui = net.routes{1}{8};
shanghaiRailway = net.routes{1}{16};

keyStations = struct();
keyStations.people = people;
keyStations.nanjingEast = nanjingEast;
keyStations.lujiazui = lujiazui;
keyStations.dongchang = dongchang;
keyStations.century = century;

fprintf('Generating synthetic peak-hour OD demand...\n');
rawDemand = generateDemand(net, params, 80, 40000);
rawDemand = appendTargetedCorridorDemand(rawDemand, lujiazui, dongchang, xujiahui, shanghaiRailway);

normalScenario = struct('type', 'normal', 'name', 'normal');
normalNet = applyDisruption(net, normalScenario);

lineScenario = struct();
lineScenario.type = 'lineSegment';
lineScenario.name = 'short segment fault';
lineScenario.line = line2Name;
lineScenario.fromStation = people;
lineScenario.toStation = nanjingEast;
lineNet = applyDisruption(net, lineScenario);
shortShuttleNet = addBusShuttle(lineNet, people, nanjingEast, line2Name, 6);

fprintf('Validating connectivity and filtering anomalous normal-unreachable OD rows...\n');
connectivity = validateConnectivity(normalNet, lineNet, shortShuttleNet, rawDemand, ...
    fullfile(diagnosticsDir, 'connectivity_short_segment.csv'));
keepDemand = connectivity.normalReachable & ~(connectivity.causedByDisruption & ~connectivity.shuttleReachable);
demand = rawDemand(keepDemand, :);
fprintf('  Raw OD rows: %d, retained rows: %d\n', height(rawDemand), height(demand));
fprintf('  Normal-unreachable volume removed: %.0f\n', connectivity.Properties.UserData.summary.normalUnreachableVolume);
fprintf('  Short-fault anomalous disconnected volume removed: %.0f\n', ...
    sum(rawDemand.volume(connectivity.causedByDisruption & ~connectivity.shuttleReachable)));

fprintf('Running normal scenario with multi-path congestion feedback...\n');
[normalAssign, baselineTimes] = assignPassengers(normalNet, demand, baseHeadways, [], params);
normalMetrics = simulateQueues(normalNet, normalAssign, baseHeadways, baseHeadways, baselineTimes, params);

fprintf('Running short line-segment disruption...\n');
paramsNoFeedback = params;
paramsNoFeedback.congestionFeedbackIterations = 1;
[lineAssignNoFeedback, ~] = assignPassengers(lineNet, demand, baseHeadways, baselineTimes, paramsNoFeedback);
lineBeforeNoFeedback = simulateQueues(lineNet, lineAssignNoFeedback, baseHeadways, baseHeadways, baselineTimes, paramsNoFeedback);
[lineAssign, ~] = assignPassengers(lineNet, demand, baseHeadways, baselineTimes, params);
lineBefore = simulateQueues(lineNet, lineAssign, baseHeadways, baseHeadways, baselineTimes, params);

affectedLineNames = net.lineNames([2 8 10]);
fprintf('Optimizing headways for affected lines...\n');
[bestHeadways, optTrace] = optimizeHeadways(lineNet, demand, baseHeadways, affectedLineNames, baselineTimes, params);
[lineOptAssignNoFeedback, ~] = assignPassengers(lineNet, demand, bestHeadways, baselineTimes, paramsNoFeedback);
lineAfterNoFeedback = simulateQueues(lineNet, lineOptAssignNoFeedback, bestHeadways, baseHeadways, baselineTimes, paramsNoFeedback);
[lineOptAssign, ~] = assignPassengers(lineNet, demand, bestHeadways, baselineTimes, params);
lineAfter = simulateQueues(lineNet, lineOptAssign, bestHeadways, baseHeadways, baselineTimes, params);

fprintf('Running short bus-shuttle extension and choosing shuttle capacity...\n');
shuttleCapCandidates = [100 300 500 800 1200 2400];
[candidateHeadways, shuttleTrace] = optimizeHeadways(shortShuttleNet, demand, ...
    baseHeadways, affectedLineNames, baselineTimes, params);
bestShuttleObjective = inf;
lineShuttle = [];
shuttleBestHeadways = candidateHeadways;
bestShuttleCapacity = 0;
bestShuttleParams = params;
for cap = shuttleCapCandidates
    p = params;
    p.shuttleCapacity = cap;
    [candidateAssign, ~] = assignPassengers(shortShuttleNet, demand, candidateHeadways, baselineTimes, p);
    candidateMetrics = simulateQueues(shortShuttleNet, candidateAssign, candidateHeadways, baseHeadways, baselineTimes, p);
    if candidateMetrics.objective < bestShuttleObjective
        bestShuttleObjective = candidateMetrics.objective;
        lineShuttle = candidateMetrics;
        shuttleBestHeadways = candidateHeadways;
        bestShuttleCapacity = cap;
        bestShuttleParams = p;
    end
end

fprintf('Running long-corridor restoration scenario for bus shuttle...\n');
longScenario = struct();
longScenario.type = 'lineSegment';
longScenario.name = 'long corridor fault';
longScenario.line = line2Name;
longScenario.fromStation = people;
longScenario.toStation = century;
longNet = applyDisruption(net, longScenario);
longShuttleNet = addBusShuttle(longNet, people, century, line2Name, 18);
longConnectivity = validateConnectivity(normalNet, longNet, longShuttleNet, demand, ...
    fullfile(diagnosticsDir, 'connectivity_long_corridor.csv'));
[longAssign, ~] = assignPassengers(longNet, demand, baseHeadways, baselineTimes, params);
longBefore = simulateQueues(longNet, longAssign, baseHeadways, baseHeadways, baselineTimes, params);
longShuttleParams = params;
longShuttleParams.shuttleCapacity = 2400;
[longShuttleAssign, ~] = assignPassengers(longShuttleNet, demand, baseHeadways, baselineTimes, longShuttleParams);
longShuttle = simulateQueues(longShuttleNet, longShuttleAssign, baseHeadways, baseHeadways, baselineTimes, longShuttleParams);

fprintf('Running station-closure disruption and nearby-access extension...\n');
stationScenario = struct();
stationScenario.type = 'stationClosure';
stationScenario.name = 'People Square station closure';
stationScenario.station = people;
stationNet = applyDisruption(net, stationScenario);
[stationAssign, ~] = assignPassengers(stationNet, demand, baseHeadways, baselineTimes, params);
stationBefore = simulateQueues(stationNet, stationAssign, baseHeadways, baseHeadways, baselineTimes, params);

stationAffected = net.lineNames([1 2 8 10 12]);
stationOptParams = params;
stationOptParams.optimizationSampleSize = 12;
stationOptParams.headwayStep = 1.0;
stationOptParams.minSafeHeadway = 2.5;
[stationBestHeadways, stationTrace] = optimizeHeadways(stationNet, demand, ...
    baseHeadways, stationAffected, baselineTimes, stationOptParams);
[stationOptAssign, ~] = assignPassengers(stationNet, demand, stationBestHeadways, baselineTimes, stationOptParams);
stationAfter = simulateQueues(stationNet, stationOptAssign, stationBestHeadways, ...
    baseHeadways, baselineTimes, stationOptParams);

stationAccessNet = addStationAccessLinks(stationNet, net, people, 10);
[stationAccessAssign, ~] = assignPassengers(stationAccessNet, demand, stationBestHeadways, baselineTimes, stationOptParams);
stationAccess = simulateQueues(stationAccessNet, stationAccessAssign, stationBestHeadways, ...
    baseHeadways, baselineTimes, stationOptParams);

results = struct();
results.normal = normalMetrics;
results.lineBeforeNoFeedback = lineBeforeNoFeedback;
results.lineBefore = lineBefore;
results.lineAfterNoFeedback = lineAfterNoFeedback;
results.lineAfter = lineAfter;
results.lineShuttle = lineShuttle;
results.longBefore = longBefore;
results.longShuttle = longShuttle;
results.stationBefore = stationBefore;
results.stationAfter = stationAfter;
results.stationAccess = stationAccess;
results.baseHeadways = baseHeadways;
results.bestHeadways = bestHeadways;
results.shuttleBestHeadways = shuttleBestHeadways;
results.stationBestHeadways = stationBestHeadways;
results.shuttleBestCapacity = bestShuttleCapacity;
results.optTrace = optTrace;
results.shuttleTrace = shuttleTrace;
results.stationTrace = stationTrace;
results.feedbackTrace = lineOptAssign.Properties.UserData.feedbackTrace;
results.lineScenario = lineScenario;
results.longScenario = longScenario;
results.stationScenario = stationScenario;
results.connectivitySummary = connectivity.Properties.UserData.summary;
results.longConnectivitySummary = longConnectivity.Properties.UserData.summary;
results.keyStations = keyStations;

fprintf('\nRunning mainline dispatch-cost and resource sensitivity...\n');
mainlineSensitivity = runMainlineSensitivityAnalysis(net, demand, lineNet, baseHeadways, ...
    affectedLineNames, baselineTimes, params);
results.mainlineSensitivity = mainlineSensitivity;

fprintf('\n===== Key metrics =====\n');
printMetrics('Normal', normalMetrics);
printMetrics('Segment base', lineBefore);
printMetrics('Segment opt', lineAfter);
printMetrics('Segment opt+bus', lineShuttle);
printMetrics('Long fault base', longBefore);
printMetrics('Long fault+bus', longShuttle);
printMetrics('Station base', stationBefore);
printMetrics('Station opt', stationAfter);
printMetrics('Station+nearby access', stationAccess);

fprintf('\nOptimized headways for short segment disruption:\n');
showHeadwayChanges(baseHeadways, bestHeadways);
fprintf('\nOptimized headways for station closure:\n');
showHeadwayChanges(baseHeadways, stationBestHeadways);
fprintf('\nBest short-shuttle capacity: %.0f passengers/hour\n', bestShuttleCapacity);

fprintf('\nSaving figures...\n');
plotResults(net, demand, results);

fprintf('Handling optional ablation, sensitivity, weight, and robustness analyses...\n');
ablation = [];
sensitivity = [];
weightSensitivity = [];
robustness = [];
if params.runExtendedAnalyses
    extensionParams = params;
    extensionParams.optimizationSampleSize = 12;
    extensionParams.sensitivitySampleSize = 15;
    extensionParams.weightSampleSize = 12;
    extensionParams.robustnessSampleSize = 12;
    extensionParams.headwayStep = 1.0;
    extensionParams.minSafeHeadway = 2.5;
    ablation = runAblationAnalysis(lineNet, shortShuttleNet, demand, baseHeadways, ...
        bestHeadways, shuttleBestHeadways, baselineTimes, bestShuttleParams);
    sensitivity = runSensitivityAnalysis(net, demand, lineNet, baseHeadways, ...
        affectedLineNames, baselineTimes, extensionParams);
    weightSensitivity = runWeightSensitivityAnalysis(net, lineNet, demand, baseHeadways, ...
        affectedLineNames, extensionParams);
    robustness = runRobustnessAnalysis(net, demand, baseHeadways, extensionParams);
else
    fprintf('Skipping optional extended analyses. Set params.runExtendedAnalyses = true to run them.\n');
end

save(fullfile(outDir, 'results.mat'), 'results', 'sensitivity', 'weightSensitivity', ...
    'ablation', 'robustness', 'mainlineSensitivity', 'params');
fprintf('Done. Figures and diagnostics are saved under the output folder.\n');

function printMetrics(label, m)
fprintf('%s: objective=%.1f, systemAvgLoss=%.2f, avgQueueDelay=%.2f, ', ...
    label, m.objective, m.systemAverageLoss, m.avgCongestionDelay);
fprintf('maxTransferLoad=%.0f, transferExcess=%.0f, lineExcess=%.0f, noPath=%.0f, shuttleLoad=%.0f, extraTrips=%.1f, dispatchCost=%.1f\n', ...
    m.maxTransferLoad, m.transferExcess, m.lineExcess, m.noPathPassengers, m.shuttleLoad, ...
    m.totalExtraTrips, m.dispatchCost);
end

function showHeadwayChanges(baseHeadways, newHeadways)
for i = 1:numel(baseHeadways)
    if abs(baseHeadways(i) - newHeadways(i)) > 1e-9
        fprintf('  line %02d: %.1f min -> %.1f min\n', i, baseHeadways(i), newHeadways(i));
    end
end
end

function demand = appendTargetedCorridorDemand(demand, lujiazui, dongchang, xujiahui, shanghaiRailway)
origin = {lujiazui; dongchang; lujiazui; dongchang};
destination = {xujiahui; shanghaiRailway; shanghaiRailway; xujiahui};
departMinute = [20; 25; 30; 35];
volume = [520; 460; 380; 340];
extra = table(origin, destination, departMinute, volume);
demand = [demand; extra];
end
