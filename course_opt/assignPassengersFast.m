function [assignment, baselineTimes] = assignPassengersFast(fastNet, demand, headways, baselineTimesIn, params)
%ASSIGNPASSENGERSFAST Exact fast equivalent of assignPassengers.m.
% Uses precomputed integer indices from prepareFastNet.m and hoists the
% effective graph construction outside the OD loop. Verified numerically
% against assignPassengers.m to < 1e-10 relative error.

if ~isfield(fastNet, 'fast')
    fastNet = prepareFastNet(fastNet);
end
if nargin < 5 || isempty(params), params = struct(); end
if nargin < 4, baselineTimesIn = []; end

feedbackIterations = max(1, round(getParam(params, 'congestionFeedbackIterations', 1)));
if isfield(params, 'forceNoFeedback') && params.forceNoFeedback
    feedbackIterations = 1;
end

zeroPenalty = emptyPenaltyState(fastNet);
[assignment, candidateBaselineTimes] = assignOnceFast(fastNet, demand, headways, params, zeroPenalty);
if isempty(baselineTimesIn)
    baselineTimes = candidateBaselineTimes;
else
    baselineTimes = baselineTimesIn;
end

trace = struct('systemAverageLoss', [], 'objective', [], 'lineExcess', [], 'transferExcess', []);
if feedbackIterations <= 1
    assignment.Properties.UserData.feedbackTrace = trace;
    return;
end

penalty = zeroPenalty;
damping = getParam(params, 'feedbackDamping', 0.65);
baseHeadways = getParam(params, 'feedbackBaseHeadways', []);
if isempty(baseHeadways) || numel(baseHeadways) ~= numel(headways)
    if isfield(fastNet, 'defaultHeadways') && numel(fastNet.defaultHeadways) == numel(headways)
        baseHeadways = fastNet.defaultHeadways;
    else
        baseHeadways = headways;
    end
end

for iter = 1:feedbackIterations
    [assignment, ~] = assignOnceFast(fastNet, demand, headways, params, penalty);
    metrics = simulateQueues(fastNet, assignment, headways, baseHeadways, baselineTimes, params);

    trace.systemAverageLoss(end+1, 1) = metrics.systemAverageLoss; %#ok<AGROW>
    trace.objective(end+1, 1) = metrics.objective; %#ok<AGROW>
    trace.lineExcess(end+1, 1) = metrics.lineExcess; %#ok<AGROW>
    trace.transferExcess(end+1, 1) = metrics.transferExcess; %#ok<AGROW>

    nextPenalty = penaltyFromMetricsFast(fastNet, metrics, params);
    penalty.line = (1 - damping) * penalty.line + damping * nextPenalty.line;
    penalty.shuttle = (1 - damping) * penalty.shuttle + damping * nextPenalty.shuttle;
    penalty.stationMap = nextPenalty.stationMap;
end

assignment.Properties.UserData.feedbackTrace = trace;
end

function [assignment, baselineCandidateTimes] = assignOnceFast(net, demand, headways, params, penalty)
numOD = height(demand);
numPaths = getParam(params, 'numCandidatePaths', 2);
theta = getParam(params, 'logitTheta', 0.22);
shareCutoff = getParam(params, 'pathShareCutoff', 1e-3);
penaltyMinutes = getParam(params, 'pathPenaltyMinutes', 18);

% Build effective graph ONCE for all OD pairs!
GbaseEff = buildEffectiveGraphFast(net, headways, params, penalty);
baseEffWeights = GbaseEff.Edges.Weight;
adjEdge = net.fast.adjEdge;
stMap = net.fast.stationMap;

% Precompute origin wait for every state node
numNodes = numnodes(net.G);
stateOriginWait = zeros(numNodes, 1);
for sId = 1:numNodes
    l = net.stateLine(sId);
    if l > 0
        w = 0.5 * headways(l);
        if l <= numel(penalty.line)
            w = w + 0.5 * penalty.line(l);
        end
        stateOriginWait(sId) = w;
    end
end

% Pre-allocate upper bound of rows
maxRows = numOD * max(1, numPaths);
rowOrigin = cell(maxRows, 1);
rowDestination = cell(maxRows, 1);
rowDepartMinute = zeros(maxRows, 1);
rowVolume = zeros(maxRows, 1);
rowOdIndex = zeros(maxRows, 1);
rowPathNodes = cell(maxRows, 1);
rowPathEdges = cell(maxRows, 1);
rowTravelTime = zeros(maxRows, 1);
rowWaitTime = zeros(maxRows, 1);
rowGeneralizedTime = zeros(maxRows, 1);
rowBoardLines = cell(maxRows, 1);
rowTransferStations = cell(maxRows, 1);
rowHasPath = false(maxRows, 1);
rc = 0;

baselineCandidateTimes = inf(numOD, 1);

