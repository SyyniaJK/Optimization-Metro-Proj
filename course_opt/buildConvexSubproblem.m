function prob = buildConvexSubproblem(net, assignment, baseHeadways, baselineTimes, controlledIdx, params, smoothTau)
%BUILDCONVEXSUBPROBLEM Construct strictly convex smooth frequency problem.
% Transforms decision variables from headways h_l (min) to service
% frequencies f_l = 60 / h_l (trains/hour), making the feasible set a
% compact convex polyhedron (Ch.1 Sec 1.2.1):
%     X = { f : f_l^0 <= f_l <= f_l^max,  sum_{l in S} (f_l - f_l^0) <= B }.
%
% Given a fixed passenger assignment, extracts per-line waiting-time
% exposure W_l and boarding demand V_l and constructs the C^infinity
% strictly convex separable objective:
%     Phi(f) = sum_{l in S} phi_l(f_l)
% where
%     phi_l(f_l) = alpha * (60 * W_l / f_l)
%                + alpha * V_l^act * (60 / f_l) * sigma_tau(V_l/(C*f_l) - 1)
%                + q_w * C * sigma_tau_e(V_l/C - f_l)
%                + eta * (f_l - f_l^0)
% with smooth convex Softplus hinge sigma_tau(z) = tau * log(1 + exp(z/tau)).
%
% Analytical proof (Ch.1 Theorem 1.2.19):
% Every term has strictly positive second derivative wrt f_l > 0, so
% Hessian(Phi) = diag(phi_l''(f_l)) is strictly positive definite on X.

if nargin < 7 || isempty(smoothTau)
    smoothTau = 0.05;
end

