function bench = solveCourseBenchmarkCh4(prob, dualRef)
%SOLVECOURSEBENCHMARKCH4 Head-to-head benchmark of Ch.3, Ch.4 & Ch.7 solvers.
% Evaluates 5 course algorithms on the exact same strictly convex smooth
% frequency problem:
%   1. Steepest Descent + Strong Wolfe Line Search (Ch.3.5 + Ch.4.1)
%   2. Restarted FR-CG + Strong Wolfe Line Search (Ch.4.3 Algorithm 4.3.10)
%   3. BFGS Quasi-Newton + Strong Wolfe Line Search (Ch.4.4 Algorithm 4.4.2)
%   4. Trust-Region Dog-leg Method (Ch.3.7 Algorithm 3.7.1 + Ch.4.2)
%   5. Lagrangian Dual Decomposition + KKT (Ch.7.1-7.2, exact reference)
%
% Produces TWO complementary benchmarks:
%   (A) Pure Unconstrained Smooth Subproblem Convergence (single ALM subproblem
%       at optimal multipliers so all Ch.4 methods exhibit textbook-clean
%       convergence curves: linear vs CG vs superlinear BFGS vs quadratic TR).
%   (B) Full End-to-End Constrained ALM Solve (starting from zero multipliers,
%       proving all 4 Ch.4 methods reach the exact same constrained global
%       optimum as Ch.7 Lagrangian Dual KKT!).

if nargin < 2 || isempty(dualRef)
    dualRef = solveLagrangianDualKKT(prob, 'newton');
end

% ---------- (A) Single Smooth Strictly Convex Unconstrained Subproblem ----------
% Fix multipliers at (lam*, muLower*, muUpper*) with moderate rho so the
% unconstrained minimizer is EXACTLY f* (by KKT saddle-point property, Ch.7 p.24-25!)
% and Hessian is coupled (Phi'' + rho*1*1^T) with realistic condition number.
rhoSingle = 25.0;
subFun = @(f) evalAugLag(f, prob, dualRef.lamStar, dualRef.muLower, dualRef.muUpper, rhoSingle);
fStart = prob.f0 + min(prob.fMax - prob.f0, 0.25 * prob.B / max(1, prob.m));
fOptVal = subFun(dualRef.fStar);

single = struct();
single.fStar = dualRef.fStar;
single.fOptVal = fOptVal;
single.steepest = runSteepestDescent(subFun, fStart, 1e-8, 300);
single.frcg     = runRestartedFRCG(subFun, fStart, 1e-8, 300);
single.bfgs     = runBFGS(subFun, fStart, 1e-8, 200);
single.dogleg   = runTrustRegionDogleg(subFun, fStart, 1e-8, 120);

% ---------- (B) Full End-to-End Constrained ALM Solve (zero initial multipliers) ----------
alm = struct();
alm.steepest = runFullALM(prob, 'steepest', dualRef);
alm.frcg     = runFullALM(prob, 'frcg', dualRef);
alm.bfgs     = runFullALM(prob, 'bfgs', dualRef);
alm.dogleg   = runFullALM(prob, 'dogleg', dualRef);
alm.dualNewton = dualRef;
alm.dualGolden = solveLagrangianDualKKT(prob, 'golden');
alm.dualQuad3  = solveLagrangianDualKKT(prob, 'quad3');

bench = struct();
bench.m = prob.m;
bench.single = single;
bench.alm = alm;
end

function [val, grad, H] = evalAugLag(f, prob, lam, muLo, muHi, rho)
% Augmented Lagrangian for:
%   gB(f)   = sum(f - f0) - B <= 0      (multiplier lam)
%   gLo(f)  = f0 - f <= 0               (multiplier muLo)
%   gHi(f)  = f - fMax <= 0             (multiplier muHi)
f = f(:);
m = prob.m;
if nargout >= 3
    [val, grad, H] = prob.evalObj(f);
else
    [val, grad] = prob.evalObj(f);
end

% Budget coupling constraint
gB = sum(f - prob.f0) - prob.B;
tB = lam + rho * gB;
if tB > 0
    val = val + (tB^2 - lam^2) / (2 * rho);
    grad = grad + tB * ones(m, 1);
    if nargout >= 3
        H = H + rho * ones(m, m);
    end
else
    val = val - (lam^2) / (2 * rho);
