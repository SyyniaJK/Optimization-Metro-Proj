function net = buildShanghaiNetwork()
%BUILDSHANGHAINETWORK Build a simplified but broad Shanghai metro state graph.
% 每个“站点-线路”是一个状态节点；相邻站同线连接为乘车边；
% 同一物理站的不同线路状态之间连接为换乘边。

lineNames = {'1号线','2号线','3号线','4号线','5号线','6号线','7号线', ...
    '8号线','9号线','10号线','11号线','12号线','13号线','14号线','15号线','16号线','17号线','18号线'};

routes = cell(size(lineNames));
routes{1} = {'莘庄','外环路','莲花路','锦江乐园','上海南站','漕宝路','上海体育馆','徐家汇','衡山路','常熟路','陕西南路','黄陂南路','人民广场','新闸路','汉中路','上海火车站','中山北路','延长路','上海马戏城','汶水路','彭浦新村','共康路','通河新村','呼兰路','共富新村','宝安公路','友谊西路','富锦路'};
routes{2} = {'徐泾东','虹桥火车站','虹桥2号航站楼','淞虹路','北新泾','威宁路','娄山关路','中山公园','江苏路','静安寺','南京西路','人民广场','南京东路','陆家嘴','东昌路','世纪大道','上海科技馆','世纪公园','龙阳路','张江高科','金科路','广兰路','唐镇','创新中路','华夏东路','川沙','凌空路','远东大道','海天三路','浦东1号2号航站楼'};
routes{3} = {'上海南站','石龙路','龙漕路','漕溪路','宜山路','虹桥路','延安西路','中山公园','金沙江路','曹杨路','镇坪路','中潭路','上海火车站','宝山路','东宝兴路','虹口足球场','赤峰路','大柏树','江湾镇','殷高西路','长江南路','淞发路','张华浜','淞滨路','水产路','宝杨路','友谊路','铁力路','江杨北路'};
routes{4} = {'宜山路','上海体育馆','上海体育场','东安路','大木桥路','鲁班路','西藏南路','南浦大桥','塘桥','蓝村路','浦电路','世纪大道','浦东大道','杨树浦路','大连路','临平路','海伦路','宝山路','上海火车站','中潭路','镇坪路','曹杨路','金沙江路','中山公园','延安西路','虹桥路'};
routes{5} = {'莘庄','春申路','银都路','颛桥','北桥','剑川路','东川路','金平路','华宁路','文井路','闵行开发区','江川路','西渡','萧塘','奉浦大道','环城东路','望园路','金海湖','奉贤新城'};
routes{6} = {'东方体育中心','灵岩南路','上南路','华夏西路','高青路','东明路','高科西路','临沂新村','上海儿童医学中心','蓝村路','浦电路','世纪大道','源深体育中心','民生路','北洋泾路','德平路','云山路','金桥路','博兴路','五莲路','巨峰路','东靖路','五洲大道','洲海路','外高桥保税区南','航津路','外高桥保税区北','港城路'};
routes{7} = {'美兰湖','罗南新村','潘广路','刘行','顾村公园','祁华路','上海大学','南陈路','上大路','场中路','大场镇','行知路','大华三路','新村路','岚皋路','镇坪路','长寿路','昌平路','静安寺','常熟路','肇嘉浜路','东安路','龙华中路','后滩','长清路','耀华路','云台路','高科西路','杨高南路','锦绣路','芳华路','龙阳路','花木路'};
routes{8} = {'沈杜公路','联航路','江月路','浦江镇','芦恒路','凌兆新村','东方体育中心','杨思','成山路','耀华路','中华艺术宫','西藏南路','陆家浜路','老西门','大世界','人民广场','曲阜路','中兴路','西藏北路','虹口足球场','曲阳路','四平路','鞍山新村','江浦路','黄兴路','延吉中路','黄兴公园','翔殷路','嫩江路','市光路'};
routes{9} = {'松江南站','醉白池','松江体育中心','松江新城','松江大学城','洞泾','佘山','泗泾','九亭','中春路','七宝','星中路','合川路','漕河泾开发区','桂林路','宜山路','徐家汇','肇嘉浜路','嘉善路','打浦桥','马当路','陆家浜路','小南门','商城路','世纪大道','杨高中路','芳甸路','蓝天路','台儿庄路','金桥','金吉路','金海路','顾唐路','民雷路','曹路'};
routes{10} = {'虹桥火车站','虹桥2号航站楼','虹桥1号航站楼','上海动物园','龙溪路','水城路','伊犁路','宋园路','虹桥路','交通大学','上海图书馆','陕西南路','新天地','老西门','豫园','南京东路','天潼路','四川北路','海伦路','邮电新村','四平路','同济大学','国权路','五角场','江湾体育场','三门路','殷高东路','新江湾城','国帆路','双江路','高桥西','高桥','港城路','基隆路'};
routes{11} = {'迪士尼','康新公路','秀沿路','罗山路','御桥','浦三路','三林东','三林','东方体育中心','龙耀路','云锦路','龙华','上海游泳馆','徐家汇','交通大学','江苏路','隆德路','曹杨路','枫桥路','真如','上海西站','李子园','祁连山路','武威路','桃浦新村','南翔','马陆','嘉定新城','白银路','嘉定西','嘉定北'};
routes{12} = {'七莘路','虹莘路','顾戴路','东兰路','虹梅路','虹漕路','桂林公园','漕宝路','龙漕路','龙华','龙华中路','大木桥路','嘉善路','陕西南路','南京西路','汉中路','曲阜路','天潼路','国际客运中心','提篮桥','大连路','江浦公园','宁国路','隆昌路','爱国路','复兴岛','东陆路','巨峰路','杨高北路','金京路','申江路','金海路'};
routes{13} = {'金运路','金沙江西路','丰庄','祁连山南路','真北路','大渡河路','金沙江路','隆德路','武宁路','长寿路','江宁路','汉中路','自然博物馆','南京西路','淮海中路','新天地','马当路','世博会博物馆','世博大道','长清路','成山路','东明路','华鹏路','下南路','北蔡','陈春路','莲溪路','华夏中路','中科路','学林路','张江路'};
routes{14} = {'封浜','乐秀路','临洮路','嘉怡路','定边路','真新新村','真光路','铜川路','真如','中宁路','曹杨路','武宁路','武定路','静安寺','一大会址黄陂南路','大世界','豫园','陆家嘴','浦东南路','浦东大道','源深路','昌邑路','歇浦路','龙居路','云山路','蓝天路','黄杨路','云顺路','浦东足球场','金粤路','桂桥路'};
routes{15} = {'紫竹高新区','永德路','元江路','双柏路','曙建路','景西路','虹梅南路','华东理工大学','上海南站','桂林公园','桂林路','吴中路','姚虹路','红宝石路','娄山关路','长风公园','大渡河路','梅岭北路','铜川路','上海西站','武威东路','古浪路','祁安路','南大路','丰翔路','锦秋路','顾村公园'};
routes{16} = {'龙阳路','华夏中路','罗山路','周浦东','鹤沙航城','航头东','新场','野生动物园','惠南','惠南东','书院','临港大道','滴水湖'};
routes{17} = {'虹桥火车站','诸光路','蟠龙路','徐盈路','徐泾北城','嘉松中路','赵巷','汇金路','青浦新城','漕盈路','淀山湖大道','朱家角','东方绿舟'};
routes{18} = {'长江南路','殷高路','上海财经大学','复旦大学','国权路','抚顺路','江浦路','江浦公园','平凉路','丹阳路','昌邑路','民生路','杨高中路','迎春路','龙阳路','芳芯路','北中路','莲溪路','御桥','康桥','周浦','繁荣路','沈梅路','鹤涛路','下沙','航头'};

