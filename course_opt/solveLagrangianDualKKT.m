function res = solveLagrangianDualKKT(prob, innerMethod)
%SOLVELAGRANGIANDUALKKT Chapter 7 Lagrangian Dual Decomposition + KKT solver.
% Solves the strictly convex resource-constrained frequency problem:
%     min_f   Phi(f) = sum_{i=1}^m phi_i(f_i)
%     s.t.    f0_i <= f_i <= fMax_i,   i = 1,...,m
%             sum_{i=1}^m (f_i - f0_i) <= B.
%
% Dualizes the coupling budget constraint with multiplier lam >= 0:
%     L(f, lam) = sum_i [ phi_i(f_i) + lam * (f_i - f0_i) ] - lam * B.
% The dual function d(lam) = min_{f0 <= f <= fMax} L(f, lam) decomposes into
% m independent 1D strictly convex problems, each solved via:
%   - 'newton' : Safeguarded Damped Newton (Ch.4 Sec 4.2 + Ch.3 Armijo)
%   - 'golden' : 0.618 Golden-Section Search (Ch.3 Sec 3.2)
%   - 'quad3'  : Three-Point Quadratic Interpolation (Ch.3 Sec 3.3)
%
% Outer dual problem max_{lam >= 0} d(lam) is solved to machine precision
% by monotonic bisection on S(lam) = sum(f*(lam) - f0) - B = 0, certifying
% KKT conditions (Ch.7 Theorem 7.1.10) and Strong Duality Gap = v(P) - v(D).

if nargin < 2 || isempty(innerMethod)
    innerMethod = 'newton';
end

tStart = tic;
m = prob.m;
f0 = prob.f0;
fMax = prob.fMax;
B = prob.B;

totalInnerEvals = 0;
outerIters = 0;
dualTrace = struct('lam', [], 'dualVal', [], 'primalVal', [], 'budgetViolation', []);

% Step 1: Check unconstrained-budget case lam = 0
[fZero, dZero, e0] = solveDecomposedGivenLam(prob, 0.0, innerMethod);
totalInnerEvals = totalInnerEvals + e0;
pZero = prob.evalObj(fZero);
violZero = sum(fZero - f0) - B;

dualTrace.lam(end+1,1) = 0.0;
dualTrace.dualVal(end+1,1) = dZero;
dualTrace.primalVal(end+1,1) = pZero;
dualTrace.budgetViolation(end+1,1) = violZero;

if violZero <= 1e-11
    lamStar = 0.0;
    fStar = fZero;
    dStar = dZero;
    pStar = pZero;
else
    % Step 2: Bracket lam > 0 such that sum(f*(lam) - f0) <= B
    lamLo = 0.0;
    lamHi = max(1.0, prob.eta);
    [fHi, ~, eHi] = solveDecomposedGivenLam(prob, lamHi, innerMethod);
    totalInnerEvals = totalInnerEvals + eHi;
    while sum(fHi - f0) > B
        lamLo = lamHi;
        lamHi = 2.0 * lamHi;
        [fHi, ~, eHi] = solveDecomposedGivenLam(prob, lamHi, innerMethod);
        totalInnerEvals = totalInnerEvals + eHi;
        if lamHi > 1e12
            break;
        end
    end

    % Step 3: Monotonic bisection on S(lam) = sum(f*(lam) - f0) - B
    for k = 1:90
        outerIters = k;
        lamMid = 0.5 * (lamLo + lamHi);
        [fMid, dMid, eMid] = solveDecomposedGivenLam(prob, lamMid, innerMethod);
        totalInnerEvals = totalInnerEvals + eMid;
        viol = sum(fMid - f0) - B;

        % Project fMid onto X to obtain primal-feasible upper bound
        fFeas = projectOntoResourcePolytope(fMid, f0, fMax, B);
        pMid = prob.evalObj(fFeas);

        dualTrace.lam(end+1,1) = lamMid;
        dualTrace.dualVal(end+1,1) = dMid;
        dualTrace.primalVal(end+1,1) = pMid;
        dualTrace.budgetViolation(end+1,1) = viol;

        if abs(viol) <= 1e-11 || (lamHi - lamLo) <= 1e-12 * (1 + lamMid)
            lamLo = lamMid;
            lamHi = lamMid;
            break;
        elseif viol > 0
            lamLo = lamMid;
        else
            lamHi = lamMid;
        end
    end

    lamStar = 0.5 * (lamLo + lamHi);
    [fStar, dStar, eEnd] = solveDecomposedGivenLam(prob, lamStar, innerMethod);
    totalInnerEvals = totalInnerEvals + eEnd;
    fStar = projectOntoResourcePolytope(fStar, f0, fMax, B);
    pStar = prob.evalObj(fStar);
