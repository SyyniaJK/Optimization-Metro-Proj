function scenarioNet = applyDisruption(net, scenario)
%APPLYDISRUPTION Remove failed station/line edges from the state graph.

scenarioNet = net;
G = net.G;
removeMask = false(numedges(G), 1);

switch lower(scenario.type)
    case 'normal'
        scenarioNet.scenario = scenario;
        return;

    case 'linesegment'
        lineIdx = find(strcmp(net.lineNames, scenario.line), 1);
        if isempty(lineIdx)
            error('Unknown line: %s', scenario.line);
        end
        route = net.routes{lineIdx};
        fromIdx = find(strcmp(route, scenario.fromStation), 1);
        toIdx = find(strcmp(route, scenario.toStation), 1);
        if isempty(fromIdx) || isempty(toIdx)
            error('The specified stations are not both on %s.', scenario.line);
        end
        lo = min(fromIdx, toIdx);
        hi = max(fromIdx, toIdx);
        failedPairs = route(lo:hi);
        for e = 1:numedges(G)
            if strcmp(net.edgeType{e}, 'ride') && net.edgeLine(e) == lineIdx
                a = net.edgeStationA{e};
                b = net.edgeStationB{e};
                ia = find(strcmp(failedPairs, a), 1);
                ib = find(strcmp(failedPairs, b), 1);
                if ~isempty(ia) && ~isempty(ib) && abs(ia - ib) == 1
                    removeMask(e) = true;
                end
            end
        end

    case 'stationclosure'
        station = scenario.station;
        for e = 1:numedges(G)
            if strcmp(net.edgeStationA{e}, station) || strcmp(net.edgeStationB{e}, station)
                removeMask(e) = true;
            end
        end

    otherwise
        error('Unsupported disruption type: %s', scenario.type);
end

keepMask = ~removeMask;
scenarioNet.G = rmedge(G, find(removeMask));
scenarioNet.edgeType = net.edgeType(keepMask);
scenarioNet.edgeLine = net.edgeLine(keepMask);
scenarioNet.edgeStationA = net.edgeStationA(keepMask);
scenarioNet.edgeStationB = net.edgeStationB(keepMask);
scenarioNet.removedEdgeOriginalMask = removeMask;
scenarioNet.scenario = scenario;
end
