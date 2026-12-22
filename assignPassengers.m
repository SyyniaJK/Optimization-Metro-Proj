function [assignment, baselineTimes] = assignPassengers(net, demand, headways, baselineTimesIn, params)
%ASSIGNPASSENGERS Assign OD demand to candidate paths with Logit splitting.
% The assignment can optionally run a short congestion-feedback loop. In
% that loop, line/station/shuttle queue delays from the previous assignment
% are added back into generalized path costs before passengers are reassigned.

if nargin < 5 || isempty(params)
    params = struct();
end
if nargin < 4
    baselineTimesIn = [];
end

feedbackIterations = max(1, round(getParam(params, 'congestionFeedbackIterations', 1)));
if isfield(params, 'forceNoFeedback') && params.forceNoFeedback
    feedbackIterations = 1;
end

zeroPenalty = emptyPenaltyState(net);
[assignment, candidateBaselineTimes] = assignPassengersOnce(net, demand, headways, params, zeroPenalty);
if isempty(baselineTimesIn)
    baselineTimes = candidateBaselineTimes;
else
    baselineTimes = baselineTimesIn;
end

trace = struct();
trace.systemAverageLoss = [];
trace.objective = [];
trace.lineExcess = [];
trace.transferExcess = [];

if feedbackIterations <= 1
    assignment.Properties.UserData.feedbackTrace = trace;
    return;
end

penalty = zeroPenalty;
damping = getParam(params, 'feedbackDamping', 0.65);
baseHeadways = getParam(params, 'feedbackBaseHeadways', []);
if isempty(baseHeadways) || numel(baseHeadways) ~= numel(headways)
    if isfield(net, 'defaultHeadways') && numel(net.defaultHeadways) == numel(headways)
        baseHeadways = net.defaultHeadways;
    else
        baseHeadways = headways;
    end
end

for iter = 1:feedbackIterations
    [assignment, ~] = assignPassengersOnce(net, demand, headways, params, penalty);
    metrics = simulateQueues(net, assignment, headways, baseHeadways, baselineTimes, params);

    trace.systemAverageLoss(end+1, 1) = metrics.systemAverageLoss; %#ok<AGROW>
    trace.objective(end+1, 1) = metrics.objective; %#ok<AGROW>
    trace.lineExcess(end+1, 1) = metrics.lineExcess; %#ok<AGROW>
    trace.transferExcess(end+1, 1) = metrics.transferExcess; %#ok<AGROW>

    nextPenalty = penaltyFromMetrics(net, metrics, params);
    penalty.line = (1 - damping) * penalty.line + damping * nextPenalty.line;
    penalty.shuttle = (1 - damping) * penalty.shuttle + damping * nextPenalty.shuttle;
    penalty.stationNames = nextPenalty.stationNames;
    penalty.stationPenalty = nextPenalty.stationPenalty;
end

assignment.Properties.UserData.feedbackTrace = trace;
end

function [assignment, baselineCandidateTimes] = assignPassengersOnce(net, demand, headways, params, penalty)
numOD = height(demand);
numPaths = getParam(params, 'numCandidatePaths', 2);
theta = getParam(params, 'logitTheta', 0.22);
shareCutoff = getParam(params, 'pathShareCutoff', 1e-3);

rowOrigin = {};
rowDestination = {};
rowDepartMinute = [];
rowVolume = [];
rowOdIndex = [];
rowPathNodes = {};
rowPathEdges = {};
rowTravelTime = [];
rowWaitTime = [];
rowGeneralizedTime = [];
rowBoardLines = {};
rowTransferStations = {};
rowHasPath = [];

baselineCandidateTimes = inf(numOD, 1);