defaultHeadways = [4.0 3.5 5.0 5.0 6.0 5.0 4.5 4.5 4.0 4.5 5.0 5.0 5.0 5.5 6.0 7.0 8.0 6.0];
minHeadways = max(2.5, defaultHeadways - 1.5);
maxHeadways = defaultHeadways + 2.0;

[stations, ~, stationIndexByRoute] = unique([routes{:}], 'stable');
numStations = numel(stations);

stateStation = {};
stateLine = [];
stateName = {};
stateKey = containers.Map('KeyType', 'char', 'ValueType', 'double');
idx = 0;
for l = 1:numel(lineNames)
    for r = 1:numel(routes{l})
        idx = idx + 1;
        stateStation{idx,1} = routes{l}{r}; %#ok<AGROW>
        stateLine(idx,1) = l; %#ok<AGROW>
        stateName{idx,1} = sprintf('%s|%s', routes{l}{r}, lineNames{l}); %#ok<AGROW>
        stateKey(stateName{idx}) = idx;
    end
end

s = [];
t = [];
w = [];
edgeType = {};
edgeLine = [];
edgeStationA = {};
edgeStationB = {};

for l = 1:numel(lineNames)
    route = routes{l};
    for r = 1:(numel(route)-1)
        a = stateKey(sprintf('%s|%s', route{r}, lineNames{l}));
        b = stateKey(sprintf('%s|%s', route{r+1}, lineNames{l}));
        segmentTime = estimateSegmentTime(route{r}, route{r+1});
        [s,t,w,edgeType,edgeLine,edgeStationA,edgeStationB] = addEdge( ...
            s,t,w,edgeType,edgeLine,edgeStationA,edgeStationB,a,b,segmentTime,'ride',l,route{r},route{r+1});
    end
