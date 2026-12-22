function shuttleNet = addBusShuttle(net, fromStation, toStation, lineName, shuttleTime)
%ADDBUSSHUTTLE Add a temporary bus-bridge edge for a disrupted metro segment.
% If the endpoints are not adjacent on the selected line, the shuttle is
% added along every consecutive station pair in the disrupted corridor.

lineIdx = find(strcmp(net.lineNames, lineName), 1);
if isempty(lineIdx)
    error('Unknown line: %s', lineName);
end

route = net.routes{lineIdx};
fromIdx = find(strcmp(route, fromStation), 1);
toIdx = find(strcmp(route, toStation), 1);
if isempty(fromIdx) || isempty(toIdx)
    error('Cannot find shuttle endpoints %s and %s on %s.', fromStation, toStation, lineName);
end

shuttleNet = net;
lo = min(fromIdx, toIdx);
hi = max(fromIdx, toIdx);
numSegments = hi - lo;
segmentTime = shuttleTime / max(1, numSegments);
for r = lo:(hi-1)
    aStation = route{r};
    bStation = route{r+1};
    fromNode = find(strcmp(net.stateStation, aStation) & net.stateLine == lineIdx, 1);
    toNode = find(strcmp(net.stateStation, bStation) & net.stateLine == lineIdx, 1);
    shuttleNet.G = addedge(shuttleNet.G, fromNode, toNode, segmentTime);
    shuttleNet.edgeType{end+1,1} = 'shuttle'; %#ok<AGROW>
    shuttleNet.edgeLine(end+1,1) = 0; %#ok<AGROW>
    shuttleNet.edgeStationA{end+1,1} = aStation; %#ok<AGROW>
    shuttleNet.edgeStationB{end+1,1} = bStation; %#ok<AGROW>
end

shuttleNet.shuttle = struct();
shuttleNet.shuttle.fromStation = fromStation;
shuttleNet.shuttle.toStation = toStation;
shuttleNet.shuttle.lineName = lineName;
shuttleNet.shuttle.time = shuttleTime;
shuttleNet.shuttle.numSegments = numSegments;
end