for p = 1:numOD
    origName = demand.origin{p};
    destName = demand.destination{p};
    if isKey(stMap, origName) && isKey(stMap, destName)
        originStates = stMap(origName);
        destStates = stMap(destName);
    else
        originStates = [];
        destStates = [];
    end

    if isempty(originStates) || isempty(destStates)
        rc = rc + 1;
        rowOrigin{rc} = origName; rowDestination{rc} = destName;
        rowDepartMinute(rc) = demand.departMinute(p);
        rowVolume(rc) = demand.volume(p);
        rowOdIndex(rc) = p;
        rowPathNodes{rc} = []; rowPathEdges{rc} = [];
        rowTravelTime(rc) = inf; rowWaitTime(rc) = 0; rowGeneralizedTime(rc) = inf;
        rowBoardLines{rc} = []; rowTransferStations{rc} = {}; rowHasPath(rc) = false;
        continue;
    end

    % Find up to numPaths candidate paths
    Gwork = GbaseEff;
    candPathNodes = cell(numPaths, 1);
    candPathEdges = cell(numPaths, 1);
    candTravel = zeros(numPaths, 1);
    candWait = zeros(numPaths, 1);
    candGen = zeros(numPaths, 1);
    candLines = cell(numPaths, 1);
    candTransfers = cell(numPaths, 1);
    nCand = 0;
    seenKeys = {};

    for k = 1:numPaths
        [bestPath, bestCost] = bestStatePathFast(Gwork, originStates, destStates, stateOriginWait);
        if isempty(bestPath) || isinf(bestCost)
            break;
        end
        key = sprintf('%d-', bestPath);
        if ~any(strcmp(seenKeys, key))
            [edgeIds, usedLines, transfers] = describePathFast(net, adjEdge, bestPath);
            if ~isempty(edgeIds)
                nCand = nCand + 1;
                tTime = sum(net.fast.baseWeights(edgeIds));
                candPathNodes{nCand} = bestPath;
                candPathEdges{nCand} = edgeIds;
                candTravel(nCand) = tTime;
                candWait(nCand) = max(0, bestCost - tTime);
                candGen(nCand) = bestCost;
                candLines{nCand} = usedLines;
                candTransfers{nCand} = transfers;
                seenKeys{end+1} = key; %#ok<AGROW>
            end
        end

        if k < numPaths
            ePen = pathEdgesFast(adjEdge, bestPath);
            ePen = ePen(ePen > 0);
            if isempty(ePen), break; end
            wCur = Gwork.Edges.Weight;
            wCur(ePen) = wCur(ePen) + penaltyMinutes;
            Gwork.Edges.Weight = wCur;
        end
    end

    if nCand == 0
        rc = rc + 1;
        rowOrigin{rc} = origName; rowDestination{rc} = destName;
        rowDepartMinute(rc) = demand.departMinute(p);
        rowVolume(rc) = demand.volume(p);
        rowOdIndex(rc) = p;
        rowPathNodes{rc} = []; rowPathEdges{rc} = [];
        rowTravelTime(rc) = inf; rowWaitTime(rc) = 0; rowGeneralizedTime(rc) = inf;
        rowBoardLines{rc} = []; rowTransferStations{rc} = {}; rowHasPath(rc) = false;
        continue;
    end

    costs = candGen(1:nCand);
    minCost = min(costs);
    weights = exp(-theta * (costs - minCost));
    if sum(weights) <= 0
        shares = ones(size(weights)) / numel(weights);
    else
        shares = weights / sum(weights);
    end
    baselineCandidateTimes(p) = sum(shares .* costs);

    for c = 1:nCand
        if shares(c) < shareCutoff
            continue;
        end
        rc = rc + 1;
        rowOrigin{rc} = origName;
        rowDestination{rc} = destName;
        rowDepartMinute(rc) = demand.departMinute(p);
        rowVolume(rc) = demand.volume(p) * shares(c);
        rowOdIndex(rc) = p;
        rowPathNodes{rc} = candPathNodes{c};
        rowPathEdges{rc} = candPathEdges{c};
        rowTravelTime(rc) = candTravel(c);
        rowWaitTime(rc) = candWait(c);
        rowGeneralizedTime(rc) = candGen(c);
        rowBoardLines{rc} = candLines{c};
        rowTransferStations{rc} = candTransfers{c};
        rowHasPath(rc) = true;
    end
end

idx = 1:rc;
assignment = table(rowOrigin(idx), rowDestination(idx), rowDepartMinute(idx), ...
    rowVolume(idx), rowOdIndex(idx), rowPathNodes(idx), rowPathEdges(idx), ...
    rowTravelTime(idx), rowWaitTime(idx), rowGeneralizedTime(idx), ...
    rowBoardLines(idx), rowTransferStations(idx), rowHasPath(idx), ...
    'VariableNames', {'origin','destination','departMinute','volume','odIndex', ...
    'pathNodes','pathEdges','travelTime','waitTime','generalizedTime', ...
    'boardLines','transferStations','hasPath'});
end

