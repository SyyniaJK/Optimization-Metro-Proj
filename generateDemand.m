function demand = generateDemand(net, params, numPairs, totalPassengers)
%GENERATEDEMAND Generate reproducible synthetic OD demand for one peak hour.

keyStations = {'人民广场','世纪大道','徐家汇','上海火车站','虹桥火车站','静安寺', ...
    '南京东路','陆家嘴','中山公园','龙阳路','东方体育中心','莘庄','五角场','上海南站'};

stationWeights = ones(numel(net.stations), 1);
for i = 1:numel(keyStations)
    idx = find(strcmp(net.stations, keyStations{i}), 1);
    if ~isempty(idx)
        stationWeights(idx) = stationWeights(idx) + 8;
    end
end

% Give terminal/suburban stations additional origin weight in the morning peak.
for l = 1:numel(net.routes)
    route = net.routes{l};
    terminalIdx = find(strcmp(net.stations, route{1}) | strcmp(net.stations, route{end}));
    stationWeights(terminalIdx) = stationWeights(terminalIdx) + 2;
end
stationWeights = stationWeights / sum(stationWeights);

timeBins = 0:params.timeStepMinutes:(params.periodMinutes - params.timeStepMinutes);
timeProfile = [0.7 0.85 1.05 1.20 1.30 1.20 1.05 0.95 0.90 0.85 0.80 0.75];
timeProfile = timeProfile(1:numel(timeBins));
timeProfile = timeProfile / sum(timeProfile);

origin = cell(numPairs, 1);
destination = cell(numPairs, 1);
departMinute = zeros(numPairs, 1);
volume = zeros(numPairs, 1);

pairVolumeRaw = exprndLike(numPairs, 1.1);
pairVolumeRaw = pairVolumeRaw / sum(pairVolumeRaw);
pairVolumes = max(20, round(totalPassengers * pairVolumeRaw));
pairVolumes = round(pairVolumes * totalPassengers / sum(pairVolumes));

for p = 1:numPairs
    oi = sampleDiscrete(stationWeights);
    di = sampleDiscrete(stationWeights);
    tries = 0;
    while di == oi && tries < 20
        di = sampleDiscrete(stationWeights);
        tries = tries + 1;
    end
    origin{p} = net.stations{oi};
    destination{p} = net.stations{di};
    departMinute(p) = timeBins(sampleDiscrete(timeProfile(:)));
    volume(p) = pairVolumes(p);
end

demand = table(origin, destination, departMinute, volume);
end

function idx = sampleDiscrete(prob)
u = rand();
c = cumsum(prob(:));
idx = find(u <= c, 1, 'first');
if isempty(idx)
    idx = numel(prob);
end
end

function x = exprndLike(n, scale)
% Avoid toolbox dependency on exprnd.
x = -scale * log(max(1e-12, rand(n, 1)));
end