for p = 1:numOD
    candidates = findCandidatePaths(net, demand.origin{p}, demand.destination{p}, ...
        headways, numPaths, params, penalty);

    if isempty(candidates)
        rowOrigin{end+1,1} = demand.origin{p}; %#ok<AGROW>
        rowDestination{end+1,1} = demand.destination{p}; %#ok<AGROW>
        rowDepartMinute(end+1,1) = demand.departMinute(p); %#ok<AGROW>
        rowVolume(end+1,1) = demand.volume(p); %#ok<AGROW>
        rowOdIndex(end+1,1) = p; %#ok<AGROW>
        rowPathNodes{end+1,1} = []; %#ok<AGROW>
        rowPathEdges{end+1,1} = []; %#ok<AGROW>
        rowTravelTime(end+1,1) = inf; %#ok<AGROW>
        rowWaitTime(end+1,1) = 0; %#ok<AGROW>
        rowGeneralizedTime(end+1,1) = inf; %#ok<AGROW>
        rowBoardLines{end+1,1} = []; %#ok<AGROW>
        rowTransferStations{end+1,1} = {}; %#ok<AGROW>
        rowHasPath(end+1,1) = false; %#ok<AGROW>
        continue;
    end

    costs = [candidates.generalizedTime]';
    finiteCost = isfinite(costs);
    if ~any(finiteCost)
        continue;
    end
    costs = costs(finiteCost);
    candidates = candidates(finiteCost);
    minCost = min(costs);
    weights = exp(-theta * (costs - minCost));
    if sum(weights) <= 0
        shares = ones(size(weights)) / numel(weights);
    else
        shares = weights / sum(weights);
    end
    baselineCandidateTimes(p) = sum(shares .* costs);

    for c = 1:numel(candidates)
        if shares(c) < shareCutoff
            continue;
        end
        rowOrigin{end+1,1} = demand.origin{p}; %#ok<AGROW>
        rowDestination{end+1,1} = demand.destination{p}; %#ok<AGROW>
        rowDepartMinute(end+1,1) = demand.departMinute(p); %#ok<AGROW>
        rowVolume(end+1,1) = demand.volume(p) * shares(c); %#ok<AGROW>
        rowOdIndex(end+1,1) = p; %#ok<AGROW>
        rowPathNodes{end+1,1} = candidates(c).pathNodes; %#ok<AGROW>
        rowPathEdges{end+1,1} = candidates(c).pathEdges; %#ok<AGROW>
        rowTravelTime(end+1,1) = candidates(c).travelTime; %#ok<AGROW>
        rowWaitTime(end+1,1) = candidates(c).waitTime; %#ok<AGROW>
        rowGeneralizedTime(end+1,1) = candidates(c).generalizedTime; %#ok<AGROW>
        rowBoardLines{end+1,1} = candidates(c).boardLines; %#ok<AGROW>
        rowTransferStations{end+1,1} = candidates(c).transferStations; %#ok<AGROW>
        rowHasPath(end+1,1) = true; %#ok<AGROW>
    end
end

assignment = table(rowOrigin, rowDestination, rowDepartMinute, rowVolume, rowOdIndex, ...
    rowPathNodes, rowPathEdges, rowTravelTime, rowWaitTime, rowGeneralizedTime, ...
    rowBoardLines, rowTransferStations, rowHasPath, ...
    'VariableNames', {'origin','destination','departMinute','volume','odIndex', ...
    'pathNodes','pathEdges','travelTime','waitTime','generalizedTime', ...
    'boardLines','transferStations','hasPath'});
end

function candidates = findCandidatePaths(net, origin, destination, headways, numPaths, params, penalty)
originStates = find(strcmp(net.stateStation, origin));
destStates = find(strcmp(net.stateStation, destination));
originStates = originStates(ismember(originStates, 1:numnodes(net.G)));
destStates = destStates(ismember(destStates, 1:numnodes(net.G)));

if isempty(originStates) || isempty(destStates)
    candidates = [];
    return;
end

Gwork = buildEffectiveGraph(net, headways, params, penalty);
candidates = struct('pathNodes', {}, 'pathEdges', {}, 'travelTime', {}, ...
    'waitTime', {}, 'generalizedTime', {}, 'boardLines', {}, 'transferStations', {});
seen = containers.Map('KeyType', 'char', 'ValueType', 'logical');
penaltyMinutes = getParam(params, 'pathPenaltyMinutes', 18);

for k = 1:numPaths
    [bestPath, bestCost] = bestStatePath(Gwork, net, originStates, destStates, headways, penalty);
    if isempty(bestPath) || isinf(bestCost)
        break;
    end
    key = sprintf('%d-', bestPath);
    if ~isKey(seen, key)
        [edgeIds, usedLines, transfers] = describePath(net, bestPath);
        if ~isempty(edgeIds)
            travelTime = sum(net.G.Edges.Weight(edgeIds));
            waitTime = bestCost - travelTime;
            candidates(end+1).pathNodes = bestPath; %#ok<AGROW>
            candidates(end).pathEdges = edgeIds;
            candidates(end).travelTime = travelTime;
            candidates(end).waitTime = max(0, waitTime);
            candidates(end).generalizedTime = bestCost;
            candidates(end).boardLines = usedLines;
            candidates(end).transferStations = transfers;
            seen(key) = true;
        end
    end

    edgeIds = pathEdgesInGraph(Gwork, bestPath);
    edgeIds = edgeIds(edgeIds > 0);
    if isempty(edgeIds)
        break;
    end
    Gwork.Edges.Weight(edgeIds) = Gwork.Edges.Weight(edgeIds) + penaltyMinutes;
end
end

function Gcost = buildEffectiveGraph(net, headways, params, penalty)
Gcost = net.G;
weights = net.G.Edges.Weight;
shuttleHeadway = getParam(params, 'shuttleHeadway', 5);
linePenaltyFactor = getParam(params, 'linePenaltyPerRideEdgeFactor', 0.30);