end

% Step 4: Recover box multipliers muLower >= 0, muUpper >= 0 & certify KKT
[~, gradStar, HStar] = prob.evalObj(fStar);
gEff = gradStar + lamStar;
muLower = max(0, gEff);   % active when fStar == f0 (gEff > 0)
muUpper = max(0, -gEff);  % active when fStar == fMax (gEff < 0)

stationarityRes = norm(gradStar + lamStar - muLower + muUpper, inf);
primalViol = max([0; f0 - fStar; fStar - fMax; sum(fStar - f0) - B]);
dualViol = max([0; -lamStar; -muLower; -muUpper]);
compSlackBudget = abs(lamStar * (sum(fStar - f0) - B));
compSlackBox = max([abs(muLower .* (f0 - fStar)); abs(muUpper .* (fStar - fMax))]);
compSlackRes = max(compSlackBudget, compSlackBox);
dualityGap = pStar - dStar;
relGap = abs(dualityGap) / max(1.0, abs(pStar));

res = struct();
res.name = sprintf('Lagrangian Dual + KKT (%s, Ch.7)', innerMethod);
res.innerMethod = innerMethod;
res.fStar = fStar;
res.hStar = 60 ./ fStar;
res.extraTrips = fStar - f0;
res.totalExtraTrips = sum(fStar - f0);
res.lamStar = lamStar;
res.muLower = muLower;
res.muUpper = muUpper;
res.primalVal = pStar;
res.dualVal = dStar;
res.dualityGap = dualityGap;
res.relDualityGap = relGap;
res.kkt = struct( ...
    'stationarity', stationarityRes, ...
    'primalViolation', primalViol, ...
    'dualViolation', dualViol, ...
    'complementarySlackness', compSlackRes, ...
    'minHessianEig', min(diag(HStar)));
res.outerIters = outerIters;
res.innerEvals = totalInnerEvals;
res.elapsedMs = toc(tStart) * 1000;
res.dualTrace = dualTrace;
end

function [fSol, dualVal, evals] = solveDecomposedGivenLam(prob, lam, innerMethod)
m = prob.m;
fSol = zeros(m, 1);
dualVal = -lam * prob.B;
evals = 0;

for i = 1:m
    lo = prob.f0(i);
    hi = prob.fMax(i);
    if hi <= lo + 1e-12
        fi = lo;
        vi = prob.evalLine(i, fi);
        evals = evals + 1;
    else
        switch lower(innerMethod)
            case 'newton'
                [fi, vi, ei] = solveLine1DNewton(prob, i, lam, lo, hi);
            case 'golden'
                phi = @(x) lineLagrangianVal(prob, i, x, lam);
                out = lineSearchCh3('golden', phi, lo, hi, 1e-11, 200);
                fi = out.x; vi = out.fval; ei = out.evals;
            case 'quad3'
                phi = @(x) lineLagrangianVal(prob, i, x, lam);
                out = lineSearchCh3('quad3', phi, lo, hi, 1e-11, 150);
                fi = out.x; vi = out.fval; ei = out.evals;
            otherwise
                error('Unknown innerMethod: %s', innerMethod);
        end
        evals = evals + ei;
    end
    fSol(i) = fi;
    dualVal = dualVal + vi;
end
end

function val = lineLagrangianVal(prob, i, x, lam)
v = prob.evalLine(i, x);
val = v + lam * (x - prob.f0(i));
end

function [fi, lVal, evals] = solveLine1DNewton(prob, i, lam, lo, hi)
% Safeguarded 1D Newton-Bisection solving phi_i'(f) + lam = 0 on [lo, hi].
[vLo, gLo] = prob.evalLine(i, lo);
evals = 1;
if gLo + lam >= 0
    fi = lo;
    lVal = vLo + lam * (fi - prob.f0(i));
    return;
end
[vHi, gHi] = prob.evalLine(i, hi);
evals = evals + 1;
if gHi + lam <= 0
    fi = hi;
    lVal = vHi + lam * (fi - prob.f0(i));
    return;
end

a = lo;
b = hi;
x = 0.5 * (a + b);
for k = 1:40
    [vx, gx, hx] = prob.evalLine(i, x);
    evals = evals + 1;
    r = gx + lam;
    if abs(r) <= 1e-12 || (b - a) <= 1e-13
        break;
    end
    if r < 0
        a = x;
    else
        b = x;
    end
    xNew = x - r / max(hx, 1e-12);
    if xNew > a && xNew < b
        x = xNew;
    else
        x = 0.5 * (a + b);
    end
end
fi = x;
lVal = vx + lam * (fi - prob.f0(i));
end