end

% Box lower & upper constraints
gLo = prob.f0 - f;
tLo = muLo + rho * gLo;
actLo = tLo > 0;
val = val + sum((max(0, tLo).^2 - muLo.^2) / (2 * rho));
grad(actLo) = grad(actLo) - tLo(actLo);

gHi = f - prob.fMax;
tHi = muHi + rho * gHi;
actHi = tHi > 0;
val = val + sum((max(0, tHi).^2 - muHi.^2) / (2 * rho));
grad(actHi) = grad(actHi) + tHi(actHi);

if nargout >= 3
    H = H + diag(rho * (double(actLo) + double(actHi)));
end
end

function out = runFullALM(prob, innerSolver, dualRef)
tStart = tic;
m = prob.m;
f = prob.f0 + min(prob.fMax - prob.f0, 0.25 * prob.B / max(1, m));
lam = 0.0;
muLo = zeros(m, 1);
muHi = zeros(m, 1);
rho = 10.0;

totalInnerIters = 0;
totalEvals = 0;
outerHist = struct('obj', [], 'viol', [], 'lam', []);

for outer = 1:18
    subFun = @(x) evalAugLag(x, prob, lam, muLo, muHi, rho);
    subTol = max(1e-8, 1e-2 / (3^outer));
    switch innerSolver
        case 'steepest'
            r = runSteepestDescent(subFun, f, subTol, 120);
        case 'frcg'
            r = runRestartedFRCG(subFun, f, subTol, 100);
        case 'bfgs'
            r = runBFGS(subFun, f, subTol, 80);
        case 'dogleg'
            r = runTrustRegionDogleg(subFun, f, subTol, 40);
    end
    f = r.x;
    totalInnerIters = totalInnerIters + r.iterations;
    totalEvals = totalEvals + r.evals;

    % Dual multiplier updates
    gB = sum(f - prob.f0) - prob.B;
    gLo = prob.f0 - f;
    gHi = f - prob.fMax;
    lam = max(0, lam + rho * gB);
    muLo = max(0, muLo + rho * gLo);
    muHi = max(0, muHi + rho * gHi);

    viol = max([0; gB; gLo; gHi]);
    outerHist.obj(end+1,1) = prob.evalObj(f);
    outerHist.viol(end+1,1) = viol;
    outerHist.lam(end+1,1) = lam;

    if viol <= 1e-8 && r.gradNorm <= 1e-6
        break;
    end
    if viol > 1e-4
        rho = min(1e6, 3.0 * rho);
    end
end

fProj = projectOntoResourcePolytope(f, prob.f0, prob.fMax, prob.B);
pVal = prob.evalObj(fProj);
[~, gradF] = prob.evalObj(fProj);
kktStat = norm(gradF + lam - muLo + muHi, inf);
relErrVsDual = abs(pVal - dualRef.primalVal) / max(1.0, abs(dualRef.primalVal));
fErrVsDual = norm(fProj - dualRef.fStar, inf);

out = struct();
out.name = sprintf('ALM + %s', upper(innerSolver));
out.fStar = fProj;
out.hStar = 60 ./ fProj;
out.lamStar = lam;
out.primalVal = pVal;
out.relErrVsDual = relErrVsDual;
out.fInfErrVsDual = fErrVsDual;
out.kktStationarity = kktStat;
out.primalViolation = max([0; sum(f - prob.f0) - prob.B; prob.f0 - f; f - prob.fMax]);
out.outerIters = outer;
out.totalInnerIters = totalInnerIters;
out.totalEvals = totalEvals;
out.elapsedMs = toc(tStart) * 1000;
out.outerHist = outerHist;
end

function res = runSteepestDescent(fgFun, x0, tol, maxIter)
% Chapter 4.1 Steepest Descent with Strong Wolfe Line Search.
tStart = tic;
x = x0(:);
[f, g] = fgFun(x);
evals = 1;
objHist = zeros(maxIter + 1, 1);
gradHist = zeros(maxIter + 1, 1);
objHist(1) = f;
gradHist(1) = norm(g);

