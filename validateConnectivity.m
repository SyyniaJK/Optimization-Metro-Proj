function diagnostics = validateConnectivity(normalNet, disruptedNet, shuttleNet, demand, outputFile)
%VALIDATECONNECTIVITY Diagnose which OD rows are reachable in each network.
% The diagnostic is row-based so it can be joined directly with the demand
% table. It is mainly used to separate true disruption-caused no-path demand
% from topology or synthetic-demand anomalies.

if nargin < 5
    outputFile = '';
end

numRows = height(demand);
normalReachable = false(numRows, 1);
disruptedReachable = false(numRows, 1);
shuttleReachable = false(numRows, 1);
normalTime = inf(numRows, 1);
disruptedTime = inf(numRows, 1);
shuttleTime = inf(numRows, 1);

for i = 1:numRows
    [normalReachable(i), normalTime(i)] = stationReachability(normalNet, demand.origin{i}, demand.destination{i});
    [disruptedReachable(i), disruptedTime(i)] = stationReachability(disruptedNet, demand.origin{i}, demand.destination{i});
    [shuttleReachable(i), shuttleTime(i)] = stationReachability(shuttleNet, demand.origin{i}, demand.destination{i});
end

causedByDisruption = normalReachable & ~disruptedReachable;
fixedByShuttle = causedByDisruption & shuttleReachable;
normalUnreachable = ~normalReachable;

diagnostics = table(demand.origin, demand.destination, demand.volume, ...
    normalReachable, disruptedReachable, shuttleReachable, ...
    causedByDisruption, fixedByShuttle, normalUnreachable, ...
    normalTime, disruptedTime, shuttleTime, ...
    'VariableNames', {'origin','destination','volume', ...
    'normalReachable','disruptedReachable','shuttleReachable', ...
    'causedByDisruption','fixedByShuttle','normalUnreachable', ...
    'normalTime','disruptedTime','shuttleTime'});

diagnostics.Properties.UserData.summary = summarizeConnectivity(diagnostics);

if ~isempty(outputFile)
    outDir = fileparts(outputFile);
    if ~isempty(outDir) && ~exist(outDir, 'dir')
        mkdir(outDir);
    end
    writetable(diagnostics, outputFile);
end
end

function [reachable, bestTime] = stationReachability(net, origin, destination)
originStates = find(strcmp(net.stateStation, origin));
destStates = find(strcmp(net.stateStation, destination));
originStates = originStates(ismember(originStates, 1:numnodes(net.G)));
destStates = destStates(ismember(destStates, 1:numnodes(net.G)));

if isempty(originStates) || isempty(destStates)
    reachable = false;
    bestTime = inf;
    return;
end

bestTime = inf;
for oi = reshape(originStates, 1, [])
    d = distances(net.G, oi, destStates);
    bestTime = min(bestTime, min(d));
end
reachable = isfinite(bestTime);
end

function summary = summarizeConnectivity(diagnostics)
summary = struct();
summary.totalVolume = sum(diagnostics.volume);
summary.normalUnreachableVolume = sum(diagnostics.volume(diagnostics.normalUnreachable));
summary.disruptionCausedNoPathVolume = sum(diagnostics.volume(diagnostics.causedByDisruption));
summary.fixedByShuttleVolume = sum(diagnostics.volume(diagnostics.fixedByShuttle));
summary.normalUnreachableRows = sum(diagnostics.normalUnreachable);
summary.disruptionCausedNoPathRows = sum(diagnostics.causedByDisruption);
summary.fixedByShuttleRows = sum(diagnostics.fixedByShuttle);
end
