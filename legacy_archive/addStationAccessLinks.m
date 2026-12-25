function accessNet = addStationAccessLinks(closedNet, originalNet, closedStation, accessTime)
%ADDSTATIONACCESSLINKS Add ground access from a closed station to neighbors.
% This models walking or short surface shuttles from the closed station area
% to adjacent open stations. It is used only as an extension scenario for
% station closures; it does not reopen metro service at the closed station.

if nargin < 4
    accessTime = 10;
end

accessNet = closedNet;
for l = 1:numel(originalNet.routes)
    route = originalNet.routes{l};
    pos = find(strcmp(route, closedStation), 1);
    if isempty(pos)
        continue;
    end

    closedNode = find(strcmp(originalNet.stateStation, closedStation) & originalNet.stateLine == l, 1);
    if isempty(closedNode) || closedNode > numnodes(accessNet.G)
        continue;
    end

    neighborPositions = [pos - 1, pos + 1];
    for np = neighborPositions
        if np < 1 || np > numel(route)
            continue;
        end
        neighborStation = route{np};
        neighborNode = find(strcmp(originalNet.stateStation, neighborStation) & originalNet.stateLine == l, 1);
        if isempty(neighborNode) || neighborNode > numnodes(accessNet.G)
            continue;
        end

        if findedge(accessNet.G, closedNode, neighborNode) == 0
            accessNet.G = addedge(accessNet.G, closedNode, neighborNode, accessTime);
            accessNet.edgeType{end+1,1} = 'access'; %#ok<AGROW>
            accessNet.edgeLine(end+1,1) = 0; %#ok<AGROW>
            accessNet.edgeStationA{end+1,1} = closedStation; %#ok<AGROW>
            accessNet.edgeStationB{end+1,1} = neighborStation; %#ok<AGROW>
        end
    end
end

accessNet.access = struct();
accessNet.access.closedStation = closedStation;
accessNet.access.accessTime = accessTime;
end