iter = 0;
for k = 1:maxIter
    if norm(g) <= tol
        break;
    end
    iter = k;
    d = -g;
    % Adaptive initial step alpha0 scaled to avoid huge initial overshoot
    alpha0 = min(1.0, 2.0 / max(1.0, norm(g)));
    ls = lineSearchCh3('wolfe', fgFun, x, d, f, g, alpha0, 1e-4, 0.4);
    x = x + ls.alpha * d;
    f = ls.fval;
    g = ls.grad;
    evals = evals + ls.evals;
    objHist(k + 1) = f;
    gradHist(k + 1) = norm(g);
    if ls.alpha * norm(d) <= 1e-13 * (1 + norm(x))
        break;
    end
end

res = struct('name', 'Steepest Descent (Ch.4.1)', 'x', x, 'fval', f, ...
    'gradNorm', norm(g), 'iterations', iter, 'evals', evals, ...
    'elapsedMs', toc(tStart) * 1000, ...
    'objHist', objHist(1:iter + 1), 'gradHist', gradHist(1:iter + 1));
end

function res = runRestartedFRCG(fgFun, x0, tol, maxIter)
% Chapter 4.3 Algorithm 4.3.10: Restarted Fletcher-Reeves Conjugate Gradient
% with Strong Wolfe Line Search (sigma < 0.5 guarantees descent, Ch.4 p.44).
tStart = tic;
x = x0(:);
n = numel(x);
[f, g] = fgFun(x);
d = -g;
evals = 1;
objHist = zeros(maxIter + 1, 1);
gradHist = zeros(maxIter + 1, 1);
objHist(1) = f;
gradHist(1) = norm(g);

iter = 0;
sinceRestart = 0;
for k = 1:maxIter
    if norm(g) <= tol
        break;
    end
    iter = k;
    if g' * d >= -1e-12 * norm(g) * norm(d)
        d = -g;
        sinceRestart = 0;
    end
    alpha0 = min(1.0, 2.0 / max(1.0, norm(d)));
    ls = lineSearchCh3('wolfe', fgFun, x, d, f, g, alpha0, 1e-4, 0.3);
    xNext = x + ls.alpha * d;
    fNext = ls.fval;
    gNext = ls.grad;
    evals = evals + ls.evals;

    sinceRestart = sinceRestart + 1;
    % Powell orthogonality restart + n-step periodic restart (Ch.4 Alg 4.3.10)
    if sinceRestart >= max(n, 3) || abs(gNext' * g) >= 0.2 * (gNext' * gNext)
        dNext = -gNext;
        sinceRestart = 0;
    else
        betaFR = (gNext' * gNext) / max(1e-30, g' * g);
        dNext = -gNext + betaFR * d;
        if gNext' * dNext >= 0
            dNext = -gNext;
            sinceRestart = 0;
        end
    end

    stepLen = norm(xNext - x);
    x = xNext; f = fNext; g = gNext; d = dNext;
    objHist(k + 1) = f;
    gradHist(k + 1) = norm(g);
    if stepLen <= 1e-13 * (1 + norm(x))
        break;
    end
end

res = struct('name', 'Restarted FR-CG (Ch.4.3)', 'x', x, 'fval', f, ...
    'gradNorm', norm(g), 'iterations', iter, 'evals', evals, ...
    'elapsedMs', toc(tStart) * 1000, ...
    'objHist', objHist(1:iter + 1), 'gradHist', gradHist(1:iter + 1));
end

function res = runBFGS(fgFun, x0, tol, maxIter)
% Chapter 4.4 Algorithm 4.4.2: BFGS Quasi-Newton with Strong Wolfe Line Search.
tStart = tic;
x = x0(:);
n = numel(x);
[f, g] = fgFun(x);
H = eye(n);
evals = 1;
objHist = zeros(maxIter + 1, 1);
gradHist = zeros(maxIter + 1, 1);
objHist(1) = f;
gradHist(1) = norm(g);

