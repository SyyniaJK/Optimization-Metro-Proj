function cal = fitSmoothCongestionCh5()
%FITSMOOTHCONGESTIONCH5 Chapter 5 Nonlinear Least-Squares calibration.
% Calibrates a smooth convex BPR-type crowding delay function:
%     f_hat(rho; x) = x(1) * rho^x(2)
% and a shifted Softplus-hinge congestion surrogate:
%     s_hat(rho; x) = x(1) * log(1 + exp(x(2) * (rho - x(3))))
% to observed piecewise congestion delay samples using BOTH:
%   (1) Algorithm 5.3.3: Damped Gauss-Newton (Ch.5 p.11)
%   (2) Algorithm 5.4.2: Levenberg-Marquardt with trust-region ratio (Ch.5 p.16)
%
% Returns calibrated parameters, full iteration traces, Jacobian condition
% numbers, and residual norms for plotting and reporting.

% Construct dense calibration data over load ratios rho in [0.20, 2.00]
% combining sub-capacity pre-crowding friction and piecewise overload queue
% delay max(0, rho - 1) + 0.15 * max(0, rho - 0.70)^2.
rho = linspace(0.20, 2.00, 37)';
yTarget = max(0, rho - 1.0) + 0.15 * max(0, rho - 0.70).^2;

% ---------- Model A: Smooth Convex BPR y_hat(rho; x) = x1 * rho^x2 ----------
% Initial guess deliberately placed far from optimum to demonstrate convergence.
x0_bpr = [0.25; 2.0];
bprResFun = @(x) bprResidualAndJacobian(x, rho, yTarget);

gnBpr = runDampedGaussNewton(bprResFun, x0_bpr, 1e-10, 80);
lmBpr = runLevenbergMarquardt(bprResFun, x0_bpr, 1e-10, 80);

% ---------- Model B: Smooth Shifted Softplus Hinge a * tau * log(1 + exp((rho - c)/tau)) ----------
% With smoothing width tau = 0.08 fixed, (a, c) are well-conditioned and C^infinity strictly convex.
yHinge = max(0, rho - 1.0);
x0_sp = [0.60; 1.25];
spResFun = @(x) softplusResidualAndJacobian(x, rho, yHinge);

gnSp = runDampedGaussNewton(spResFun, x0_sp, 1e-10, 80);
lmSp = runLevenbergMarquardt(spResFun, x0_sp, 1e-10, 80);

cal = struct();
cal.rho = rho;
cal.yTargetBPR = yTarget;
cal.yTargetHinge = yHinge;
cal.bpr = struct('gn', gnBpr, 'lm', lmBpr, ...
    'yFitGN', gnBpr.x(1) * rho.^gnBpr.x(2), ...
    'yFitLM', lmBpr.x(1) * rho.^lmBpr.x(2));
cal.softplus = struct('gn', gnSp, 'lm', lmSp, ...
    'yFitGN', evalSoftplus(gnSp.x, rho), ...
    'yFitLM', evalSoftplus(lmSp.x, rho));
end

function [r, J] = bprResidualAndJacobian(x, rho, y)
a = x(1);
b = x(2);
p = rho.^b;
yhat = a * p;
r = yhat - y;
J = [p, a * p .* log(rho)];
end

function yhat = evalSoftplus(x, rho)
% Numerically stable evaluation of a * tau * log(1 + exp((rho - c) / tau)), tau = 0.08
tau = 0.08;
z = (rho - x(2)) / tau;
yhat = x(1) * tau * (max(z, 0) + log1p(exp(-abs(z))));
end

function [r, J] = softplusResidualAndJacobian(x, rho, y)
tau = 0.08;
a = x(1);
c = x(2);
z = (rho - c) / tau;
sp = tau * (max(z, 0) + log1p(exp(-abs(z))));
sig = 1 ./ (1 + exp(-z));
yhat = a * sp;
r = yhat - y;
J = [sp, -a * sig];
end

function res = runDampedGaussNewton(resFun, x0, tol, maxIter)
% Algorithm 5.3.3 (Ch.5 p.11): Damped Gauss-Newton with Armijo backtracking.
tStart = tic;
x = x0(:);
objHist = zeros(maxIter + 1, 1);
gradHist = zeros(maxIter + 1, 1);
condHist = zeros(maxIter + 1, 1);
stepHist = zeros(maxIter, 1);