for e = 1:numedges(net.G)
    type = net.edgeType{e};
    ends = net.G.Edges.EndNodes(e,:);
    if iscell(ends)
        a = findnode(net.G, ends{1});
        b = findnode(net.G, ends{2});
    else
        a = ends(1);
        b = ends(2);
    end

    if strcmp(type, 'ride')
        line = net.edgeLine(e);
        if line > 0 && line <= numel(penalty.line)
            weights(e) = weights(e) + linePenaltyFactor * penalty.line(line);
        end
    elseif strcmp(type, 'transfer')
        lineA = net.stateLine(a);
        lineB = net.stateLine(b);
        if lineA > 0 && lineB > 0
            weights(e) = weights(e) + 0.25 * (headways(lineA) + headways(lineB));
        end
        weights(e) = weights(e) + stationPenalty(penalty, net.edgeStationA{e});
    elseif strcmp(type, 'shuttle')
        weights(e) = weights(e) + 0.5 * shuttleHeadway + penalty.shuttle;
    end
end
Gcost.Edges.Weight = weights;
end

function [bestPath, bestCost] = bestStatePath(Gcost, net, originStates, destStates, headways, penalty)
bestPath = [];
bestCost = inf;
for oi = reshape(originStates, 1, [])
    d = distances(Gcost, oi, destStates);
    line = net.stateLine(oi);
    originWait = 0;
    if line > 0
        originWait = 0.5 * headways(line);
        if line <= numel(penalty.line)
            originWait = originWait + 0.5 * penalty.line(line);
        end
    end
    [candidateDist, pos] = min(d + originWait);
    if candidateDist < bestCost
        [candidatePath, pathDist] = shortestpath(Gcost, oi, destStates(pos));
        bestPath = candidatePath;
        bestCost = pathDist + originWait;
    end
end
end

function [edgeIds, usedLines, transfers] = describePath(net, pathNodes)
edgeIds = [];
usedLines = [];
transfers = {};
previousRideLine = 0;
for i = 1:(numel(pathNodes)-1)
    e = findBestEdge(net.G, pathNodes(i), pathNodes(i+1));
    if e <= 0
        continue;
    end
    edgeIds(end+1,1) = e; %#ok<AGROW>
    edgeType = net.edgeType{e};
    if strcmp(edgeType, 'ride')
        line = net.edgeLine(e);
        if line ~= previousRideLine
            usedLines(end+1,1) = line; %#ok<AGROW>
            previousRideLine = line;
        end
    elseif strcmp(edgeType, 'transfer')
        transfers{end+1,1} = net.edgeStationA{e}; %#ok<AGROW>
        previousRideLine = 0;
    elseif strcmp(edgeType, 'shuttle')
        transfers{end+1,1} = [net.edgeStationA{e} '-shuttle']; %#ok<AGROW>
        previousRideLine = 0;
    elseif strcmp(edgeType, 'access')
        previousRideLine = 0;
    end
end
usedLines = unique(usedLines, 'stable');
end

function edgeIds = pathEdgesInGraph(G, pathNodes)
edgeIds = zeros(max(0, numel(pathNodes)-1), 1);
for i = 1:(numel(pathNodes)-1)
    edgeIds(i) = findBestEdge(G, pathNodes(i), pathNodes(i+1));
end
end

function e = findBestEdge(G, a, b)
e = findedge(G, a, b);
if isempty(e) || all(e <= 0)
    e = 0;
    return;
end
if numel(e) > 1
    weights = G.Edges.Weight(e);
    [~, bestIdx] = min(weights);
    e = e(bestIdx);
end
end

function penalty = emptyPenaltyState(net)
penalty = struct();
penalty.line = zeros(numel(net.lineNames), 1);
penalty.stationNames = {};
penalty.stationPenalty = [];
penalty.shuttle = 0;
end

function penalty = penaltyFromMetrics(net, metrics, params)
penalty = emptyPenaltyState(net);
penalty.line = metrics.headways(:) .* max(0, metrics.lineLoadRatio(:) - 1);
penalty.stationNames = metrics.transferStationNames(:);
penalty.stationPenalty = zeros(numel(penalty.stationNames), 1);
stationDelayFactor = getParam(params, 'stationDelayFactor', 6);
for i = 1:numel(penalty.stationNames)
    ratio = metrics.transferLoads(i) / max(1, getParam(params, 'stationTransferCapacity', 1));
    penalty.stationPenalty(i) = stationDelayFactor * max(0, ratio - 1)^2;
end
if isfield(metrics, 'shuttleCapacity')
    shuttleHeadway = getParam(params, 'shuttleHeadway', 5);
    penalty.shuttle = shuttleHeadway * max(0, metrics.shuttleLoad / max(1, metrics.shuttleCapacity) - 1);
end
end

function value = stationPenalty(penalty, stationName)
value = 0;
if isempty(penalty.stationNames)
    return;
end
idx = find(strcmp(penalty.stationNames, stationName), 1);
if ~isempty(idx)
    value = penalty.stationPenalty(idx);
end
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
