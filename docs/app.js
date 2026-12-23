(function () {
  "use strict";
  const DATA = window.METRO_OPT_DATA;
  if (!DATA) return;

  const SVG_NS = "http://www.w3.org/2000/svg";
  const SCENARIOS = Object.assign({}, DATA.metrics.scenarios);

  // Add synthetic "dualTrap" scenario using exact Stage-1 fixed-flow 8L dual solution from browser solver
  const trapDual = window.MetroDualSolver.solveDual(DATA.metrics.prob18, [1, 2, 4, 8, 9, 10, 12, 14], 20, 50);
  const trapTopTransfers = SCENARIOS.faultBase.topTransfers.map((x, idx) =>
    idx === 0 ? { name: x.name, load: 4300 + DATA.metrics.dualBasin.trEx8L, excess: DATA.metrics.dualBasin.trEx8L } : x
  );
  SCENARIOS.dualTrap = {
    objective: DATA.metrics.dualBasin.obj8L,
    systemLoss: DATA.metrics.dualBasin.obj8L - 1000,
    systemAvgLoss: (DATA.metrics.dualBasin.obj8L - 1000) / 41708,
    avgDelay: (DATA.metrics.dualBasin.obj8L - 1000 - DATA.metrics.dualBasin.trEx8L * 1.05) / 41708,
    transferExcess: DATA.metrics.dualBasin.trEx8L,
    lineExcess: 0,
    totalExtraTrips: trapDual.totalExtra,
    dispatchCost: 1000,
    headways: trapDual.headways,
    extraTripsByLine: trapDual.extraTrips,
    lineLoads: SCENARIOS.faultBase.lineLoads,
    lineCapacity: trapDual.headways.map(h => (850 * 60) / h),
    lineLoadRatio: SCENARIOS.faultBase.lineLoads.map((v, i) => v / ((850 * 60) / trapDual.headways[i])),
    topTransfers: trapTopTransfers
  };

  const SC_META = {
    normal: {
      title: "正常运营（无故障基线）", hasFault: false, badge: "基准状态", badgeCls: "info",
      story: "全网 18 线按正常早高峰时刻表运行，世纪大道与人民广场仅有轻微换乘饱和。",
      theory: "84 对全量 OD · 41,708 人次/h"
    },
    faultBase: {
      title: "故障未优化（Fault Base · 2号线中断）", hasFault: true, badge: "⚠ 拥堵爆发", badgeCls: "warn",
      story: "2 号线人民广场—南京东路中断，大量跨江客流绕行涌向世纪大道，换乘超载激增至 2,179 人/h。",
      theory: "无应急加开 · 系统总目标恶化 19.3×"
    },
    origEnum3L: {
      title: "原版 3 线离散穷举（8-OD 抽样 · 2/8/10号线）", hasFault: true, badge: "原版基线", badgeCls: "info",
      story: "仅在 2/8/10 号线按 0.5m 步长穷举（2号线 2.0m、10号线 3.0m），受维数灾难限制未能启用 14 号线。",
      theory: "离散 0.5m 步长 · 81 次穷举评价"
    },
    course3L: {
      title: "CourseOpt 3L（同 3 线连续频率优化）", hasFault: true, badge: "连续优化", badgeCls: "info",
      story: "在相同 3 线集合打破 0.5m 步长束缚，用满 20 班/h 预算（2/8/10 线连续加密），评价次数少 37%。",
      theory: "Ch.7 对偶热启动 + 投影 BFGS · 51 次评价"
    },
    course8L: {
      title: "★ CourseOpt 8L（8 线走廊网 · 自动发现 14 号线）", hasFault: true, badge: "★ 推荐最优", badgeCls: "",
      story: "零新增预算下自动发掘 14 号线（5.5→3.78m）平行越江分流，世纪大道超载 2,179→382（-82.5%）。",
      theory: "Ch.7 对偶间隙 6.17e-16 · λ* = 550.3"
    },
    course18L: {
      title: "CourseOpt 18L（全网 18 线联合连续优化）", hasFault: true, badge: "★ 全网最优", badgeCls: "",
      story: "18 条线全网联合求解仅需 11.5ms 对偶热启动，精准锁定 2/14/10 号线，总目标降至 76,646。",
      theory: "Ch.7 对偶间隙 3.91e-15 · λ* = 707.3"
    },
    dualTrap: {
      title: "⚠ 单层固定客流对偶解（9 号线类 Braess 换乘陷阱）", hasFault: true, badge: "⚠ 局部极小陷阱", badgeCls: "warn",
      story: "单层对偶误将 4.8 班运力投给 9 号线，反而把绕行客流继续引向世纪大道，超载困在 2,162 人/h！",
      theory: "印证双层非凸性 · 需分层热启动逃逸"
    },
    surge8L: {
      title: "1.35× 客流激增压力测试 · CourseOpt 8L", hasFault: true, badge: "极限抗压", badgeCls: "",
      story: "客流暴涨至 56,306 人/h 时，将 3,693 人/h 线路超载彻底清零、换乘超载腰斩、总目标直降 52.6%。",
      theory: "Fisk SUE 均衡 + 8 线协同加密"
    }
  };

  const KEY_LABELS = new Set([
    "人民广场", "南京东路", "陆家嘴", "世纪大道", "静安寺", "大世界", "豫园",
    "徐家汇", "上海火车站", "虹桥火车站", "陕西南路", "中山公园", "龙阳路",
    "东方体育中心", "虹口足球场", "五角场", "老西门", "汉中路"
  ]);

  // Smart non-overlapping anchor offsets [hubName, dx, dy] for inline boosted-line callout pills
  const LINE_CALLOUT_ANCHORS = {
    2:  { hub: "江苏路",     dx: -150, dy: -82 },
    14: { hub: "源深路",     dx:  115, dy: -98 },
    10: { hub: "海伦路",     dx:  132, dy: -54 },
    9:  { hub: "打浦桥",     dx: -135, dy:  92 },
    8:  { hub: "西藏南路",   dx:  128, dy:  78 },
    1:  { hub: "上海火车站", dx: -155, dy: -52 },
    4:  { hub: "中山公园",   dx: -155, dy:  68 }
  };

  let currentScenario = "course8L";
  let showLabels = true;
  let showCallouts = true;
  let showHud = true;
  let dualScope = 8;
  let ch4Metric = "grad";
  let ch5Mode = "ch5";
  let paretoMode = "pareto";

  // Map pan/zoom state (in SVG viewBox coordinates)
  const fullBox = DATA.bbox; // [minX, minY, w, h]
  let vb = { x: 1850, y: 820, w: 1380, h: 860 }; // default: crisp focus on central fault & Line 14/2/10 corridor

  const svg = document.getElementById("metro-svg");
  const tooltip = document.getElementById("map-tooltip");
  const mapShell = document.getElementById("map-shell");

  function el(tag, attrs) {
    const node = document.createElementNS(SVG_NS, tag);
    if (attrs) {
      for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, v);
    }
    return node;
  }

  function applyViewBox() {
    svg.setAttribute("viewBox", `${vb.x.toFixed(1)} ${vb.y.toFixed(1)} ${vb.w.toFixed(1)} ${vb.h.toFixed(1)}`);
  }

  function focusCoreCorridor() {
    const ps = DATA.hubs["人民广场"] || { x: 2300, y: 1200 };
    const ca = DATA.hubs["世纪大道"] || { x: 2650, y: 1250 };
    const cx = 0.5 * (ps.x + ca.x) - 30;
    const cy = 0.5 * (ps.y + ca.y) + 20;
    vb = { x: cx - 720, y: cy - 440, w: 1440, h: 880 };
    applyViewBox();
  }

  function fitAllNetwork() {
    vb = { x: fullBox[0], y: fullBox[1], w: fullBox[2], h: fullBox[3] };
    applyViewBox();
  }

  function zoomBy(factor, cxFrac = 0.5, cyFrac = 0.5) {
    const nw = Math.max(420, Math.min(fullBox[2] * 1.15, vb.w * factor));
    const nh = nw * (vb.h / vb.w);
    const px = vb.x + vb.w * cxFrac;
    const py = vb.y + vb.h * cyFrac;
    vb.x = px - nw * cxFrac;
    vb.y = py - nh * cyFrac;
    vb.w = nw;
    vb.h = nh;
    applyViewBox();
  }

  // Pan & Wheel Zoom
  let dragging = false, dragStart = null, vbStart = null;
  mapShell.addEventListener("pointerdown", e => {
    if (e.target.closest(".map-toolbar")) return;
    dragging = true;
    dragStart = { x: e.clientX, y: e.clientY };
    vbStart = { ...vb };
    mapShell.setPointerCapture(e.pointerId);
  });
  mapShell.addEventListener("pointermove", e => {
    if (!dragging) return;
    const rect = mapShell.getBoundingClientRect();
    const dx = ((e.clientX - dragStart.x) / rect.width) * vbStart.w;
    const dy = ((e.clientY - dragStart.y) / rect.height) * vbStart.h;
    vb.x = vbStart.x - dx;
    vb.y = vbStart.y - dy;
    applyViewBox();
  });
  mapShell.addEventListener("pointerup", () => { dragging = false; });
  mapShell.addEventListener("wheel", e => {
    e.preventDefault();
    const rect = mapShell.getBoundingClientRect();
    const cx = (e.clientX - rect.left) / rect.width;
    const cy = (e.clientY - rect.top) / rect.height;
    zoomBy(e.deltaY > 0 ? 1.15 : 0.87, cx, cy);
  }, { passive: false });

  function showTooltip(e, html) {
    tooltip.innerHTML = html;
    tooltip.style.display = "block";
    const rect = mapShell.getBoundingClientRect();
    let left = e.clientX - rect.left + 14;
    let top = e.clientY - rect.top + 14;
    if (left + 220 > rect.width) left = e.clientX - rect.left - 220;
    if (top + 130 > rect.height) top = e.clientY - rect.top - 130;
    tooltip.style.left = Math.max(8, left) + "px";
    tooltip.style.top = Math.max(8, top) + "px";
  }
  function hideTooltip() { tooltip.style.display = "none"; }

  function renderMap(scKey, customDual) {
    const sc = customDual || SCENARIOS[scKey];
    const meta = customDual ? { hasFault: true } : SC_META[scKey];
    svg.innerHTML = "";

    const gBase = el("g", { id: "layer-base-lines" });
    const gBoost = el("g", { id: "layer-boost-lines" });
    const gFault = el("g", { id: "layer-fault" });
    const gHeat = el("g", { id: "layer-heat" });
    const gStations = el("g", { id: "layer-stations" });
    const gLabels = el("g", { id: "layer-labels" });

    const transferMap = {};
    for (const t of sc.topTransfers || []) transferMap[t.name] = t;

    // 1. Draw all 18 lines
    for (const line of DATA.lines) {
      const idx = line.num - 1;
      const extra = sc.extraTripsByLine[idx] || 0;
      const isBoosted = extra > 0.15;
      const baseH = DATA.metrics.baseHeadways[idx];
      const curH = sc.headways[idx];
      const load = sc.lineLoads ? sc.lineLoads[idx] : 0;
      const ratio = sc.lineLoadRatio ? sc.lineLoadRatio[idx] : 0;

      const lineTooltip = () => `
        <div class="tt-title" style="color:${line.color}">上海地铁 ${line.name}</div>
        <div class="tt-row"><span>正常发车间隔</span><strong class="mono">${baseH.toFixed(1)} min</strong></div>
        <div class="tt-row"><span>当前优化间隔</span><strong class="mono">${curH.toFixed(2)} min</strong></div>
        <div class="tt-row"><span>额外加开运力</span><strong class="mono" style="color:${isBoosted ? '#10b981' : 'inherit'}">+${extra.toFixed(2)} 班/h</strong></div>
        <div class="tt-row"><span>小时客流 / 负荷率</span><strong class="mono">${Math.round(load).toLocaleString()} (${(ratio*100).toFixed(1)}%)</strong></div>
      `;

      for (const edge of line.edges) {
        const d = "M" + edge.pts.map(p => `${p[0]},${p[1]}`).join("L");

        if (edge.fault && meta.hasFault) {
          gFault.appendChild(el("path", {
            d, fill: "none", stroke: "#f43f5e", "stroke-linecap": "round", class: "fault-halo"
          }));
          gFault.appendChild(el("path", {
            d, fill: "none", stroke: "#ffffff", "stroke-width": 7, "stroke-dasharray": "12 10", "stroke-linecap": "round"
          }));
          const mid = edge.pts[Math.floor(edge.pts.length / 2)];
          const bx = mid[0] - 8, by = mid[1] - 42;
          gLabels.appendChild(el("line", {
            x1: mid[0], y1: mid[1], x2: bx, y2: by + 10,
            stroke: "#f43f5e", "stroke-width": 2.2, "stroke-dasharray": "4 3", "pointer-events": "none"
          }));
          const tagG = el("g", { transform: `translate(${bx}, ${by})`, "pointer-events": "none" });
          tagG.appendChild(el("rect", { x: -72, y: -14, width: 144, height: 22, rx: 6, fill: "#f43f5e" }));
          const txt = el("text", { x: 0, y: 1, fill: "#fff", "font-size": 11.5, "font-weight": 800, "text-anchor": "middle" });
          txt.textContent = "✕ 2号线中断区间";
          tagG.appendChild(txt);
          gLabels.appendChild(tagG);
          continue;
        }

        const pBase = el("path", {
          d, fill: "none", stroke: line.color,
          "stroke-width": isBoosted ? 7.2 : 4.0,
          "stroke-linecap": "round", "stroke-linejoin": "round",
          opacity: isBoosted ? 0.96 : 0.44
        });
        pBase.style.cursor = "pointer";
        pBase.addEventListener("pointermove", e => showTooltip(e, lineTooltip()));
        pBase.addEventListener("pointerleave", hideTooltip);
        gBase.appendChild(pBase);

        if (isBoosted) {
          const haloW = Math.min(20, 10 + extra * 0.85);
          gBoost.appendChild(el("path", {
            d, fill: "none", stroke: line.color, "stroke-width": haloW,
            opacity: 0.22, "stroke-linecap": "round", "stroke-linejoin": "round", "pointer-events": "none"
          }));
          gBoost.appendChild(el("path", {
            d, fill: "none", stroke: "#ffffff", "stroke-width": 2.2,
            opacity: 0.85, class: "boost-flow", "stroke-linecap": "round", "pointer-events": "none"
          }));
        }
      }
    }

    // 2. Transfer hub overload heat rings (+ Ghost Pre-Optimization Ring on 世纪大道!)
    const baseCentury = (SCENARIOS.faultBase.topTransfers || []).find(x => x.name === "世纪大道");
    for (const t of sc.topTransfers || []) {
      const hub = DATA.hubs[t.name];
      if (!hub) continue;
      const isOver = t.excess > 1;
      const rOuter = isOver ? Math.min(82, 26 + Math.sqrt(t.excess) * 1.25) : Math.min(36, 14 + (t.load / 4300) * 16);
      const col = isOver ? "#f43f5e" : "#38bdf8";

      // Draw dashed "Before Optimization (2,179)" ghost ring on 世纪大道 when optimized relief occurs!
      if (t.name === "世纪大道" && baseCentury && meta.hasFault && scKey !== "faultBase" && scKey !== "surge8L" && t.excess < baseCentury.excess - 200) {
        const rGhost = Math.min(82, 26 + Math.sqrt(baseCentury.excess) * 1.25);
        gHeat.appendChild(el("circle", {
          cx: hub.x, cy: hub.y, r: rGhost,
          fill: "none", stroke: "#f43f5e", "stroke-width": 2.4,
          "stroke-dasharray": "7 5", opacity: 0.72, "pointer-events": "none"
        }));
        if (showCallouts) {
          const gPillBg = document.documentElement.getAttribute("data-theme") === "light"
            ? "rgba(255,255,255,0.92)" : "rgba(15,23,42,0.90)";
          const gy = hub.y - rGhost - 12;
          const gg = el("g", { transform: `translate(${hub.x}, ${gy})`, "pointer-events": "none" });
          gg.appendChild(el("rect", {
            x: -68, y: -9, width: 136, height: 16, rx: 4,
            fill: gPillBg, stroke: "rgba(244,63,94,0.55)", "stroke-width": 1
          }));
          const gTxt = el("text", {
            x: 0, y: 3, fill: "#f43f5e",
            "font-size": 10.2, "font-weight": 800, "text-anchor": "middle"
          });
          gTxt.textContent = "虚线环：优化前超载 2,179";
          gg.appendChild(gTxt);
          gLabels.appendChild(gg);
        }
      }

      gHeat.appendChild(el("circle", {
        cx: hub.x, cy: hub.y, r: rOuter,
        fill: col, opacity: isOver ? 0.24 : 0.14, class: isOver ? "hub-ring" : "", "pointer-events": "none"
      }));
      if (isOver) {
        gHeat.appendChild(el("circle", {
          cx: hub.x, cy: hub.y, r: rOuter * 0.62,
          fill: "none", stroke: "#f43f5e", "stroke-width": 3.0, opacity: 0.88, "pointer-events": "none"
        }));
      }
    }

    // 3. Draw single crisp snapped station nodes (zero offset, zero stacked blobs!)
    const isLight = document.documentElement.getAttribute("data-theme") === "light";
    const stFill = isLight ? "#ffffff" : "#0f172a";
    const stStroke = isLight ? "#1e293b" : "#e2e8f0";
    const labelColor = isLight ? "#0f172a" : "#f1f5f9";
    const labelBg = isLight ? "rgba(255,255,255,0.90)" : "rgba(8,13,24,0.84)";

    for (const node of DATA.stationNodes || []) {
      const trInfo = transferMap[node.name];
      const isOver = trInfo && trInfo.excess > 1;
      const isTransfer = node.lines.length > 1;
      const r = isOver ? 7.5 : (isTransfer ? 5.6 : 3.2);

      // Subtle outer ring for interchange hubs (clean single-circle metro style)
      if (isTransfer && !isOver) {
        gStations.appendChild(el("circle", {
          cx: node.x, cy: node.y, r: r + 1.8,
          fill: stFill, stroke: stStroke, "stroke-width": 1.6, "pointer-events": "none"
        }));
      }

      const dot = el("circle", {
        cx: node.x, cy: node.y, r: isTransfer && !isOver ? r - 1.2 : r,
        fill: isOver ? "#f43f5e" : stFill,
        stroke: isOver ? "#ffffff" : stStroke,
        "stroke-width": isOver ? 2.2 : (isTransfer ? 1.4 : 1.3)
      });
      dot.style.cursor = "pointer";
      dot.addEventListener("pointermove", e => {
        const lStr = node.lines.map(n => `${n}号线`).join(" / ");
        const trHtml = trInfo
          ? `<div class="tt-row"><span>换乘小时客流</span><strong class="mono">${Math.round(trInfo.load).toLocaleString()} 人/h</strong></div>
             <div class="tt-row"><span>换乘超载量</span><strong class="mono" style="color:${trInfo.excess > 0 ? '#f43f5e' : '#10b981'}">${Math.round(trInfo.excess).toLocaleString()} 人/h</strong></div>`
          : `<div class="tt-row"><span>换乘状态</span><strong>正常 (未超阈值)</strong></div>`;
        showTooltip(e, `<div class="tt-title">${node.name}</div><div class="tt-row"><span>途经线路</span><strong>${lStr}</strong></div>${trHtml}`);
      });
      dot.addEventListener("pointerleave", hideTooltip);
      gStations.appendChild(dot);
    }

    // Draw station labels once per physical hub
    for (const hub of Object.values(DATA.hubs)) {
      const trInfo = transferMap[hub.name];
      const isOver = trInfo && trInfo.excess > 1;
      if (showLabels && (KEY_LABELS.has(hub.name) || isOver)) {
        let lbl = hub.name;
        let badgeBg = labelBg;
        let badgeTxt = labelColor;
        if (isOver) {
          if (hub.name === "世纪大道" && meta.hasFault && scKey !== "faultBase" && scKey !== "surge8L" && trInfo.excess < 1000) {
            const pctDrop = ((2179.4 - trInfo.excess) / 2179.4) * 100;
            lbl = `世纪大道 · 超载 2,179→${Math.round(trInfo.excess)} (▼${pctDrop.toFixed(1)}%)`;
            badgeBg = "rgba(5,150,105,0.94)";
            badgeTxt = "#ffffff";
          } else {
            lbl = `${hub.name} (+${Math.round(trInfo.excess)} 超载)`;
            badgeBg = "rgba(244,63,94,0.92)";
            badgeTxt = "#ffffff";
          }
        }
        const wBox = lbl.length * 10.2 + 16;
        const dy = hub.name === "南京东路" ? 22 : (hub.name === "人民广场" ? -20 : (hub.name === "世纪大道" ? 26 : 20));
        const lg = el("g", { transform: `translate(${hub.x}, ${hub.y + dy})`, "pointer-events": "none" });
        lg.appendChild(el("rect", {
          x: -wBox / 2, y: -11, width: wBox, height: 19, rx: 5,
          fill: badgeBg
        }));
        const tx = el("text", {
          x: 0, y: 2.5, fill: badgeTxt,
          "font-size": isOver ? 11.5 : 11, "font-weight": isOver ? 800 : 700, "text-anchor": "middle"
        });
        tx.textContent = lbl;
        gLabels.appendChild(lg);
        lg.appendChild(tx);
      }
    }

    // 4. Inline On-Track Optimization Callout Pills (show WHAT was optimized right on the map!)
    if (showCallouts) {
      const boosted = DATA.lines
        .map(l => ({
          line: l,
          extra: sc.extraTripsByLine[l.num - 1] || 0,
          baseH: DATA.metrics.baseHeadways[l.num - 1],
          curH: sc.headways[l.num - 1]
        }))
        .filter(x => x.extra > 0.35)
        .sort((a, b) => b.extra - a.extra)
        .slice(0, 4);

      const pillBg = isLight ? "rgba(255,255,255,0.95)" : "rgba(15,23,42,0.94)";

      for (const b of boosted) {
        const cfg = LINE_CALLOUT_ANCHORS[b.line.num];
        let ax, ay, px, py;
        if (cfg && DATA.hubs[cfg.hub]) {
          ax = DATA.hubs[cfg.hub].x;
          ay = DATA.hubs[cfg.hub].y;
          px = ax + cfg.dx;
          py = ay + cfg.dy;
        } else {
          const midEd = b.line.edges[Math.floor(b.line.edges.length / 2)];
          if (!midEd) continue;
          ax = midEd.pts[0][0]; ay = midEd.pts[0][1];
          px = ax + 70; py = ay - 55;
        }

        let tagNote = "";
        let accentCol = b.line.color;
        if (b.line.num === 14 && (scKey === "course8L" || scKey === "course18L" || scKey === "surge8L")) {
          tagNote = "★ 自动发现越江分流";
        } else if (b.line.num === 9 && scKey === "dualTrap") {
          tagNote = "⚠ 误投9号线→诱发超载";
          accentCol = "#f43f5e";
        }

        const line1 = `${b.line.name}  ${b.baseH.toFixed(1)}→${b.curH.toFixed(2)}m  (+${b.extra.toFixed(1)}班/h)`;
        const boxW = Math.max(line1.length * 7.8 + 20, tagNote ? tagNote.length * 11.5 + 24 : 0);
        const boxH = tagNote ? 38 : 24;

        gLabels.appendChild(el("line", {
          x1: ax, y1: ay, x2: px, y2: py,
          stroke: accentCol, "stroke-width": 2.0, "stroke-dasharray": "4 3", opacity: 0.9, "pointer-events": "none"
        }));
        gLabels.appendChild(el("circle", {
          cx: ax, cy: ay, r: 4.0, fill: accentCol, stroke: "#fff", "stroke-width": 1.4, "pointer-events": "none"
        }));

        const cg = el("g", { transform: `translate(${px}, ${py})`, "pointer-events": "none" });
        cg.appendChild(el("rect", {
          x: -boxW / 2, y: -boxH / 2, width: boxW, height: boxH, rx: 7,
          fill: pillBg, stroke: accentCol, "stroke-width": 1.8
        }));
        cg.appendChild(el("rect", {
          x: -boxW / 2, y: -boxH / 2, width: 5, height: boxH, rx: 2,
          fill: accentCol
        }));
        const t1 = el("text", {
          x: 3, y: tagNote ? -3 : 4, fill: labelColor,
          "font-size": 11.2, "font-weight": 800, "text-anchor": "middle"
        });
        t1.textContent = line1;
        cg.appendChild(t1);
        if (tagNote) {
          const t2 = el("text", {
            x: 3, y: 12, fill: scKey === "dualTrap" ? "#f43f5e" : "#10b981",
            "font-size": 10.5, "font-weight": 800, "text-anchor": "middle"
          });
          t2.textContent = tagNote;
          cg.appendChild(t2);
        }
        gLabels.appendChild(cg);
      }
    }

    svg.appendChild(gBase);
    svg.appendChild(gBoost);
    svg.appendChild(gHeat);
    svg.appendChild(gFault);
    svg.appendChild(gStations);
    svg.appendChild(gLabels);
    updateMapHud(scKey, customDual);
  }

  function updateMapHud(scKey, customDual) {
    const hud = document.getElementById("map-hud");
    if (!hud) return;
    hud.classList.toggle("hidden", !showHud);
    const sc = customDual || SCENARIOS[scKey];
    const base = scKey === "surge8L"
      ? { objective: 243028.6, systemAvgLoss: 4.317, transferExcess: 4439.8 }
      : SCENARIOS.faultBase;
    const meta = customDual
      ? {
          badge: `实时对偶 B=${customDual.budgetB}`,
          badgeCls: "info",
          story: `浏览器端实时运行 Ch.7 拉格朗日对偶（${customDual.scopeLabel}），按边际减损自动分配应急列车。`,
          theory: `实测加开 ${sc.totalExtraTrips.toFixed(1)} 班/h · KKT 精确最优`
        }
      : SC_META[scKey];

    const dObj = ((sc.objective - base.objective) / base.objective) * 100;
    const dLoss = ((sc.systemAvgLoss - base.systemAvgLoss) / base.systemAvgLoss) * 100;
    const dTr = ((sc.transferExcess - base.transferExcess) / Math.max(1, base.transferExcess)) * 100;
    const fmtDelta = (d, isBase) => isBase
      ? `<span class="delta-neutral">参考基线</span>`
      : `<span class="${d < -0.5 ? 'delta-good' : (d > 0.5 ? 'delta-bad' : 'delta-neutral')}">${d <= 0 ? '▼' : '▲'}${Math.abs(d).toFixed(1)}%</span>`;

    const isBase = scKey === "faultBase";
    const chips = DATA.lines
      .map(l => ({ name: l.name, color: l.color, num: l.num, ex: sc.extraTripsByLine[l.num - 1] || 0 }))
      .filter(x => x.ex > 0.2)
      .sort((a, b) => b.ex - a.ex)
      .slice(0, 4)
      .map(x => `<span class="hud-chip"><span class="line-dot" style="background:${x.color}"></span>${x.name} +${x.ex.toFixed(1)}${x.num === 14 && (scKey === "course8L" || scKey === "course18L") ? "★" : ""}</span>`)
      .join("");

    hud.innerHTML = `
      <div class="hud-head">
        <strong>一眼看懂 · 优化效果总览</strong>
        <span class="hud-badge ${meta.badgeCls || ''}">${meta.badge}</span>
      </div>
      <div class="hud-story">${meta.story}</div>
      <div class="hud-metrics">
        <div class="hud-m">
          <div class="hud-m-lbl">系统总目标</div>
          <div class="hud-m-val mono">${(sc.objective / 1000).toFixed(1)}k</div>
          <div class="hud-m-sub">${fmtDelta(dObj, isBase)}</div>
        </div>
        <div class="hud-m">
          <div class="hud-m-lbl">平均损失</div>
          <div class="hud-m-val mono">${sc.systemAvgLoss.toFixed(2)}m</div>
          <div class="hud-m-sub">${fmtDelta(dLoss, isBase)}</div>
        </div>
        <div class="hud-m">
          <div class="hud-m-lbl">换乘超载</div>
          <div class="hud-m-val mono">${Math.round(sc.transferExcess)}</div>
          <div class="hud-m-sub">${fmtDelta(dTr, isBase)}</div>
        </div>
      </div>
      ${chips ? `<div class="hud-chips">${chips}</div>` : ""}
      <div class="hud-foot">
        <span>${meta.theory}</span>
        <span class="mono">B=${sc.totalExtraTrips.toFixed(1)}</span>
      </div>
    `;
  }

  function updateTelemetry(scKey, customDual) {
    const sc = customDual || SCENARIOS[scKey];
    const base = SCENARIOS.faultBase;

    document.getElementById("sc-title").textContent = customDual
      ? `实时 Ch.7 对偶投影（B=${customDual.budgetB} · ${customDual.scopeLabel}）`
      : SC_META[scKey].title;
    document.getElementById("sc-budget-badge").textContent =
      `加开 ${sc.totalExtraTrips.toFixed(2)} 班/h`;

    document.getElementById("kpi-obj").textContent = Math.round(sc.objective).toLocaleString();
    const dObj = ((sc.objective - base.objective) / base.objective) * 100;
    const elObjD = document.getElementById("kpi-obj-delta");
    elObjD.textContent = scKey === "faultBase" ? "故障基线参考" : `${dObj <= 0 ? "" : "+"}${dObj.toFixed(1)}% vs 故障基线`;
    elObjD.className = "kpi-delta " + (dObj < -0.5 ? "delta-good" : (dObj > 0.5 ? "delta-bad" : "delta-neutral"));

    document.getElementById("kpi-loss").textContent = sc.systemAvgLoss.toFixed(3);
    const dLoss = ((sc.systemAvgLoss - base.systemAvgLoss) / base.systemAvgLoss) * 100;
    const elLossD = document.getElementById("kpi-loss-delta");
    elLossD.textContent = scKey === "faultBase" ? "基线平均延误损失" : `${dLoss <= 0 ? "" : "+"}${dLoss.toFixed(1)}% vs 故障基线`;
    elLossD.className = "kpi-delta " + (dLoss < -0.5 ? "delta-good" : (dLoss > 0.5 ? "delta-bad" : "delta-neutral"));

    document.getElementById("kpi-trex").textContent = Math.round(sc.transferExcess).toLocaleString();
    const dTr = ((sc.transferExcess - base.transferExcess) / Math.max(1, base.transferExcess)) * 100;
    const elTrD = document.getElementById("kpi-trex-delta");
    elTrD.textContent = scKey === "faultBase" ? "世纪大道严重过载" : `${dTr <= 0 ? "" : "+"}${dTr.toFixed(1)}% vs 故障基线`;
    elTrD.className = "kpi-delta " + (dTr < -1 ? "delta-good" : (dTr > 1 ? "delta-bad" : "delta-neutral"));

    document.getElementById("kpi-lineex").textContent = `${Math.round(sc.lineExcess)} 人/h`;
    document.getElementById("kpi-disp").textContent = `调度成本 ¥/分 ${Math.round(sc.dispatchCost).toLocaleString()}`;

    // Top 5 transfer bars
    const tb = document.getElementById("transfer-bars");
    tb.innerHTML = "";
    const top5 = (sc.topTransfers || []).slice(0, 5);
    const maxLoad = Math.max(6600, ...top5.map(x => x.load));
    for (const item of top5) {
      const pct = Math.min(100, (item.load / maxLoad) * 100);
      const over = item.excess > 1;
      const div = document.createElement("div");
      div.className = "bar-item";
      div.innerHTML = `
        <div class="bar-meta">
          <span><strong>${item.name}</strong></span>
          <span class="mono" style="color:${over ? 'var(--danger)' : 'var(--text-muted)'}">
            ${Math.round(item.load).toLocaleString()} 人/h ${over ? `(+${Math.round(item.excess)} 超载)` : "(正常)"}
          </span>
        </div>
        <div class="bar-track"><div class="bar-fill" style="width:${pct.toFixed(1)}%;background:${over ? 'var(--danger)' : 'var(--accent)'}"></div></div>
      `;
      tb.appendChild(div);
    }

    // Line frequency table (sort boosted lines first, then by load ratio)
    const tbody = document.getElementById("line-table-body");
    tbody.innerHTML = "";
    const rows = DATA.lines.map(l => {
      const i = l.num - 1;
      return {
        line: l,
        baseH: DATA.metrics.baseHeadways[i],
        curH: sc.headways[i],
        extra: sc.extraTripsByLine[i] || 0,
        ratio: sc.lineLoadRatio ? sc.lineLoadRatio[i] : 0
      };
    });
    rows.sort((a, b) => (b.extra - a.extra) || (b.ratio - a.ratio));
    for (const r of rows) {
      const tr = document.createElement("tr");
      const hi = r.extra > 0.15;
      tr.innerHTML = `
        <td><span class="line-chip"><span class="line-dot" style="background:${r.line.color}"></span>${r.line.name}</span></td>
        <td class="mono">${r.baseH.toFixed(1)}m</td>
        <td class="mono" style="font-weight:${hi ? 800 : 400};color:${hi ? 'var(--accent-2)' : 'inherit'}">${r.curH.toFixed(2)}m</td>
        <td class="mono" style="font-weight:${hi ? 800 : 400};color:${hi ? 'var(--accent)' : 'var(--text-muted)'}">${hi ? "+" + r.extra.toFixed(2) : "0.00"}</td>
        <td class="mono">${(r.ratio * 100).toFixed(1)}%</td>
      `;
      tbody.appendChild(tr);
    }
  }

  function selectScenario(scKey) {
    currentScenario = scKey;
    document.querySelectorAll(".sc-btn").forEach(b => b.classList.toggle("active", b.dataset.sc === scKey));
    renderMap(scKey);
    updateTelemetry(scKey);
  }

  // ==================== HiDPI Canvas Helper ====================
  function prepCanvas(canvas) {
    const dpr = window.devicePixelRatio || 1;
    if (!canvas.dataset.baseHeight) {
      canvas.dataset.baseHeight = String(parseInt(canvas.getAttribute("height") || "250", 10));
    }
    const w = Math.max(260, Math.floor(canvas.parentElement.clientWidth));
    const h = parseInt(canvas.dataset.baseHeight, 10);
    canvas.width = Math.floor(w * dpr);
    canvas.height = Math.floor(h * dpr);
    canvas.style.width = w + "px";
    canvas.style.height = h + "px";
    const ctx = canvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    return { ctx, w, h };
  }

  function themeColors() {
    const light = document.documentElement.getAttribute("data-theme") === "light";
    return {
      bg: light ? "#f8fafc" : "#0b1222",
      grid: light ? "rgba(15,23,42,0.08)" : "rgba(148,163,184,0.12)",
      axis: light ? "#475569" : "#94a3b8",
      text: light ? "#0f172a" : "#e2e8f0"
    };
  }

  // ==================== Interactive Ch.7 Dual Lab ====================
  const SCOPE_LINES = {
    3: [2, 8, 10],
    8: [1, 2, 4, 8, 9, 10, 12, 14],
    18: Array.from({ length: 18 }, (_, i) => i + 1)
  };
  let lastLiveDual = null;

  function runDualLab() {
    const B = Number(document.getElementById("slider-B").value);
    const eta = Number(document.getElementById("slider-eta").value);
    document.getElementById("val-B").textContent = `${B} 班/h`;
    document.getElementById("val-eta").textContent = String(eta);

    const res = window.MetroDualSolver.solveDual(DATA.metrics.prob18, SCOPE_LINES[dualScope], B, eta);
    lastLiveDual = { res, B, eta, scope: dualScope };

    document.getElementById("dual-lam").textContent = res.lamStar.toFixed(2);
    document.getElementById("dual-gap").textContent = res.relGap.toExponential(2);
    document.getElementById("dual-time").textContent =
      `KKT 残差 = ${res.kktStat.toExponential(1)} · 耗时 ${res.elapsedMs.toFixed(2)} ms`;
    document.getElementById("dual-used-lbl").textContent =
      `实际使用 ${res.totalExtra.toFixed(2)} / ${B} 班/h · 目标 ${Math.round(res.primalVal).toLocaleString()}`;

    drawDualBars(res);
  }

  function drawDualBars(res) {
    const { ctx, w, h } = prepCanvas(document.getElementById("canvas-dual-bars"));
    const tc = themeColors();
    ctx.fillStyle = tc.bg;
    ctx.fillRect(0, 0, w, h);

    const pad = { l: 42, r: 16, t: 18, b: 32 };
    const pw = w - pad.l - pad.r;
    const ph = h - pad.t - pad.b;

    const vals = res.extraTrips;
    const maxV = Math.max(5, ...vals) * 1.15;

    ctx.strokeStyle = tc.grid;
    ctx.lineWidth = 1;
    ctx.fillStyle = tc.axis;
    ctx.font = "11px Consolas, monospace";
    for (let g = 0; g <= 4; g++) {
      const y = pad.t + ph * (1 - g / 4);
      ctx.beginPath(); ctx.moveTo(pad.l, y); ctx.lineTo(w - pad.r, y); ctx.stroke();
      ctx.textAlign = "right";
      ctx.fillText(((maxV * g) / 4).toFixed(1), pad.l - 6, y + 4);
    }

    const step = pw / 18;
    const bw = Math.max(8, step * 0.68);
    for (let i = 0; i < 18; i++) {
      const x = pad.l + i * step + (step - bw) / 2;
      const bh = (vals[i] / maxV) * ph;
      const y = pad.t + ph - bh;
      ctx.fillStyle = vals[i] > 0.05 ? DATA.lines[i].color : tc.grid;
      ctx.fillRect(x, y, bw, Math.max(2, bh));

      ctx.fillStyle = tc.axis;
      ctx.textAlign = "center";
      ctx.fillText(`L${i + 1}`, x + bw / 2, h - 12);
      if (vals[i] > 0.35) {
        ctx.fillStyle = tc.text;
        ctx.font = "bold 10px Consolas, monospace";
        ctx.fillText(vals[i].toFixed(1), x + bw / 2, y - 4);
        ctx.font = "11px Consolas, monospace";
      }
    }
  }

  // ==================== Multi-Series Line Chart Helper ====================
  function drawLinePlot(canvasId, series, opts) {
    const { ctx, w, h } = prepCanvas(document.getElementById(canvasId));
    const tc = themeColors();
    ctx.fillStyle = tc.bg;
    ctx.fillRect(0, 0, w, h);

    const pad = { l: 54, r: 18, t: 24, b: 34 };
    const pw = w - pad.l - pad.r;
    const ph = h - pad.t - pad.b;

    let xMin = Infinity, xMax = -Infinity, yMin = Infinity, yMax = -Infinity;
    for (const s of series) {
      for (const pt of s.pts) {
        const yv = opts.logY ? Math.log10(Math.max(1e-15, pt[1])) : pt[1];
        if (pt[0] < xMin) xMin = pt[0];
        if (pt[0] > xMax) xMax = pt[0];
        if (yv < yMin) yMin = yv;
        if (yv > yMax) yMax = yv;
      }
    }
    if (opts.yMin !== undefined) yMin = opts.yMin;
    if (opts.yMax !== undefined) yMax = opts.yMax;
    if (yMax <= yMin) yMax = yMin + 1;
    if (xMax <= xMin) xMax = xMin + 1;

    const tx = x => pad.l + ((x - xMin) / (xMax - xMin)) * pw;
    const ty = y => pad.t + ph - ((y - yMin) / (yMax - yMin)) * ph;

    // Grid
    ctx.strokeStyle = tc.grid;
    ctx.lineWidth = 1;
    ctx.fillStyle = tc.axis;
    ctx.font = "10.5px Consolas, monospace";
    for (let g = 0; g <= 4; g++) {
      const yv = yMin + ((yMax - yMin) * g) / 4;
      const y = ty(yv);
      ctx.beginPath(); ctx.moveTo(pad.l, y); ctx.lineTo(w - pad.r, y); ctx.stroke();
      ctx.textAlign = "right";
      const lbl = opts.logY ? `1e${Math.round(yv)}` : yv.toFixed(opts.yDec ?? 2);
      ctx.fillText(lbl, pad.l - 6, y + 3.5);
    }
    for (let g = 0; g <= 4; g++) {
      const xv = xMin + ((xMax - xMin) * g) / 4;
      const x = tx(xv);
      ctx.beginPath(); ctx.moveTo(x, pad.t); ctx.lineTo(x, pad.t + ph); ctx.stroke();
      ctx.textAlign = "center";
      ctx.fillText(opts.xDec ? xv.toFixed(opts.xDec) : String(Math.round(xv)), x, h - 14);
    }

    // Curves
    for (const s of series) {
      ctx.save();
      ctx.strokeStyle = s.color;
      ctx.lineWidth = s.width || 2.2;
      if (s.dash) ctx.setLineDash(s.dash);
      ctx.beginPath();
      s.pts.forEach((pt, idx) => {
        const yv = opts.logY ? Math.log10(Math.max(1e-15, pt[1])) : pt[1];
        const x = tx(pt[0]), y = ty(yv);
        if (idx === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
      });
      ctx.stroke();
      ctx.restore();
      if (s.markers) {
        ctx.fillStyle = s.color;
        for (const pt of s.pts) {
          const yv = opts.logY ? Math.log10(Math.max(1e-15, pt[1])) : pt[1];
          ctx.beginPath();
          ctx.arc(tx(pt[0]), ty(yv), 3.2, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    }

    // Legend (supports left or right placement to avoid curve overlap)
    let ly = pad.t + 6;
    ctx.font = "bold 10.5px 'Microsoft YaHei UI', sans-serif";
    const legLeft = opts.legendPos === "left";
    ctx.textAlign = legLeft ? "left" : "right";
    const lx = legLeft ? pad.l + 8 : w - pad.r - 4;
    for (const s of series) {
      ctx.fillStyle = s.color;
      ctx.fillText(`● ${s.name}`, lx, ly + 8);
      ly += 15;
    }

    // X label
    ctx.fillStyle = tc.axis;
    ctx.textAlign = "center";
    ctx.font = "11px 'Microsoft YaHei UI', sans-serif";
    ctx.fillText(opts.xLabel || "", pad.l + pw / 2, h - 2);
  }

  function renderAllCharts() {
    // Chart 1: Ch.3/4 convergence
    const c4 = DATA.metrics.ch4Curves;
    const mk = arr => arr.map((v, i) => [i, ch4Metric === "grad" ? v : Math.max(1e-14, v - c4.fOpt)]);
    drawLinePlot("canvas-ch4", [
      { name: "最速下降 (Ch.4.1)", color: "#94a3b8", pts: mk(ch4Metric === "grad" ? c4.steepestGrad : c4.steepestObj) },
      { name: "FR-CG (Ch.4.3)",   color: "#f59e0b", pts: mk(ch4Metric === "grad" ? c4.frcgGrad : c4.frcgObj) },
      { name: "BFGS (Ch.4.4)",    color: "#38bdf8", pts: mk(ch4Metric === "grad" ? c4.bfgsGrad : c4.bfgsObj) },
      { name: "信赖域 Dog-leg (Ch.3.7)", color: "#f43f5e", width: 2.6, markers: true, pts: mk(ch4Metric === "grad" ? c4.doglegGrad : c4.doglegObj) }
    ], { logY: true, yMin: -14, yMax: 4, xLabel: "迭代步数 k" });

    // Chart 2: Ch.5 calibration OR Fisk SUE
    if (ch5Mode === "ch5") {
      const c5 = DATA.metrics.ch5;
      drawLinePlot("canvas-ch5-sue", [
        { name: "目标拥堵曲线", color: "#94a3b8", dash: [4, 4], pts: c5.rho.map((r, i) => [r, c5.yTargetBPR[i]]) },
        { name: `BPR L-M拟合 (RMSE ${c5.bprRMSE.toFixed(3)})`, color: "#38bdf8", width: 2.4, pts: c5.rho.map((r, i) => [r, c5.yFitBPR[i]]) },
        { name: `Softplus L-M (RMSE ${c5.spRMSE.toFixed(3)})`, color: "#10b981", width: 2.2, pts: c5.rho.map((r, i) => [r, c5.yFitSp[i]]) }
      ], { logY: false, yMin: 0, yMax: 1.4, xDec: 1, yDec: 2, legendPos: "left", xLabel: "线路负荷率 ρ = V / (C·f)" });
    } else {
      const sue = DATA.metrics.sue;
      drawLinePlot("canvas-ch5-sue", [
        { name: "故障未优化 (8 步收敛)", color: "#f43f5e", markers: true, pts: sue.baseGap.slice(1).map((v, i) => [i + 2, v]) },
        { name: "CourseOpt 8L (3 步收敛)", color: "#10b981", markers: true, pts: sue.opt8Gap.slice(1).map((v, i) => [i + 2, v]) }
      ], { logY: true, yMin: -5, yMax: 0, xLabel: "Fisk MSA 迭代步数 k (步长 1/k)" });
    }

    // Chart 3: Pareto OR Shadow Price
    const pa = DATA.metrics.pareto;
    if (paretoMode === "pareto") {
      drawLinePlot("canvas-pareto", [
        { name: "CourseOpt 3L (2/8/10线)", color: "#f59e0b", dash: [5, 4], markers: true, pts: pa.budgets.map((b, i) => [b, pa.avgLoss3L[i]]) },
        { name: "CourseOpt 8L (含14号线)", color: "#38bdf8", width: 2.5, markers: true, pts: pa.budgets.map((b, i) => [b, pa.avgLoss8L[i]]) }
      ], { logY: false, yMin: 1.70, yMax: 2.32, yDec: 2, xLabel: "应急加开预算 B (班/小时) → 系统平均损失" });
    } else {
      drawLinePlot("canvas-pareto", [
        { name: "λ*(B) · 8 线走廊网", color: "#38bdf8", width: 2.5, markers: true, pts: pa.budgets.map((b, i) => [b, pa.lam8L[i]]) },
        { name: "λ*(B) · 3 线主线", color: "#f59e0b", dash: [5, 4], markers: true, pts: pa.budgets.map((b, i) => [b, pa.lam3L[i]]) }
      ], { logY: false, yMin: 100, yMax: 980, yDec: 0, xLabel: "应急预算 B (班/小时) → 运力影子价格 λ*" });
    }
  }

  function renderExp2Table() {
    const tbody = document.getElementById("exp2-table-body");
    tbody.innerHTML = "";
    const rows18 = DATA.tables.exp2.filter(r => r.NumLines === "18");
    for (const r of rows18) {
      const tr = document.createElement("tr");
      const gap = Number(r.RelGapOrErr);
      const tMs = Number(r.TimeMs);
      tr.innerHTML = `
        <td style="font-weight:700">${r.Solver}</td>
        <td class="mono" style="color:${gap < 1e-13 ? 'var(--accent-2)' : 'inherit'}">${gap.toExponential(2)}</td>
        <td class="mono">${Number(r.MaxFreqErr).toExponential(2)}</td>
        <td class="mono">${Number(r.KKTStationarity).toExponential(2)}</td>
        <td class="mono">${r.Iters}</td>
        <td class="mono" style="font-weight:700;color:${tMs < 15 ? 'var(--accent)' : 'inherit'}">${tMs.toFixed(2)}</td>
      `;
      tbody.appendChild(tr);
    }
  }

  // ==================== Event Bindings ====================
  document.getElementById("scenario-bar").addEventListener("click", e => {
    const btn = e.target.closest(".sc-btn");
    if (btn) selectScenario(btn.dataset.sc);
  });

  document.getElementById("btn-focus-core").addEventListener("click", focusCoreCorridor);
  document.getElementById("btn-fit-all").addEventListener("click", fitAllNetwork);
  document.getElementById("btn-zoom-in").addEventListener("click", () => zoomBy(0.78));
  document.getElementById("btn-zoom-out").addEventListener("click", () => zoomBy(1.28));
  document.getElementById("btn-toggle-labels").addEventListener("click", () => {
    showLabels = !showLabels;
    renderMap(currentScenario);
  });
  document.getElementById("btn-toggle-callouts").addEventListener("click", () => {
    showCallouts = !showCallouts;
    renderMap(currentScenario);
  });
  document.getElementById("btn-toggle-hud").addEventListener("click", () => {
    showHud = !showHud;
    updateMapHud(currentScenario);
  });

  document.getElementById("theme-toggle").addEventListener("click", () => {
    const cur = document.documentElement.getAttribute("data-theme");
    const next = cur === "dark" ? "light" : "dark";
    document.documentElement.setAttribute("data-theme", next);
    document.getElementById("theme-toggle").textContent = next === "dark" ? "☀ 浅色投影模式" : "☾ 深色指挥模式";
    renderMap(currentScenario);
    renderAllCharts();
    if (lastLiveDual) drawDualBars(lastLiveDual.res);
  });

  document.getElementById("dual-scope-group").addEventListener("click", e => {
    const btn = e.target.closest(".seg-btn");
    if (!btn) return;
    dualScope = Number(btn.dataset.scope);
    document.querySelectorAll("#dual-scope-group .seg-btn").forEach(b => b.classList.toggle("active", b === btn));
    runDualLab();
  });
  document.getElementById("slider-B").addEventListener("input", runDualLab);
  document.getElementById("slider-eta").addEventListener("input", runDualLab);

  document.getElementById("btn-sync-dual-map").addEventListener("click", () => {
    if (!lastLiveDual) return;
    const r = lastLiveDual.res;
    const customSc = {
      budgetB: lastLiveDual.B,
      scopeLabel: `${lastLiveDual.scope} 线`,
      objective: r.primalVal,
      systemAvgLoss: r.primalVal / 41708,
      transferExcess: SCENARIOS.faultBase.transferExcess,
      lineExcess: 0,
      totalExtraTrips: r.totalExtra,
      dispatchCost: r.totalExtra * lastLiveDual.eta,
      headways: r.headways,
      extraTripsByLine: r.extraTrips,
      lineLoads: SCENARIOS.faultBase.lineLoads,
      lineLoadRatio: SCENARIOS.faultBase.lineLoads.map((v, i) => v / ((850 * 60) / r.headways[i])),
      topTransfers: SCENARIOS.faultBase.topTransfers
    };
    document.querySelectorAll(".sc-btn").forEach(b => b.classList.remove("active"));
    renderMap("custom", customSc);
    updateTelemetry("custom", customSc);
    document.getElementById("sec-map").scrollIntoView({ behavior: "smooth" });
  });

  document.getElementById("ch4-metric-group").addEventListener("click", e => {
    const btn = e.target.closest(".seg-btn");
    if (!btn) return;
    ch4Metric = btn.dataset.metric;
    document.querySelectorAll("#ch4-metric-group .seg-btn").forEach(b => b.classList.toggle("active", b === btn));
    renderAllCharts();
  });
  document.getElementById("ch5-mode-group").addEventListener("click", e => {
    const btn = e.target.closest(".seg-btn");
    if (!btn) return;
    ch5Mode = btn.dataset.mode;
    document.querySelectorAll("#ch5-mode-group .seg-btn").forEach(b => b.classList.toggle("active", b === btn));
    renderAllCharts();
  });
  document.getElementById("pareto-mode-group").addEventListener("click", e => {
    const btn = e.target.closest(".seg-btn");
    if (!btn) return;
    paretoMode = btn.dataset.mode;
    document.querySelectorAll("#pareto-mode-group .seg-btn").forEach(b => b.classList.toggle("active", b === btn));
    renderAllCharts();
  });

  window.addEventListener("resize", () => {
    renderAllCharts();
    if (lastLiveDual) drawDualBars(lastLiveDual.res);
  });

  // Boot
  focusCoreCorridor();
  selectScenario("course8L");
  runDualLab();
  renderAllCharts();
  renderExp2Table();
})();