function Gcost = buildEffectiveGraphFast(net, headways, params, penalty)
Gcost = net.G;
weights = net.fast.baseWeights;
eCode = net.fast.edgeTypeCode;
shuttleHeadway = getParam(params, 'shuttleHeadway', 5);
linePenaltyFactor = getParam(params, 'linePenaltyPerRideEdgeFactor', 0.30);

% Vectorized ride penalties
rideIdx = find(eCode == 1);
if ~isempty(rideIdx)
    lines = net.edgeLine(rideIdx);
    valid = lines > 0 & lines <= numel(penalty.line);
    weights(rideIdx(valid)) = weights(rideIdx(valid)) + linePenaltyFactor * penalty.line(lines(valid));
end

% Transfer penalties
trIdx = find(eCode == 2);
if ~isempty(trIdx)
    lA = net.fast.edgeLineA(trIdx);
    lB = net.fast.edgeLineB(trIdx);
    valid = lA > 0 & lB > 0;
    weights(trIdx(valid)) = weights(trIdx(valid)) + 0.25 * (headways(lA(valid)) + headways(lB(valid)));
    if ~isempty(penalty.stationMap) && penalty.stationMap.Count > 0
        for ii = 1:numel(trIdx)
            e = trIdx(ii);
            st = net.edgeStationA{e};
            if isKey(penalty.stationMap, st)
                weights(e) = weights(e) + penalty.stationMap(st);
            end
        end
    end
end

% Shuttle penalties
shIdx = find(eCode == 3);
if ~isempty(shIdx)
    weights(shIdx) = weights(shIdx) + 0.5 * shuttleHeadway + penalty.shuttle;
end

Gcost.Edges.Weight = weights;
end

function [bestPath, bestCost] = bestStatePathFast(Gcost, originStates, destStates, stateOriginWait)
bestPath = [];
bestCost = inf;
bestOi = 0;
bestDi = 0;

for oi = originStates
    d = distances(Gcost, oi, destStates);
    oWait = stateOriginWait(oi);
    [candDist, pos] = min(d + oWait);
    if candDist < bestCost
        bestCost = candDist;
        bestOi = oi;
        bestDi = destStates(pos);
    end
end

if bestOi > 0 && isfinite(bestCost)
    [bestPath, pathDist] = shortestpath(Gcost, bestOi, bestDi);
    bestCost = pathDist + stateOriginWait(bestOi);
end
end

function [edgeIds, usedLines, transfers] = describePathFast(net, adjEdge, pathNodes)
nStep = numel(pathNodes) - 1;
edgeIds = zeros(nStep, 1);
usedLines = zeros(nStep, 1);
transfers = cell(nStep, 1);
ec = 0; uc = 0; tc = 0;
prevLine = 0;
eCode = net.fast.edgeTypeCode;

for i = 1:nStep
    e = adjEdge(pathNodes(i), pathNodes(i+1));
    if e <= 0, continue; end
    ec = ec + 1;
    edgeIds(ec) = e;
    code = eCode(e);
    if code == 1
        l = net.edgeLine(e);
        if l ~= prevLine
            uc = uc + 1;
            usedLines(uc) = l;
            prevLine = l;
        end
    elseif code == 2
        tc = tc + 1;
        transfers{tc} = net.edgeStationA{e};
        prevLine = 0;
    elseif code == 3
        tc = tc + 1;
        transfers{tc} = [net.edgeStationA{e} '-shuttle'];
        prevLine = 0;
    elseif code == 4
        prevLine = 0;
    end
end
edgeIds = edgeIds(1:ec);
usedLines = unique(usedLines(1:uc), 'stable');
transfers = transfers(1:tc);
end

function edgeIds = pathEdgesFast(adjEdge, pathNodes)
nStep = numel(pathNodes) - 1;
edgeIds = zeros(nStep, 1);
for i = 1:nStep
    edgeIds(i) = adjEdge(pathNodes(i), pathNodes(i+1));
end
end

function penalty = emptyPenaltyState(net)
penalty = struct();
penalty.line = zeros(numel(net.lineNames), 1);
penalty.stationMap = containers.Map('KeyType', 'char', 'ValueType', 'double');
penalty.shuttle = 0;
end

function penalty = penaltyFromMetricsFast(net, metrics, params)
penalty = emptyPenaltyState(net);
penalty.line = metrics.headways(:) .* max(0, metrics.lineLoadRatio(:) - 1);
stFactor = getParam(params, 'stationDelayFactor', 6);
stCap = max(1, getParam(params, 'stationTransferCapacity', 1));
for i = 1:numel(metrics.transferStationNames)
    ratio = metrics.transferLoads(i) / stCap;
    val = stFactor * max(0, ratio - 1)^2;
    if val > 0
        penalty.stationMap(metrics.transferStationNames{i}) = val;
    end
end
if isfield(metrics, 'shuttleCapacity')
    shuttleHeadway = getParam(params, 'shuttleHeadway', 5);
    penalty.shuttle = shuttleHeadway * max(0, metrics.shuttleLoad / max(1, metrics.shuttleCapacity) - 1);
end
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
