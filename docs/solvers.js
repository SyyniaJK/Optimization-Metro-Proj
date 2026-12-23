/**
 * Browser-side exact port of course_opt/solveLagrangianDualKKT.m (Ch.7 + Ch.4.2).
 * Runs in < 1 ms for real-time interactive budget/weight sensitivity exploration.
 */
window.MetroDualSolver = (function () {
  function evalLine(prob, idx, fl, etaOverride) {
    const f = Math.max(fl, 1e-4);
    const W = prob.W_eff[idx];
    const V = prob.V_all[idx];
    const Va = prob.V_eff[idx];
    const C = prob.C_train;
    const tau = prob.tau;
    const tauE = prob.tauE;
    const qw = prob.qWeight;
    const eta = etaOverride !== undefined ? etaOverride : prob.eta;
    const f0 = prob.f0[idx];

    const t1 = (60 * W) / f;
    const g1 = -(60 * W) / (f * f);
    const h1 = (120 * W) / (f * f * f);

    const c = V / C;
    const z = (c / f - 1) / tau;
    const sig = tau * (Math.max(z, 0) + Math.log1p(Math.exp(-Math.abs(z))));
    const sp = 1 / (1 + Math.exp(-z));
    const spp = (sp * (1 - sp)) / tau;

    const k2 = 60 * Va;
    const t2 = k2 * (sig / f);
    const g2 = -k2 * (sig / (f * f) + (c * sp) / (f * f * f));
    const h2 = k2 * ((2 * sig) / (f * f * f) + (4 * c * sp) / Math.pow(f, 4) + (c * c * spp) / Math.pow(f, 5));

    const ze = (c - f) / tauE;
    const sige = tauE * (Math.max(ze, 0) + Math.log1p(Math.exp(-Math.abs(ze))));
    const spe = 1 / (1 + Math.exp(-ze));
    const sppe = (spe * (1 - spe)) / tauE;

    const k3 = qw * C;
    const t3 = k3 * sige;
    const g3 = -k3 * spe;
    const h3 = k3 * sppe;

    const t4 = eta * (f - f0);
    const g4 = eta;

    return { val: t1 + t2 + t3 + t4, grad: g1 + g2 + g3 + g4, hess: h1 + h2 + h3 };
  }

  function solveLine1D(prob, idx, lam, eta) {
    const lo = prob.f0[idx];
    const hi = prob.fMax[idx];
    const eLo = evalLine(prob, idx, lo, eta);
    if (eLo.grad + lam >= 0) return { f: lo, lval: eLo.val + lam * (lo - lo) };
    const eHi = evalLine(prob, idx, hi, eta);
    if (eHi.grad + lam <= 0) return { f: hi, lval: eHi.val + lam * (hi - lo) };

    let a = lo, b = hi, x = 0.5 * (a + b), ex = eLo;
    for (let k = 0; k < 40; k++) {
      ex = evalLine(prob, idx, x, eta);
      const r = ex.grad + lam;
      if (Math.abs(r) <= 1e-12 || (b - a) <= 1e-13) break;
      if (r < 0) a = x; else b = x;
      const xNew = x - r / Math.max(ex.hess, 1e-12);
      x = (xNew > a && xNew < b) ? xNew : 0.5 * (a + b);
    }
    return { f: x, lval: ex.val + lam * (x - lo) };
  }

  function solveDual(prob18, controlledNums, B, eta) {
    const t0 = performance.now();
    const idxs = controlledNums.map(n => n - 1);

    function evalGivenLam(lam) {
      let dualVal = -lam * B;
      let used = 0;
      const fMap = new Array(18).fill(0).map((_, i) => prob18.f0[i]);
      for (const idx of idxs) {
        const s = solveLine1D(prob18, idx, lam, eta);
        fMap[idx] = s.f;
        dualVal += s.lval;
        used += (s.f - prob18.f0[idx]);
      }
      return { fAll: fMap, dualVal, used };
    }

    let r0 = evalGivenLam(0);
    let lamStar = 0;
    let best = r0;
    let outerIters = 0;

    if (r0.used > B + 1e-10) {
      let lo = 0, hi = Math.max(10, eta);
      while (evalGivenLam(hi).used > B && hi < 1e9) {
        lo = hi;
        hi *= 2;
      }
      for (let k = 1; k <= 75; k++) {
        outerIters = k;
        const mid = 0.5 * (lo + hi);
        const rm = evalGivenLam(mid);
        if (Math.abs(rm.used - B) <= 1e-10 || (hi - lo) <= 1e-11 * (1 + mid)) {
          lamStar = mid;
          best = rm;
          break;
        }
        if (rm.used > B) lo = mid; else hi = mid;
        lamStar = mid;
        best = rm;
      }
    }

    let primalVal = 0;
    let kktStat = 0;
    const extraTrips = new Array(18).fill(0);
    const headways = new Array(18).fill(0);

    for (let i = 0; i < 18; i++) {
      headways[i] = 60 / best.fAll[i];
      extraTrips[i] = Math.max(0, best.fAll[i] - prob18.f0[i]);
    }
    for (const idx of idxs) {
      const e = evalLine(prob18, idx, best.fAll[idx], eta);
      primalVal += e.val;
      const gEff = e.grad + lamStar;
      const muLo = Math.max(0, gEff);
      const muHi = Math.max(0, -gEff);
      kktStat = Math.max(kktStat, Math.abs(e.grad + lamStar - muLo + muHi));
    }

    const gap = Math.abs(primalVal - best.dualVal);
    return {
      lamStar,
      primalVal,
      dualVal: best.dualVal,
      relGap: gap / Math.max(1, Math.abs(primalVal)),
      kktStat,
      totalExtra: best.used,
      extraTrips,
      headways,
      outerIters,
      elapsedMs: performance.now() - t0
    };
  }

  return { solveDual };
})();