iter = 0;
for k = 1:maxIter
    if norm(g) <= tol
        break;
    end
    iter = k;
    d = -H * g;
    if g' * d >= 0
        H = eye(n);
        d = -g;
    end
    alpha0 = 1.0;
    if k == 1
        alpha0 = min(1.0, 2.0 / max(1.0, norm(d)));
    end
    ls = lineSearchCh3('wolfe', fgFun, x, d, f, g, alpha0, 1e-4, 0.9);
    s = ls.alpha * d;
    xNext = x + s;
    fNext = ls.fval;
    gNext = ls.grad;
    evals = evals + ls.evals;

    y = gNext - g;
    sy = s' * y;
    if sy > 1e-14 * norm(s) * norm(y)
        if k == 1
            H = (sy / (y' * y)) * eye(n);
        end
        rhoInv = 1.0 / sy;
        I = eye(n);
        V = I - rhoInv * (s * y');
        H = V * H * V' + rhoInv * (s * s'); % Ch.4 p.22 BFGS inverse update
        H = 0.5 * (H + H');
    end

    x = xNext; f = fNext; g = gNext;
    objHist(k + 1) = f;
    gradHist(k + 1) = norm(g);
    if norm(s) <= 1e-13 * (1 + norm(x))
        break;
    end
end

res = struct('name', 'BFGS Quasi-Newton (Ch.4.4)', 'x', x, 'fval', f, ...
    'gradNorm', norm(g), 'iterations', iter, 'evals', evals, ...
    'elapsedMs', toc(tStart) * 1000, ...
    'objHist', objHist(1:iter + 1), 'gradHist', gradHist(1:iter + 1));
end

function res = runTrustRegionDogleg(fghFun, x0, tol, maxIter)
% Chapter 3.7 Algorithm 3.7.1: Trust-Region Method with Dog-leg subproblem (p.33-35).
tStart = tic;
x = x0(:);
n = numel(x);
[f, g, B] = fghFun(x);
evals = 1;

Delta = 2.0;
DeltaMax = 50.0;
eta1 = 0.25;
eta2 = 0.75;
gamma1 = 0.25;
gamma2 = 2.0;

objHist = zeros(maxIter + 1, 1);
gradHist = zeros(maxIter + 1, 1);
deltaHist = zeros(maxIter + 1, 1);
objHist(1) = f;
gradHist(1) = norm(g);
deltaHist(1) = Delta;

iter = 0;
for k = 1:maxIter
    if norm(g) <= tol
        break;
    end
    iter = k;

    % Ensure positive definiteness of B (L-M regularization if needed, Ch.4 p.17)
    Breg = 0.5 * (B + B');
    minEig = min(eig(Breg));
    if minEig <= 1e-8
        Breg = Breg + (1e-6 - minEig) * eye(n);
    end

    % Dog-leg step (Ch.3 p.35): Cauchy point sC and Newton point sN
    gBg = g' * (Breg * g);
    sC = -((g' * g) / max(gBg, 1e-18)) * g;
    sN = -Breg \ g;

    if norm(sC) >= Delta
        s = -(Delta / norm(g)) * g;
    elseif norm(sN) <= Delta
        s = sN;
    else
        % Solve ||sC + tau*(sN - sC)||^2 = Delta^2 for tau in [0, 1]
        u = sN - sC;
        qa = u' * u;
        qb = 2 * (sC' * u);
        qc = (sC' * sC) - Delta^2;
        disc = max(0, qb^2 - 4 * qa * qc);
        tau = (-qb + sqrt(disc)) / (2 * qa);
        tau = min(1.0, max(0.0, tau));
        s = sC + tau * u;
    end

    pred = -(g' * s + 0.5 * (s' * (Breg * s)));
    xTry = x + s;
    [fTry, gTry, BTry] = fghFun(xTry);
    evals = evals + 1;
    ared = f - fTry;

    if pred > 0 && isfinite(fTry)
        r = ared / pred;
    else
        r = -inf;
    end

    if r >= eta1
        x = xTry; f = fTry; g = gTry; B = BTry;
    end

    if r <= eta1
        Delta = gamma1 * Delta;
    elseif r >= eta2 && abs(norm(s) - Delta) <= 1e-8 * Delta
        Delta = min(gamma2 * Delta, DeltaMax);
    end

    objHist(k + 1) = f;
    gradHist(k + 1) = norm(g);
    deltaHist(k + 1) = Delta;

    if Delta <= 1e-13
        break;
    end
end

res = struct('name', 'Trust-Region Dog-leg (Ch.3.7)', 'x', x, 'fval', f, ...
    'gradNorm', norm(g), 'iterations', iter, 'evals', evals, ...
    'elapsedMs', toc(tStart) * 1000, ...
    'objHist', objHist(1:iter + 1), 'gradHist', gradHist(1:iter + 1), ...
    'deltaHist', deltaHist(1:iter + 1));
end