[r, J] = resFun(x);
f = 0.5 * (r' * r);
g = J' * r;
objHist(1) = f;
gradHist(1) = norm(g);
condHist(1) = cond(J);

iter = 0;
converged = false;
for k = 1:maxIter
    if norm(g) <= tol
        converged = true;
        break;
    end
    iter = k;
    H = J' * J;
    % Safeguard only if nearly singular; record condition number.
    if rcond(H) < 1e-14
        d = -(H + 1e-10 * eye(numel(x))) \ g;
    else
        d = -H \ g;
    end
    if g' * d >= 0
        d = -g;
    end

    % Armijo backtracking line search (Ch.3 Algorithm 3.5.3)
    alpha = 1.0;
    rhoArmijo = 1e-4;
    betaArmijo = 0.5;
    slope = g' * d;
    while alpha > 1e-12
        xTry = x + alpha * d;
        [rTry, ~] = resFun(xTry);
        fTry = 0.5 * (rTry' * rTry);
        if isfinite(fTry) && fTry <= f + rhoArmijo * alpha * slope
            break;
        end
        alpha = betaArmijo * alpha;
    end

    xNext = x + alpha * d;
    stepNorm = norm(xNext - x);
    x = xNext;
    [r, J] = resFun(x);
    f = 0.5 * (r' * r);
    g = J' * r;

    objHist(k + 1) = f;
    gradHist(k + 1) = norm(g);
    condHist(k + 1) = cond(J);
    stepHist(k) = stepNorm;

    if norm(g) <= tol || stepNorm <= 1e-12 * (1 + norm(x))
        converged = true;
        break;
    end
end

res = struct();
res.name = 'Damped Gauss-Newton (Ch.5.3)';
res.x = x;
res.fval = f;
res.rmse = sqrt(2 * f / numel(r));
res.gradNorm = norm(g);
res.iterations = iter;
res.converged = converged;
res.elapsedMs = toc(tStart) * 1000;
res.objHist = objHist(1:iter + 1);
res.gradHist = gradHist(1:iter + 1);
res.condHist = condHist(1:iter + 1);
res.stepHist = stepHist(1:iter);
end

function res = runLevenbergMarquardt(resFun, x0, tol, maxIter)
% Algorithm 5.4.2 / L-M Method (Ch.5 p.16) with trust-region ratio rho_k.
tStart = tic;
x = x0(:);
mu = 1e-2;
eta1 = 0.25;
eta2 = 0.75;
gamma1 = 0.25;
gamma2 = 2.0;

objHist = zeros(maxIter + 1, 1);
gradHist = zeros(maxIter + 1, 1);
muHist = zeros(maxIter + 1, 1);
rhoHist = zeros(maxIter, 1);

[r, J] = resFun(x);
f = 0.5 * (r' * r);
g = J' * r;
objHist(1) = f;
gradHist(1) = norm(g);
muHist(1) = mu;

iter = 0;
converged = false;
n = numel(x);

for k = 1:maxIter
    if norm(g) <= tol
        converged = true;
        break;
    end
    iter = k;
    H = J' * J;

    accepted = false;
    rhoRatio = 0;
    for inner = 1:25
        d = -(H + mu * eye(n)) \ g;
        % Predicted reduction of quadratic model q(d) = 0.5 ||J d + r||^2
        rLin = r + J * d;
        pred = f - 0.5 * (rLin' * rLin);

        xTry = x + d;
        [rTry, JTry] = resFun(xTry);
        fTry = 0.5 * (rTry' * rTry);
        ared = f - fTry;

        if pred > 0 && isfinite(fTry)
            rhoRatio = ared / pred;
        else
            rhoRatio = -inf;
        end

        if rhoRatio < eta1
            mu = min(1e12, gamma2 * mu);
        else
            accepted = true;
            break;
        end
    end

    if accepted
        stepNorm = norm(d);
        x = xTry;
        r = rTry;
        J = JTry;
        f = fTry;
        g = J' * r;
        if rhoRatio > eta2
            mu = max(1e-12, gamma1 * mu);
        end
    else
        stepNorm = 0;
    end

    objHist(k + 1) = f;
    gradHist(k + 1) = norm(g);
    muHist(k + 1) = mu;
    rhoHist(k) = rhoRatio;

    if norm(g) <= tol || (accepted && stepNorm <= 1e-12 * (1 + norm(x)))
        converged = true;
        break;
    end
end

res = struct();
res.name = 'Levenberg-Marquardt (Ch.5.4)';
res.x = x;
res.fval = f;
res.rmse = sqrt(2 * f / numel(r));
res.gradNorm = norm(g);
res.iterations = iter;
res.converged = converged;
res.elapsedMs = toc(tStart) * 1000;
res.objHist = objHist(1:iter + 1);
res.gradHist = gradHist(1:iter + 1);
res.muHist = muHist(1:iter + 1);
res.rhoHist = rhoHist(1:iter);
end
