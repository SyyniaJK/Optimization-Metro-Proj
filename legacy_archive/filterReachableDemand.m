function filteredDemand = filterReachableDemand(demand, diagnostics)
%FILTERREACHABLEDEMAND Remove OD rows that are unreachable even normally.

keep = diagnostics.normalReachable;
filteredDemand = demand(keep, :);
end