end

transferTime = 5.0;
for k = 1:numStations
    station = stations{k};
    stateIds = find(strcmp(stateStation, station));
    if numel(stateIds) > 1
        for a = 1:(numel(stateIds)-1)
            for b = (a+1):numel(stateIds)
                [s,t,w,edgeType,edgeLine,edgeStationA,edgeStationB] = addEdge( ...
                    s,t,w,edgeType,edgeLine,edgeStationA,edgeStationB, ...
                    stateIds(a),stateIds(b),transferTime,'transfer',0,station,station);
            end
        end
    end
end

G = graph(s, t, w, stateName);
[edgeType, edgeLine, edgeStationA, edgeStationB] = alignEdgeMetadata(G, s, t, edgeType, edgeLine, edgeStationA, edgeStationB);

% Physical graph for simple visualization.
ps = [];
pt = [];
pw = [];
for l = 1:numel(routes)
    route = routes{l};
    for r = 1:(numel(route)-1)
        ps(end+1) = find(strcmp(stations, route{r}), 1); %#ok<AGROW>
        pt(end+1) = find(strcmp(stations, route{r+1}), 1); %#ok<AGROW>
        pw(end+1) = 1; %#ok<AGROW>
    end
end
physicalGraph = graph(ps, pt, pw, stations);

net = struct();
net.G = G;
net.stations = stations(:);
net.lineNames = lineNames(:);
net.routes = routes(:);
net.defaultHeadways = defaultHeadways(:);
net.minHeadways = minHeadways(:);
net.maxHeadways = maxHeadways(:);
net.stateStation = stateStation(:);
net.stateLine = stateLine(:);
net.stateName = stateName(:);
net.edgeType = edgeType(:);
net.edgeLine = edgeLine(:);
net.edgeStationA = edgeStationA(:);
net.edgeStationB = edgeStationB(:);
net.physicalGraph = physicalGraph;
net.stationIndexByRoute = stationIndexByRoute;
end

function [s,t,w,edgeType,edgeLine,edgeStationA,edgeStationB] = addEdge( ...
    s,t,w,edgeType,edgeLine,edgeStationA,edgeStationB,a,b,weight,type,line,stationA,stationB)
s(end+1,1) = a;
t(end+1,1) = b;
w(end+1,1) = weight;
edgeType{end+1,1} = type;
edgeLine(end+1,1) = line;
edgeStationA{end+1,1} = stationA;
edgeStationB{end+1,1} = stationB;
end

function [edgeTypeOut, edgeLineOut, edgeStationAOut, edgeStationBOut] = alignEdgeMetadata( ...
    G, s, t, edgeType, edgeLine, edgeStationA, edgeStationB)
% MATLAB graph can reorder edges. Keep metadata aligned with G.Edges.
edgeTypeOut = cell(numedges(G), 1);
edgeLineOut = zeros(numedges(G), 1);
edgeStationAOut = cell(numedges(G), 1);
edgeStationBOut = cell(numedges(G), 1);
used = false(numel(s), 1);

for e = 1:numedges(G)
    ends = G.Edges.EndNodes(e, :);
    if iscell(ends)
        a = findnode(G, ends{1});
        b = findnode(G, ends{2});
    else
        a = ends(1);
        b = ends(2);
    end
    idx = find(~used & ((s == a & t == b) | (s == b & t == a)), 1);
    if isempty(idx)
        error('Could not align edge metadata for graph edge %d.', e);
    end
    edgeTypeOut{e,1} = edgeType{idx};
    edgeLineOut(e,1) = edgeLine(idx);
    edgeStationAOut{e,1} = edgeStationA{idx};
    edgeStationBOut{e,1} = edgeStationB{idx};
    used(idx) = true;
end
end

function segmentTime = estimateSegmentTime(stationA, stationB)
% A compact deterministic rule: ordinary sections 2.2-3.4 min, airport/suburban
% sections slightly longer. This keeps the synthetic example reproducible.
longStationWords = {'机场','迪士尼','临港','滴水湖','奉贤','青浦','朱家角','东方绿舟','嘉定','松江','金山','港城','远东大道'};
segmentTime = 2.6;
for i = 1:numel(longStationWords)
    if contains(stationA, longStationWords{i}) || contains(stationB, longStationWords{i})
        segmentTime = 3.8;
        return;
    end
end
if contains(stationA, '虹桥') || contains(stationB, '虹桥')
    segmentTime = 3.2;
end
end
