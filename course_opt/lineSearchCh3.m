function out = lineSearchCh3(method, varargin)
%LINESEARCHCH3 Chapter 3 exact and inexact 1D line search algorithms.
% Supports:
%   'golden'    : 0.618 Golden-Section Search on unimodal [a, b] (Ch.3 p.11)
%   'quad3'     : Three-Point Quadratic Interpolation (Ch.3 p.16-17)
%   'armijo'    : Armijo Backtracking Rule (Ch.3 Algorithm 3.5.3, p.24)
%   'wolfe'     : Strong Wolfe Inexact Line Search (Ch.3 p.23)

switch lower(method)
    case 'golden'
        out = goldenSection(varargin{:});
    case 'quad3'
        out = threePointQuad(varargin{:});
    case 'armijo'
        out = armijoBacktrack(varargin{:});
    case 'wolfe'
        out = strongWolfe(varargin{:});
    otherwise
        error('Unknown line search method: %s', method);
end
end

function out = goldenSection(phi, a, b, tol, maxIter)
% 0.618 Golden-Section Search (Ch.3 p.11).
if nargin < 4 || isempty(tol), tol = 1e-10; end
if nargin < 5 || isempty(maxIter), maxIter = 200; end

tau = (sqrt(5) - 1) / 2; % 0.618033988749895
lam = a + (1 - tau) * (b - a);
mu  = a + tau * (b - a);
fLam = phi(lam);
fMu  = phi(mu);
evals = 2;

for k = 1:maxIter
    if (b - a) <= tol
        break;
    end
    if fLam <= fMu
        b = mu;
        mu = lam;
        fMu = fLam;
        lam = a + (1 - tau) * (b - a);
        fLam = phi(lam);
    else
        a = lam;
        lam = mu;
        fLam = fMu;
        mu = a + tau * (b - a);
        fMu = phi(mu);
    end
    evals = evals + 1;
end

xStar = 0.5 * (a + b);
out = struct('x', xStar, 'fval', phi(xStar), 'evals', evals + 1, 'iters', k);
end

function out = threePointQuad(phi, a, b, tol, maxIter)
% Three-Point Quadratic Interpolation safeguarded with bisection (Ch.3 p.16-17).
if nargin < 4 || isempty(tol), tol = 1e-10; end
if nargin < 5 || isempty(maxIter), maxIter = 100; end

a1 = a;
a3 = b;
a2 = 0.5 * (a + b);
f1 = phi(a1);
f2 = phi(a2);
f3 = phi(a3);
evals = 3;

for k = 1:maxIter
    if (a3 - a1) <= tol
        break;
    end
    denom = (a1 - a2) * (a2 - a3) * (a3 - a1);
    numA = -((a2 - a3) * f1 + (a3 - a1) * f2 + (a1 - a2) * f3);
    numB =  ((a2^2 - a3^2) * f1 + (a3^2 - a1^2) * f2 + (a1^2 - a2^2) * f3);
    if abs(denom) > 1e-18 && abs(numA) > 1e-18
        qa = numA / denom;
        qb = numB / denom;
        abar = -qb / (2 * qa);
    else
        qa = -1;
        abar = NaN;
    end

    % Safeguard: require strictly convex parabola and interior trial point
    if ~(isfinite(abar) && qa > 0 && abar > a1 + 1e-6*(a3-a1) && abar < a3 - 1e-6*(a3-a1)) ...
            || abs(abar - a2) < 1e-12 * (a3 - a1)
        if (a3 - a2) > (a2 - a1)
            abar = a2 + 0.381966 * (a3 - a2);
        else
            abar = a2 - 0.381966 * (a2 - a1);
        end
    end

    fbar = phi(abar);
    evals = evals + 1;

    if abar > a2
        if fbar < f2
            a1 = a2; f1 = f2;
            a2 = abar; f2 = fbar;
        else
            a3 = abar; f3 = fbar;
        end
    else
        if fbar < f2
            a3 = a2; f3 = f2;
            a2 = abar; f2 = fbar;
        else
            a1 = abar; f1 = fbar;
        end
    end
end

out = struct('x', a2, 'fval', f2, 'evals', evals, 'iters', k);
end

