function [fProj, lam] = projectOntoResourcePolytope(y, f0, fMax, B)
%PROJECTONTORESOURCEPOLYTOPE Exact Euclidean projection onto convex polytope X.
% Implements Theorem 1.2.5 (Projection Theorem, Ch.1 p.30) via KKT conditions
% (Ch.7 Theorem 7.1.10):
%     min_f  0.5 * ||f - y||_2^2
%     s.t.   f0 <= f <= fMax,  sum(f - f0) <= B.
%
% By KKT stationarity and complementary slackness, the unique projection is
%     fProj(lam) = clip(y - lam, f0, fMax),  lam >= 0,
% where lam = 0 if sum(clip(y, f0, fMax) - f0) <= B, else lam > 0 solves
%     sum(clip(y - lam, f0, fMax) - f0) = B.

y = y(:);
f0 = f0(:);
fMax = fMax(:);

fUnconstrained = min(fMax, max(f0, y));
if sum(fUnconstrained - f0) <= B + 1e-12
    fProj = fUnconstrained;
    lam = 0.0;
    return;
end

% Bracket lam > 0 such that g(lam) = sum(clip(y - lam, f0, fMax) - f0) - B = 0.
% Note g(lam) is continuous and monotonically non-increasing in lam.
lo = 0.0;
hi = max(0.0, max(y - f0)) + 1.0;
while sum(min(fMax, max(f0, y - hi)) - f0) > B
    hi = 2.0 * hi;
end

for k = 1:80
    mid = 0.5 * (lo + hi);
    excess = sum(min(fMax, max(f0, y - mid)) - f0) - B;
    if abs(excess) <= 1e-13
        lo = mid; hi = mid;
        break;
    elseif excess > 0
        lo = mid;
    else
        hi = mid;
    end
end

lam = 0.5 * (lo + hi);
fProj = min(fMax, max(f0, y - lam));
end
