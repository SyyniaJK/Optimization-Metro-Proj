function [assignment, metrics, sueTrace] = assignPassengersSUE(net, demand, headways, baseHeadways, baselineTimes, params, maxIter, relTol)
%ASSIGNPASSENGERSSUE Fisk (1980) Stochastic User Equilibrium (SUE) via Flow-Averaging MSA.
% Implements the classic Method of Successive Averages (MSA) directly in flow
% space (Fisk 1980; Sheffi 1985):
%     x^{(k)} = (1 - 1/k) * x^{(k-1)} + (1/k) * y^{(k)}
% where y^{(k)} is the auxiliary Logit flow loaded at congestion penalties
% computed from the current averaged line/station loads x^{(k-1)}.
% Monitors the relative load-equilibrium gap:
%     gap_k = ||x^{(k)} - x^{(k-1)}||_2 / (1 + ||x^{(k-1)}||_2)
% and the auxiliary-vs-equilibrium gap ||y^{(k)} - x^{(k-1)}||_2 / (1 + ||x^{(k-1)}||_2).

if nargin < 7 || isempty(maxIter), maxIter = 25; end
if nargin < 8 || isempty(relTol),  relTol = 1e-2; end

pOnce = params;
pOnce.congestionFeedbackIterations = 1;
pOnce.forceNoFeedback = true;

numLines = numel(net.lineNames);
lineCap = params.trainCapacity * params.periodMinutes ./ headways(:);
stFactor = getParam(params, 'stationDelayFactor', 8);
stCap = max(1, getParam(params, 'stationTransferCapacity', 4300));
linePenFactor = getParam(params, 'linePenaltyPerRideEdgeFactor', 0.30);

% Averaged equilibrium loads (MSA flow state)
avgLineLoads = zeros(numLines, 1);
avgStMap = containers.Map('KeyType', 'char', 'ValueType', 'double');

gapHist = zeros(maxIter, 1);
auxGapHist = zeros(maxIter, 1);
objHist = zeros(maxIter, 1);
avgLossHist = zeros(maxIter, 1);
trExHist = zeros(maxIter, 1);
lineExHist = zeros(maxIter, 1);

assignment = [];
metrics = [];
convergedIter = maxIter;

for k = 1:maxIter
    % Compute congestion penalties from CURRENT averaged equilibrium loads
    linePen = headways(:) .* max(0, avgLineLoads ./ max(1, lineCap) - 1);
    stPenMap = containers.Map('KeyType', 'char', 'ValueType', 'double');
    stKeys = keys(avgStMap);
    for i = 1:numel(stKeys)
        st = stKeys{i};
        ratio = avgStMap(st) / stCap;
        val = stFactor * max(0, ratio - 1)^2;
        if val > 0
            stPenMap(st) = val;
        end
    end

    % Update effective graph edge weights
    w = net.G.Edges.Weight;
    for e = 1:numedges(net.G)
        tp = net.edgeType{e};
        if strcmp(tp, 'ride')
            l = net.edgeLine(e);
            if l > 0 && linePen(l) > 0
                w(e) = w(e) + linePenFactor * linePen(l);
            end
        elseif strcmp(tp, 'transfer')
            st = net.edgeStationA{e};
            if isKey(stPenMap, st)
                w(e) = w(e) + stPenMap(st);
            end
        end
    end
    netPen = net;
    netPen.G.Edges.Weight = w;
    if isfield(netPen, 'fast')
        netPen.fast.baseWeights = w;
    end

    % Auxiliary Logit loading y^{(k)}
    [auxAssign, ~] = assignPassengersFast(netPen, demand, headways, baselineTimes, pOnce);
    mAux = simulateQueues(net, auxAssign, headways, baseHeadways, baselineTimes, params);

    auxLineLoads = mAux.lineLoads(:);
    auxStMap = containers.Map('KeyType', 'char', 'ValueType', 'double');
    for i = 1:numel(mAux.transferStationNames)
        auxStMap(mAux.transferStationNames{i}) = mAux.transferLoads(i);
    end

    % Align station vectors for MSA flow update & gap calculation
    allStations = unique([keys(avgStMap), keys(auxStMap)]);
    oldSt = zeros(numel(allStations), 1);
    auxSt = zeros(numel(allStations), 1);
    for i = 1:numel(allStations)
        st = allStations{i};
        if isKey(avgStMap, st), oldSt(i) = avgStMap(st); end
        if isKey(auxStMap, st), auxSt(i) = auxStMap(st); end
    end

    oldFlow = [avgLineLoads; oldSt];
    auxFlow = [auxLineLoads; auxSt];

    % MSA step alpha_k = 1 / k (strictly Robbins-Monro convergent)
    alpha = 1.0 / k;
    newLineLoads = (1 - alpha) * avgLineLoads + alpha * auxLineLoads;
    newSt = (1 - alpha) * oldSt + alpha * auxSt;
    newFlow = [newLineLoads; newSt];

    stepGap = norm(newFlow - oldFlow) / (1.0 + norm(oldFlow));
    auxGap  = norm(auxFlow - oldFlow) / (1.0 + norm(oldFlow));

    avgLineLoads = newLineLoads;
    avgStMap = containers.Map('KeyType', 'char', 'ValueType', 'double');
    for i = 1:numel(allStations)
        if newSt(i) > 0
            avgStMap(allStations{i}) = newSt(i);
        end
    end

    gapHist(k) = stepGap;
    auxGapHist(k) = auxGap;
    objHist(k) = mAux.objective;
    avgLossHist(k) = mAux.systemAverageLoss;
    trExHist(k) = sum(max(0, newSt - stCap));
    lineExHist(k) = sum(max(0, newLineLoads - lineCap));

    assignment = auxAssign;
    metrics = mAux;
    metrics.equilibriumTransferExcess = trExHist(k);
    metrics.equilibriumLineExcess = lineExHist(k);

    if k >= 3 && stepGap <= relTol
        convergedIter = k;
        break;
    end
end

sueTrace = struct();
sueTrace.iterations = convergedIter;
sueTrace.relGap = gapHist(1:convergedIter);
sueTrace.auxGap = auxGapHist(1:convergedIter);
sueTrace.objective = objHist(1:convergedIter);
sueTrace.systemAverageLoss = avgLossHist(1:convergedIter);
sueTrace.transferExcess = trExHist(1:convergedIter);
sueTrace.lineExcess = lineExHist(1:convergedIter);
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