controlledIdx = unique(controlledIdx(:)', 'stable');
numLines = numel(net.lineNames);
m = numel(controlledIdx);

% Current metrics at baseHeadways (or current assignment) to identify active delay ODs
% Note: compute active wait & boarding exposures directly from assignment rows.
W_all = zeros(numLines, 1);
W_act = zeros(numLines, 1);
V_all = zeros(numLines, 1);
V_act = zeros(numLines, 1);

for p = 1:height(assignment)
    if ~assignment.hasPath(p)
        continue;
    end
    vol = assignment.volume(p);
    pathNodes = assignment.pathNodes{p};
    pathEdges = assignment.pathEdges{p};
    usedLines = assignment.boardLines{p};

    % Check whether this OD path incurs positive delay relative to baselineTimes
    odIdx = assignment.odIndex(p);
    baseT = baselineTimes(odIdx);
    isDelayed = isinf(baseT) || (assignment.generalizedTime(p) >= baseT - 1e-6);

    % Boarding load per line
    for i = 1:numel(usedLines)
        l = usedLines(i);
        V_all(l) = V_all(l) + vol;
        if isDelayed
            V_act(l) = V_act(l) + vol;
        end
    end

    % Origin waiting weight: 0.5 * h_originLine (assignPassengers.m line 247)
    if ~isempty(pathNodes)
        origLine = net.stateLine(pathNodes(1));
        if origLine > 0
            W_all(origLine) = W_all(origLine) + 0.5 * vol;
            if isDelayed
                W_act(origLine) = W_act(origLine) + 0.5 * vol;
            end
        end
    end

    % Transfer waiting weight: 0.25 * (h_lineA + h_lineB) (assignPassengers.m line 229)
    for i = 1:numel(pathEdges)
        e = pathEdges(i);
        if e > 0 && strcmp(net.edgeType{e}, 'transfer')
            ends = net.G.Edges.EndNodes(e, :);
            if iscell(ends)
                a = findnode(net.G, ends{1});
                b = findnode(net.G, ends{2});
            else
                a = ends(1);
                b = ends(2);
            end
            la = net.stateLine(a);
            lb = net.stateLine(b);
            if la > 0 && lb > 0
                W_all(la) = W_all(la) + 0.25 * vol;
                W_all(lb) = W_all(lb) + 0.25 * vol;
                if isDelayed
                    W_act(la) = W_act(la) + 0.25 * vol;
                    W_act(lb) = W_act(lb) + 0.25 * vol;
                end
            end
        end
    end
end

% Blend active exposure with a small floor of total exposure so unused/undelayed
% lines still remain strictly convex (W_eff > 0) for Newton/BFGS well-conditioning.
W_eff = W_act + 0.05 * (W_all - W_act) + 1e-2;
V_eff = V_act + 0.05 * (V_all - V_act);

f0_all = 60 ./ baseHeadways(:);
f0 = f0_all(controlledIdx);
minSafeH = getParam(params, 'minSafeHeadway', 1.5);
fMax = repmat(60 / minSafeH, m, 1);
fMax = max(fMax, f0); % ensure non-empty interval

B = getParam(params, 'maxExtraTripsPerHour', 20);
alpha = getParam(params, 'alpha', 1.0);
beta = getParam(params, 'beta', 3.0);
qWeight = beta * getParam(params, 'queuePenaltyWeight', 0.35);
eta = getParam(params, 'eta', 50.0);
C_train = getParam(params, 'trainCapacity', 850);
tauE = max(0.25, 0.05 * mean(f0)); % frequency-scale smoothing for excess load

prob = struct();
prob.controlledIdx = controlledIdx;
prob.lineNames = net.lineNames(controlledIdx);
prob.m = m;
prob.f0 = f0;
prob.fMax = fMax;
prob.B = B;
prob.alpha = alpha;
prob.qWeight = qWeight;
prob.eta = eta;
prob.C_train = C_train;
prob.tau = smoothTau;
prob.tauE = tauE;
prob.W_all = W_all(controlledIdx);
prob.W_act = W_act(controlledIdx);
prob.W_eff = W_eff(controlledIdx);
prob.V_all = V_all(controlledIdx);
prob.V_act = V_act(controlledIdx);
prob.V_eff = V_eff(controlledIdx);

% Bind evaluation handles
prob.evalLine = @(lPos, fl) evalSingleLine(lPos, fl, prob);
prob.evalObj = @(f) evalTotalObjective(f, prob);

% Verify Ch.1 Theorem 1.2.19 strict convexity at lower, mid, and upper feasible points
fMid = f0 + min(fMax - f0, B / max(1, m));
[~, ~, H0] = evalTotalObjective(f0, prob);
[~, ~, Hm] = evalTotalObjective(fMid, prob);
[~, ~, Hu] = evalTotalObjective(fMax, prob);
prob.convexityCheck = struct( ...
    'minEigAtLower', min(diag(H0)), ...
    'minEigAtMid',   min(diag(Hm)), ...
    'minEigAtUpper', min(diag(Hu)), ...
    'isStrictlyConvex', all([diag(H0); diag(Hm); diag(Hu)] > 0), ...
    'slaterSatisfied', (B > 0) && any(fMax > f0));
end

function [val, grad, hess] = evalSingleLine(i, fl, prob)
% Exact value, 1st derivative, and 2nd derivative of phi_i(fl).
% Guarantees fl > 0 via safe lower clamp for line-search trial steps.
f = max(fl, 1e-4);
W = prob.W_eff(i);
V = prob.V_all(i);
Va = prob.V_eff(i);
C = prob.C_train;
tau = prob.tau;
tauE = prob.tauE;
a = prob.alpha;
qw = prob.qWeight;
eta = prob.eta;
f0 = prob.f0(i);

% Term 1: Waiting time a * 60 * W / f
t1 = a * 60 * W / f;
g1 = -a * 60 * W / (f^2);
h1 = 2 * a * 60 * W / (f^3);

% Term 2: Smooth queue delay a * 60 * Va * (1/f) * sigma_tau(c/f - 1), c = V/C
c = V / C;
z = (c / f - 1) / tau;
sig = tau * (max(z, 0) + log1p(exp(-abs(z))));
sp = 1 / (1 + exp(-z));        % d(sigma)/du in (0,1)
spp = sp * (1 - sp) / tau;     % d^2(sigma)/du^2 >= 0

k2 = a * 60 * Va;
t2 = k2 * (sig / f);
g2 = -k2 * (sig / (f^2) + c * sp / (f^3));
h2 = k2 * (2 * sig / (f^3) + 4 * c * sp / (f^4) + (c^2) * spp / (f^5));

% Term 3: Smooth line excess penalty qw * C * sigma_tauE(c - f)
ze = (c - f) / tauE;
sige = tauE * (max(ze, 0) + log1p(exp(-abs(ze))));
spe = 1 / (1 + exp(-ze));
sppe = spe * (1 - spe) / tauE;

k3 = qw * C;
t3 = k3 * sige;
g3 = -k3 * spe;
h3 = k3 * sppe;

% Term 4: Linear dispatch cost eta * (f - f0)
t4 = eta * (f - f0);
g4 = eta;
h4 = 0;

val = t1 + t2 + t3 + t4;
grad = g1 + g2 + g3 + g4;
hess = h1 + h2 + h3 + h4;
end

function [val, grad, H] = evalTotalObjective(f, prob)
f = f(:);
m = prob.m;
val = 0;
grad = zeros(m, 1);
hDiag = zeros(m, 1);
for i = 1:m
    [vi, gi, hi] = evalSingleLine(i, f(i), prob);
    val = val + vi;
    grad(i) = gi;
    hDiag(i) = hi;
end
if nargout >= 3
    H = diag(hDiag);
end
end

function value = getParam(params, name, defaultValue)
if isfield(params, name)
    value = params.(name);
else
    value = defaultValue;
end
end