function out = armijoBacktrack(fgFun, x, d, f0, g0, alpha0, rho, beta)
% Armijo Backtracking Line Search (Ch.3 Algorithm 3.5.3, p.24).
if nargin < 6 || isempty(alpha0), alpha0 = 1.0; end
if nargin < 7 || isempty(rho), rho = 1e-4; end
if nargin < 8 || isempty(beta), beta = 0.5; end

slope = g0' * d;
alpha = alpha0;
evals = 0;
fNew = f0;
gNew = g0;
for m = 0:40
    [fNew, gNew] = fgFun(x + alpha * d);
    evals = evals + 1;
    if isfinite(fNew) && fNew <= f0 + rho * alpha * slope
        break;
    end
    alpha = beta * alpha;
end
out = struct('alpha', alpha, 'fval', fNew, 'grad', gNew, 'evals', evals);
end

function out = strongWolfe(fgFun, x, d, f0, g0, alpha0, rho, sigma)
% Strong Wolfe Line Search with zoom phase (Ch.3 p.23).
% Satisfies:
%   (1) f(x + alpha*d) <= f0 + rho * alpha * (g0'*d)
%   (2) |g(x + alpha*d)'*d| <= sigma * |g0'*d|
if nargin < 6 || isempty(alpha0), alpha0 = 1.0; end
if nargin < 7 || isempty(rho), rho = 1e-4; end
if nargin < 8 || isempty(sigma), sigma = 0.4; end

phi0 = f0;
dphi0 = g0' * d;
alphaPrev = 0;
phiPrev = phi0;
alpha = alpha0;
alphaMax = 1e4;
evals = 0;

for i = 1:25
    [phi, g] = fgFun(x + alpha * d);
    evals = evals + 1;
    dphi = g' * d;

    if ~isfinite(phi) || (phi > phi0 + rho * alpha * dphi0) || (i > 1 && phi >= phiPrev)
        [alpha, phi, g, zEvals] = wolfeZoom(fgFun, x, d, alphaPrev, alpha, phiPrev, phi, phi0, dphi0, rho, sigma);
        evals = evals + zEvals;
        out = struct('alpha', alpha, 'fval', phi, 'grad', g, 'evals', evals);
        return;
    end

    if abs(dphi) <= -sigma * dphi0
        out = struct('alpha', alpha, 'fval', phi, 'grad', g, 'evals', evals);
        return;
    end

    if dphi >= 0
        [alpha, phi, g, zEvals] = wolfeZoom(fgFun, x, d, alpha, alphaPrev, phi, phiPrev, phi0, dphi0, rho, sigma);
        evals = evals + zEvals;
        out = struct('alpha', alpha, 'fval', phi, 'grad', g, 'evals', evals);
        return;
    end

    alphaPrev = alpha;
    phiPrev = phi;
    alpha = min(2.0 * alpha, alphaMax);
end

out = struct('alpha', alpha, 'fval', phi, 'grad', g, 'evals', evals);
end

function [aStar, fStar, gStar, evals] = wolfeZoom(fgFun, x, d, aLo, aHi, fLo, ~, phi0, dphi0, rho, sigma)
evals = 0;
aStar = aLo;
fStar = fLo;
gStar = [];
for j = 1:25
    aJ = 0.5 * (aLo + aHi);
    [fJ, gJ] = fgFun(x + aJ * d);
    evals = evals + 1;
    dphiJ = gJ' * d;
    aStar = aJ; fStar = fJ; gStar = gJ;
    if ~isfinite(fJ) || (fJ > phi0 + rho * aJ * dphi0) || (fJ >= fLo)
        aHi = aJ;
    else
        if abs(dphiJ) <= -sigma * dphi0
            return;
        end
        if dphiJ * (aHi - aLo) >= 0
            aHi = aLo;
        end
        aLo = aJ;
        fLo = fJ;
    end
    if abs(aHi - aLo) <= 1e-13 * (1 + abs(aLo))
        return;
    end
end
if isempty(gStar)
    [fStar, gStar] = fgFun(x + aStar * d);
    evals = evals + 1;
end
end
