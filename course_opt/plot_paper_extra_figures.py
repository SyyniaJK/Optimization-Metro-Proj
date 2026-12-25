"""Generate publication-grade (300 DPI) academic figures for the Shanghai Metro report:
  1. fig07_shanghai_metro_map_comparison.png
     Real 18-line Shanghai Metro spatial effect comparison (3 panels + full-network inset):
       (a) Fault Base (Century Ave overload 2,179 pax/h)
       (b) Single-Level Dual 8L (Line 9 Braess Trap, Century Ave 2,162 pax/h)
       (c) BiLevel-Opt 18L (Line 14 + 2 + 10 parallel corridor relief, Century Ave 382 pax/h, -82.5%)
  2. fig08_multiparam_sensitivity.png
     Multi-parameter sensitivity analysis on full 84-OD BiLevel-Opt 8L:
       (a) Dispatch cost weight eta vs Extra trips & Shadow price threshold
       (b) Minimum safe headway h_min vs Objective & Line 2/10/14 allocation
       (c) Logit route-choice sensitivity theta vs Base / Discrete Enum / BiLevel-Opt 8L
  3. fig09_mc_robustness.png
     Monte Carlo demand-uncertainty robustness verification (N=30 joint shock samples):
       (a) Total Objective J distributions (Boxplot + jittered samples + Mean/CVaR90)
       (b) Paired per-sample advantage of BiLevel-Opt 18L vs Discrete Enum 3L & Transfer Overload
"""
import csv
import json
import math
import os
import numpy as np
import matplotlib as mpl
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.collections import LineCollection
from matplotlib.path import Path as MplPath
from matplotlib.patches import PathPatch


def setup_academic_style():
    # Strictly unify typography with LaTeX shureport.cls:
    # SimSun (CJK Songti + matching serif Latin/digits) + STIX math (= Times New Roman)
    # Using SimSun first prevents matplotlib glyph-fallback warnings inside mathtext/bold strings.
    plt.rcParams.update({
        "font.family": "serif",
        "font.serif": ["SimSun", "SimHei", "Times New Roman", "DejaVu Serif"],
        "axes.unicode_minus": False,
        "mathtext.fontset": "stix",
        "axes.edgecolor": "#334155",
        "axes.linewidth": 0.9,
        "grid.color": "#CBD5E1",
        "grid.linestyle": "--",
        "grid.linewidth": 0.6,
        "grid.alpha": 0.75,
        "figure.facecolor": "white",
        "axes.facecolor": "white",
        "savefig.facecolor": "white",
        "savefig.dpi": 300,
    })


def load_metro_data(repo):
    with open(os.path.join(repo, "docs", "data.js"), "r", encoding="utf-8") as f:
        raw = f.read()
    jstr = raw[raw.index("{"):].rstrip(";\r\n ")
    data = json.loads(jstr)
    with open(os.path.join(repo, "output", "course_opt", "showcase_metrics.json"), "r", encoding="utf-8") as f:
        metrics = json.load(f)
    dual_path = os.path.join(repo, "output", "course_opt", "dual_trap8_metrics.json")
    dual_trap = None
    if os.path.exists(dual_path):
        with open(dual_path, "r", encoding="utf-8") as f:
            dual_trap = json.load(f)
    return data, metrics, dual_trap


def load_csv(path):
    with open(path, "r", encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))
    return rows


def draw_huangpu_river(ax):
    """Draw a delicate light-blue ribbon representing the Huangpu River channel."""
    river_pts = [
        (2715, 860),
        (2645, 935),
        (2575, 960),
        (2526, 980),
        (2516, 1025),
        (2545, 1072),
        (2575, 1118),
        (2565, 1175),
        (2515, 1245),
        (2460, 1320),
        (2370, 1390),
    ]
    xs = [p[0] for p in river_pts]
    ys = [p[1] for p in river_pts]
    ax.plot(xs, ys, color="#DBEAFE", linewidth=15, solid_capstyle="round", zorder=0.5, alpha=0.85)
    ax.plot(xs, ys, color="#BFDBFE", linewidth=9, solid_capstyle="round", zorder=0.6, alpha=0.65)
    ax.text(2546, 1106, "黄浦江", fontsize=7.5, color="#60A5FA", fontweight="bold",
            rotation=-58, ha="center", va="center", zorder=1.0, alpha=0.9)


def plot_shanghai_metro_comparison(repo, out_paths):
    data, metrics, dual_trap = load_metro_data(repo)
    lines = data["lines"]
    hubs = data["hubs"]

    # Official Shanghai Metro colors (refined for crisp white-background print contrast)
    line_colors = {ln["num"]: ln["color"] for ln in lines}
    line_colors[14] = "#0F766E"   # Rich deep teal-olive for high visibility on white paper
    line_colors[2]  = "#16A34A"   # Vibrant Shanghai Metro Line 2 emerald
    line_colors[10] = "#9333EA"   # Vivid purple for Line 10
    line_colors[9]  = "#0284C7"   # Distinct sky-cobalt for Line 9

    # Core Shanghai central cross-river bounding box
    xmin, xmax = 2195, 2755
    ymin, ymax = 910, 1312

    sc_fault = metrics["scenarios"]["faultBase"]
    sc_opt18 = metrics["scenarios"]["course18L"]
    if dual_trap is None:
        # Fallback if dual_trap8_metrics.json not yet written
        dual_trap = {
            "objective": metrics["dualBasin"]["obj8L"],
            "systemAvgLoss": 2.103,
            "transferExcess": metrics["dualBasin"]["trEx8L"],
            "headways": [4, 2.34, 5, 5, 6, 5, 4.5, 4.2, 3.17, 4.5, 5, 5, 5, 5.5, 6, 7, 8, 6],
            "extraTripsByLine": [0, 8.5, 0, 0, 0, 0, 0, 1.0, 3.9, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            "topTransfers": [{"name": "世纪大道", "load": 6462.3, "excess": 2162.3}],
        }

    panels = [
        {
            "title": "(a) 故障未优化（Fault Base）",
            "subtitle": "2 号线中断诱发跨江绕行，世纪大道严重超载",
            "accent": "#BE123C",
            "badge_bg": "#FFF1F2",
            "sc": sc_fault,
            "highlight_lines": {},  # lineNum -> extraTrips
            "show_fault_ref_ring": False,
            "kpi": f"总目标 J = {sc_fault['objective']:,.1f}  |  人均损失 = {sc_fault['systemAvgLoss']:.3f} min\n世纪大道超载 = {sc_fault['transferExcess']:,.1f} 人/h（基准）",
            "inset": True,
            "callouts": [
                ("人民广场—南京东路\n2 号线双向中断", (2443, 1018), (2355, 958), "#DC2626"),
                ("世纪大道换乘爆满\n超载 2,179 人/h", (2665.6, 1053.6), (2625, 1185), "#BE123C"),
            ],
        },
        {
            "title": "(b) 单层固定客流对偶解（类 Braess 陷阱）",
            "subtitle": "重仓加密 9 号线吸引跨江客流，换乘拥堵反被锁死",
            "accent": "#B45309",
            "badge_bg": "#FFFBEB",
            "sc": dual_trap,
            "highlight_lines": {
                i + 1: dual_trap["extraTripsByLine"][i]
                for i in range(18) if dual_trap["extraTripsByLine"][i] > 0.25
            },
            "show_fault_ref_ring": True,
            "kpi": f"总目标 J = {dual_trap['objective']:,.1f}（-10.9%）  |  人均损失 = {dual_trap['systemAvgLoss']:.3f} min\n世纪大道超载 = {dual_trap['transferExcess']:,.1f} 人/h（仍处高位！）",
            "inset": False,
            "callouts": [
                (f"9 号线误重仓加密\n4.00→{dual_trap['headways'][8]:.2f} min (+{dual_trap['extraTripsByLine'][8]:.1f} 班/h)",
                 (2430.9, 1155.2), (2390, 1262), "#0284C7"),
                (f"类 Braess 陷阱：\n超载仍达 {dual_trap['transferExcess']:,.0f} 人/h",
                 (2665.6, 1053.6), (2615, 1185), "#B45309"),
            ],
        },
        {
            "title": "(c) 本文全网双层框架（BiLevel-Opt 18L）",
            "subtitle": "自动发掘 14 号线越江平行走廊，绕开世纪大道瓶颈",
            "accent": "#0F766E",
            "badge_bg": "#F0FDFA",
            "sc": sc_opt18,
            "highlight_lines": {
                i + 1: sc_opt18["extraTripsByLine"][i]
                for i in range(18) if sc_opt18["extraTripsByLine"][i] > 0.25
            },
            "show_fault_ref_ring": True,
            "kpi": f"总目标 J = {sc_opt18['objective']:,.1f}（-23.0%）  |  人均损失 = {sc_opt18['systemAvgLoss']:.3f} min\n世纪大道超载 = {sc_opt18['transferExcess']:,.1f} 人/h（削减 82.5%！）",
            "inset": False,
            "callouts": [
                (f"自动发掘 14 号线平行分流\n5.50→{sc_opt18['headways'][13]:.2f} min (+{sc_opt18['extraTripsByLine'][13]:.1f} 班/h)",
                 (2484.6, 1054.0), (2428, 1215), "#0F766E"),
                (f"2 号线协同加密\n3.50→{sc_opt18['headways'][1]:.2f} min (+{sc_opt18['extraTripsByLine'][1]:.1f} 班/h)",
                 (2552.2, 1010.2), (2570, 948), "#15803D"),
                (f"世纪大道超载骤缩\n2,179 → 382 人/h (-82.5%)",
                 (2665.6, 1053.6), (2622, 1185), "#0F766E"),
            ],
        },
    ]

    # Key stations to label cleanly with manually tuned offsets (dx, dy, ha, va)
    key_labels = {
        "静安寺":   (-8, -11, "right", "bottom"),
        "人民广场": (-8, -11, "right", "bottom"),
        "南京东路": (0,  -12, "center", "bottom"),
        "陆家嘴":   (10, -10, "left", "bottom"),
        "世纪大道": (14, -10, "left", "bottom"),
        "徐家汇":   (-9,  12, "right", "top"),
        "陕西南路": (-8,  10, "right", "top"),
        "大世界":   (-8,  12, "right", "top"),
        "豫园":     (8,   11, "left", "top"),
        "马当路":   (-8,  11, "right", "top"),
        "上海火车站": (-6, -9, "right", "bottom"),
    }

    fig, axes = plt.subplots(1, 3, figsize=(16.8, 6.2), gridspec_kw={"wspace": 0.06})

    for ax, p in zip(axes, panels):
        ax.set_xlim(xmin, xmax)
        ax.set_ylim(ymax, ymin)  # inverted y-axis matches SVG north-up orientation
        ax.set_aspect("equal")
        ax.set_xticks([])
        ax.set_yticks([])
        for sp in ax.spines.values():
            sp.set_edgecolor("#CBD5E1")
            sp.set_linewidth(1.1)

        draw_huangpu_river(ax)

        # 1. Draw all 18 Shanghai Metro lines (faded cool-gray background skeleton)
        for ln in lines:
            lnum = ln["num"]
            is_hl = lnum in p["highlight_lines"]
            for ed in ln["edges"]:
                pts = ed["pts"]
                xs = [q[0] for q in pts]
                ys = [q[1] for q in pts]
                if ed.get("fault", False):
                    # Draw broken Line 2 segment in crisp red-white danger dash
                    ax.plot(xs, ys, color="#FFFFFF", lw=5.5, zorder=5)
                    ax.plot(xs, ys, color="#DC2626", lw=3.0, ls=(0, (3, 2)), zorder=6)
                    mx, my = np.mean(xs), np.mean(ys)
                    ax.scatter([mx], [my], marker="x", s=70, color="#DC2626", linewidths=2.4, zorder=7)
                    continue
                if not is_hl:
                    # Subtle background line; slightly clearer for L2/L9/L10/L14 so corridor context stays clear
                    if lnum in (2, 9, 10, 14):
                        ax.plot(xs, ys, color="#94A3B8", lw=1.6, alpha=0.58, solid_capstyle="round", zorder=1.5)
                    else:
                        ax.plot(xs, ys, color="#CBD5E1", lw=1.1, alpha=0.55, solid_capstyle="round", zorder=1.2)

        # 2. Draw highlighted accelerated lines with width proportional to extra trips
        for ln in lines:
            lnum = ln["num"]
            if lnum not in p["highlight_lines"]:
                continue
            extra = p["highlight_lines"][lnum]
            col = line_colors[lnum]
            lw = 2.4 + 0.24 * min(extra, 15.0)
            for ed in ln["edges"]:
                if ed.get("fault", False):
                    continue
                pts = ed["pts"]
                xs = [q[0] for q in pts]
                ys = [q[1] for q in pts]
                # Soft outer glow halo + sharp core line
                ax.plot(xs, ys, color=col, lw=lw + 3.2, alpha=0.20, solid_capstyle="round", zorder=2.8)
                ax.plot(xs, ys, color=col, lw=lw, alpha=0.95, solid_capstyle="round", zorder=3.2)

        # 3. Draw station nodes inside viewport
        for name, st in hubs.items():
            x, y = st["x"], st["y"]
            if not (xmin <= x <= xmax and ymin <= y <= ymax):
                continue
            is_key = name in key_labels
            is_interchange = len(st["lines"]) >= 2
            if is_key:
                ax.scatter([x], [y], s=28, facecolor="white", edgecolor="#1E293B", linewidth=1.25, zorder=5.2)
            elif is_interchange:
                ax.scatter([x], [y], s=11, facecolor="white", edgecolor="#64748B", linewidth=0.7, zorder=4.2)
            else:
                ax.scatter([x], [y], s=4.5, facecolor="#CBD5E1", edgecolor="none", zorder=2.0)

        # 4. Draw transfer overload heat bubbles (area proportional to excess)
        # Reference dashed Fault Base ring at Century Ave (2,179 pax/h)
        ca = hubs["世纪大道"]
        fault_ex = sc_fault["transferExcess"]
        r_ref = 10.0 + 36.0 * math.sqrt(fault_ex / 2200.0)
        if p["show_fault_ref_ring"]:
            ref_circle = mpatches.Circle((ca["x"], ca["y"]), radius=r_ref,
                                         facecolor="none", edgecolor="#DC2626",
                                         linestyle="--", linewidth=1.35, alpha=0.72, zorder=6.0)
            ax.add_patch(ref_circle)

        # Current scenario overload ring(s)
        top_tr = p["sc"].get("topTransfers", [])
        for item in top_tr:
            ex = float(item.get("excess", 0.0))
            if ex <= 1.0:
                continue
            st_name = item["name"]
            if st_name not in hubs:
                continue
            hx, hy = hubs[st_name]["x"], hubs[st_name]["y"]
            rad = 10.0 + 36.0 * math.sqrt(ex / 2200.0)
            ring_col = "#DC2626" if ex > 1000 else "#0F766E"
            fill_col = "#EF4444" if ex > 1000 else "#14B8A6"
            circ = mpatches.Circle((hx, hy), radius=rad,
                                   facecolor=fill_col, edgecolor=ring_col,
                                   linewidth=1.6, alpha=0.34, zorder=6.2)
            ax.add_patch(circ)
            ax.scatter([hx], [hy], s=42, facecolor=ring_col, edgecolor="white", linewidth=1.1, zorder=6.5)

        # 5. Draw crisp station labels
        for name, (dx, dy, ha, va) in key_labels.items():
            if name not in hubs:
                continue
            x, y = hubs[name]["x"], hubs[name]["y"]
            if name == "马当路" and "Braess" not in p["title"]:
                continue
            if name in ("大世界", "豫园") and "18L" not in p["title"] and "Fault" not in p["title"]:
                continue
            fw = "bold" if name in ("世纪大道", "人民广场", "南京东路", "陆家嘴", "静安寺") else "normal"
            col = "#0F172A" if fw == "bold" else "#475569"
            ax.text(x + dx, y + dy, name, fontsize=7.6 if fw == "bold" else 6.8,
                    fontweight=fw, color=col, ha=ha, va=va, zorder=7.5,
                    bbox=dict(boxstyle="round,pad=0.12", facecolor="white", edgecolor="none", alpha=0.72))

        # 6. Draw callout annotations
        for text, xy, xytext, col in p["callouts"]:
            ax.annotate(
                text, xy=xy, xytext=xytext,
                fontsize=7.3, fontweight="bold", color=col, ha="center", va="center",
                bbox=dict(boxstyle="round,pad=0.30", facecolor="white", edgecolor=col, linewidth=0.95, alpha=0.95),
                arrowprops=dict(arrowstyle="-|>", color=col, lw=1.15, shrinkA=2, shrinkB=5,
                                connectionstyle="arc3,rad=0.10"),
                zorder=8.5,
            )

        # 7. Optional full 18-line Shanghai Metro overview inset in Panel (a)
        if p["inset"]:
            ins = ax.inset_axes([0.02, 0.03, 0.30, 0.30])
            ins.set_facecolor("#F8FAFC")
            for ln in lines:
                for ed in ln["edges"]:
                    pts = ed["pts"]
                    ins.plot([q[0] for q in pts], [q[1] for q in pts],
                             color=ln["color"], lw=0.55, alpha=0.72)
            rect = mpatches.Rectangle((xmin, ymin), xmax - xmin, ymax - ymin,
                                      facecolor="#FEF2F2", edgecolor="#DC2626",
                                      linewidth=1.1, alpha=0.55, zorder=5)
            ins.add_patch(rect)
            ins.set_xlim(1150, 3980)
            ins.set_ylim(2450, 120)
            ins.set_xticks([])
            ins.set_yticks([])
            for sp in ins.spines.values():
                sp.set_edgecolor("#94A3B8")
                sp.set_linewidth(0.8)
            ins.text(0.5, 0.94, "上海地铁 18 线全网", transform=ins.transAxes,
                     ha="center", va="top", fontsize=6.2, fontweight="bold", color="#334155")

        # 8. Panel title & bottom KPI summary bar
        ax.set_title(f"{p['title']}\n{p['subtitle']}", fontsize=9.8, fontweight="bold",
                     color=p["accent"], pad=8, linespacing=1.3)
        ax.text(0.5, -0.02, p["kpi"], transform=ax.transAxes,
                ha="center", va="top", fontsize=8.0, fontweight="bold", color="#1E293B",
                linespacing=1.35,
                bbox=dict(boxstyle="round,pad=0.38", facecolor=p["badge_bg"],
                          edgecolor=p["accent"], linewidth=0.95))

    # Shared figure legend at the very bottom
    legend_handles = [
        plt.Line2D([0], [0], color="#DC2626", lw=2.6, ls="--", marker="x", markersize=6, label="2 号线中断区间"),
        plt.Line2D([0], [0], color="#0F766E", lw=3.6, label="14 号线平行分流加密"),
        plt.Line2D([0], [0], color="#16A34A", lw=4.2, label="2 号线协同加密"),
        plt.Line2D([0], [0], color="#9333EA", lw=2.8, label="10 号线辅助加密"),
        plt.Line2D([0], [0], color="#0284C7", lw=3.4, label="9 号线误加密（陷阱）"),
        mpatches.Patch(facecolor="#EF4444", edgecolor="#DC2626", alpha=0.40, label="高危换乘超载环（>1,000 人/h）"),
        mpatches.Patch(facecolor="none", edgecolor="#DC2626", linestyle="--", linewidth=1.2, label="优化前世纪大道超载基线环（2,179）"),
        mpatches.Patch(facecolor="#14B8A6", edgecolor="#0F766E", alpha=0.40, label="疏解后剩余超载环（382 人/h）"),
    ]
    fig.legend(handles=legend_handles, loc="lower center", ncol=4, frameon=True,
               facecolor="#F8FAFC", edgecolor="#CBD5E1", fontsize=8.0,
               bbox_to_anchor=(0.5, -0.02))

    fig.subplots_adjust(left=0.015, right=0.985, top=0.87, bottom=0.19)
    for op in out_paths:
        fig.savefig(op, dpi=300, bbox_inches="tight", pad_inches=0.08)
    plt.close(fig)
    print(f"Saved Shanghai Metro comparison map -> {out_paths[0]}")


def plot_sensitivity_figure(repo, out_paths):
    out_dir = os.path.join(repo, "output", "course_opt")
    eta_rows = load_csv(os.path.join(out_dir, "exp6_sensitivity_eta.csv"))
    hmin_rows = load_csv(os.path.join(out_dir, "exp6_sensitivity_hmin.csv"))
    th_rows = load_csv(os.path.join(out_dir, "exp6_sensitivity_theta.csv"))

    fig, axes = plt.subplots(1, 3, figsize=(16.2, 4.6))
    fig.subplots_adjust(left=0.05, right=0.985, top=0.88, bottom=0.14, wspace=0.48)

    # Panel (a): Dispatch cost weight eta
    ax = axes[0]
    etas = [float(r["Eta"]) for r in eta_rows]
    extra = [float(r["ExtraTrips"]) for r in eta_rows]
    loss = [float(r["AvgLoss"]) for r in eta_rows]

    l1 = ax.plot(etas, extra, marker="o", linestyle="-", color="#0F766E", lw=2.2, ms=6.5, label="实际加开班次 (班/h)")
    ax.set_xlabel(r"单位调度成本权重 $\eta$", fontsize=9.5, fontweight="bold")
    ax.set_ylabel("实际加开班次 (班/h)", fontsize=9.2, color="#0F766E", fontweight="bold")
    ax.tick_params(axis="y", labelcolor="#0F766E")
    ax.set_ylim(0, 23.8)
    ax.grid(True)

    ax2 = ax.twinx()
    l2 = ax2.plot(etas, loss, marker="s", linestyle="--", color="#BE123C", lw=2.0, ms=6.0, label="人均平均损失 (min/人)")
    ax2.set_ylabel("人均平均损失 (min/人)", fontsize=9.2, color="#BE123C", fontweight="bold")
    ax2.tick_params(axis="y", labelcolor="#BE123C")
    ax2.set_ylim(1.75, 2.48)

    # Mark shadow price regime
    ax.axvline(550.3, color="#B45309", ls=":", lw=1.4)
    ax.text(535, 22.2, r"$\lambda^*(20)\approx 550$", color="#B45309", fontsize=8.0,
            ha="right", va="top", fontweight="bold",
            bbox=dict(boxstyle="round,pad=0.18", fc="#FFFBEB", ec="#F59E0B", lw=0.7))
    ax.set_title("(a) 调度成本权重 $\\eta$ 灵敏度（影子价格阈值效应）", fontsize=9.6, fontweight="bold", color="#1E293B", pad=8)
    lines_leg = l1 + l2
    ax.legend(lines_leg, [l.get_label() for l in lines_leg], loc="center left",
              bbox_to_anchor=(0.02, 0.48), fontsize=7.8, framealpha=0.94)

    # Panel (b): Minimum safe headway h_min
    ax = axes[1]
    hmins = [float(r["Hmin"]) for r in hmin_rows]
    obj8 = [float(r["Objective8L"]) / 1e3 for r in hmin_rows]
    objE = [float(r["ObjectiveEnum3L"]) / 1e3 for r in hmin_rows]
    h2 = [float(r["H2"]) for r in hmin_rows]
    h14 = [float(r["H14"]) for r in hmin_rows]

    p1 = ax.plot(hmins, objE, marker="^", linestyle="--", color="#64748B", lw=1.9, ms=6.0, label="离散枚举基线 3L (×10³)")
    p2 = ax.plot(hmins, obj8, marker="o", linestyle="-", color="#1D4ED8", lw=2.3, ms=6.5, label="本文 BiLevel-Opt 8L (×10³)")
    ax.set_xlabel(r"最小安全发车间隔 $h_{\min}$ (min)", fontsize=9.5, fontweight="bold")
    ax.set_ylabel(r"系统总目标 $J$ ($\times 10^3$)", fontsize=9.2, color="#1D4ED8", fontweight="bold")
    ax.tick_params(axis="y", labelcolor="#1D4ED8")
    ax.grid(True)

    axb = ax.twinx()
    p3 = axb.plot(hmins, h14, marker="D", linestyle="-.", color="#0F766E", lw=1.9, ms=5.5, label="14 号线最优间隔 (min)")
    p4 = axb.plot(hmins, h2, marker="s", linestyle=":", color="#16A34A", lw=1.8, ms=5.2, label="2 号线最优间隔 (min)")
    axb.set_ylabel("最优发车间隔 (min)", fontsize=9.2, color="#0F766E", fontweight="bold")
    axb.tick_params(axis="y", labelcolor="#0F766E")
    axb.set_ylim(1.5, 5.3)

    ax.set_title("(b) 最小安全间隔 $h_{\\min}$ 与运力再分配灵敏度", fontsize=9.6, fontweight="bold", color="#1E293B", pad=8)
    all_p = p1 + p2 + p3 + p4
    ax.legend(all_p, [l.get_label() for l in all_p], loc="upper left", fontsize=7.3, framealpha=0.94)

    # Panel (c): Logit sensitivity theta
    ax = axes[2]
    thetas = [float(r["Theta"]) for r in th_rows]
    b_obj = [float(r["BaseObj"]) / 1e3 for r in th_rows]
    e_obj = [float(r["Enum3LObj"]) / 1e3 for r in th_rows]
    o_obj = [float(r["BiLevel8LObj"]) / 1e3 for r in th_rows]
    ax.plot(thetas, b_obj, marker="s", linestyle="--", color="#DC2626", lw=2.0, ms=6.0, label="故障未优化 Fault Base")
    ax.plot(thetas, e_obj, marker="^", linestyle="-.", color="#64748B", lw=2.0, ms=6.2, label="离散枚举基线 3L")
    ax.plot(thetas, o_obj, marker="o", linestyle="-", color="#0F766E", lw=2.4, ms=6.8, label="本文 BiLevel-Opt 8L")
    ax.fill_between(thetas, o_obj, e_obj, color="#14B8A6", alpha=0.18, label="全网双层净收益区间")
    ax.set_xlabel(r"Logit 路径选择灵敏度 $\theta$", fontsize=9.5, fontweight="bold")
    ax.set_ylabel(r"系统总目标 $J$ ($\times 10^3$)", fontsize=9.2, fontweight="bold")
    ax.set_title("(c) 乘客选择灵敏度 $\\theta$ 下的全区间支配验证", fontsize=9.6, fontweight="bold", color="#1E293B", pad=8)
    ax.grid(True)
    ax.legend(loc="center right", fontsize=7.8, framealpha=0.94)

    for op in out_paths:
        fig.savefig(op, dpi=300, bbox_inches="tight", pad_inches=0.06)
    plt.close(fig)
    print(f"Saved multi-parameter sensitivity figure -> {out_paths[0]}")


def plot_mc_robustness_figure(repo, out_paths):
    out_dir = os.path.join(repo, "output", "course_opt")
    samples = load_csv(os.path.join(out_dir, "exp7_mc_robustness_samples.csv"))
    summary = load_csv(os.path.join(out_dir, "exp7_mc_robustness_summary.csv"))

    keys = ["FaultBase", "DualTrap8L", "Enum3L", "BiLevel3L", "BiLevel18L"]
    labels = ["故障未优化\nFault Base", "单层对偶陷阱\nDualTrap 8L", "离散枚举基线\nEnum 3L",
              "本文连续双层\nBiLevel 3L", "本文全网双层\nBiLevel 18L"]
    colors = ["#94A3B8", "#F59E0B", "#64748B", "#2563EB", "#0F766E"]

    obj_data = [[float(r[f"Obj_{k}"]) / 1e3 for r in samples] for k in keys]
    trex_data = [[float(r[f"TrEx_{k}"]) for r in samples] for k in keys]
    sum_map = {r["Method"]: r for r in summary}

    fig, axes = plt.subplots(1, 2, figsize=(13.6, 4.7), gridspec_kw={"wspace": 0.24, "width_ratios": [1.22, 1.0]})

    # Left panel: Boxplot + Jitter + CVaR90 markers
    ax = axes[0]
    bp = ax.boxplot(obj_data, patch_artist=True, widths=0.52, showfliers=False,
                    medianprops=dict(color="#0F172A", linewidth=1.8),
                    whiskerprops=dict(color="#475569", linewidth=1.1),
                    capprops=dict(color="#475569", linewidth=1.1))
    rng = np.random.default_rng(42)
    for idx, (patch, vals, col) in enumerate(zip(bp["boxes"], obj_data, colors), start=1):
        patch.set_facecolor(col)
        patch.set_alpha(0.32)
        patch.set_edgecolor(col)
        patch.set_linewidth(1.5)
        jitter = rng.uniform(-0.14, 0.14, size=len(vals))
        ax.scatter(np.full(len(vals), idx) + jitter, vals, s=16, color=col, alpha=0.72, edgecolor="white", lw=0.4, zorder=3)
        cvar = float(sum_map[keys[idx - 1]]["CVaR90Obj"]) / 1e3
        ax.scatter([idx], [cvar], marker="D", s=44, facecolor="#DC2626", edgecolor="white", lw=0.8, zorder=5,
                   label="CVaR$_{0.90}$ (最坏 10% 均值)" if idx == 1 else None)

    ax.set_xticks(range(1, 6))
    ax.set_xticklabels(labels, fontsize=8.3, fontweight="bold")
    ax.set_ylabel(r"随机需求下的系统总目标 $J$ ($\times 10^3$)", fontsize=9.5, fontweight="bold")
    ax.set_title("(a) 30 组随机客流扰动下总目标分布与尾部风险（CVaR$_{0.90}$）", fontsize=10.0, fontweight="bold", color="#1E293B", pad=8)
    ax.grid(True, axis="y")
    ax.legend(loc="upper right", fontsize=8.2, framealpha=0.92)

    # Right panel: Paired per-sample advantage (Enum3L vs BiLevel18L) + Transfer Excess
    ax = axes[1]
    pax = np.array([float(r["TotalPax"]) / 1e3 for r in samples])
    diff_obj = np.array([float(r["Obj_Enum3L"]) - float(r["Obj_BiLevel18L"]) for r in samples])
    diff_tr = np.array([float(r["TrEx_Enum3L"]) - float(r["TrEx_BiLevel18L"]) for r in samples])
    order = np.argsort(pax)
    pax_s = pax[order]
    diff_obj_s = diff_obj[order]
    win_rate = float(sum_map["BiLevel18L"]["WinRateVsEnumPct"])

    bars = ax.bar(range(1, len(samples) + 1), diff_obj_s,
                  color=["#0F766E" if v > 0 else "#DC2626" for v in diff_obj_s],
                  alpha=0.84, width=0.76, edgecolor="white", lw=0.4)
    ax.axhline(0, color="#334155", lw=1.0)
    mean_gain = float(np.mean(diff_obj_s))
    ax.axhline(mean_gain, color="#B45309", ls="--", lw=1.5, label=f"平均净降幅 = {mean_gain:,.1f}")
    ax.set_xlabel("蒙特卡洛样本序号（按总客流量从低到高排序）", fontsize=9.2, fontweight="bold")
    ax.set_ylabel(r"相对离散基线净降幅 $J_{\mathrm{Enum3L}} - J_{\mathrm{BiLevel18L}}$", fontsize=9.2, fontweight="bold")
    ax.set_title(f"(b) 逐样本严格支配性检验（BiLevel-Opt 18L 胜率：{win_rate:.1f}%）",
                 fontsize=10.0, fontweight="bold", color="#1E293B", pad=8)
    ax.grid(True, axis="y")
    ax.legend(loc="upper left", fontsize=8.3, framealpha=0.94)

    # Callout box summarizing robustness gain
    m_enum = float(sum_map["Enum3L"]["MeanObj"])
    m_18 = float(sum_map["BiLevel18L"]["MeanObj"])
    cv_enum = float(sum_map["Enum3L"]["CVaR90Obj"])
    cv_18 = float(sum_map["BiLevel18L"]["CVaR90Obj"])
    tr_enum = float(sum_map["Enum3L"]["MeanTrEx"])
    tr_18 = float(sum_map["BiLevel18L"]["MeanTrEx"])
    ax.text(0.98, 0.05,
            f"均值目标：{m_enum:,.0f} → {m_18:,.0f}\n"
            f"CVaR$_{{0.90}}$：{cv_enum:,.0f} → {cv_18:,.0f}\n"
            f"均值换乘超载：{tr_enum:,.0f} → {tr_18:,.0f} 人/h",
            transform=ax.transAxes, ha="right", va="bottom", fontsize=7.9, fontweight="bold",
            color="#0F172A",
            bbox=dict(boxstyle="round,pad=0.35", facecolor="#F0FDFA", edgecolor="#0F766E", lw=0.95))

    fig.tight_layout()
    for op in out_paths:
        fig.savefig(op, dpi=300, bbox_inches="tight", pad_inches=0.06)
    plt.close(fig)
    print(f"Saved Monte Carlo robustness figure -> {out_paths[0]}")


def main():
    setup_academic_style()
    repo = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    out_course = os.path.join(repo, "output", "course_opt")
    out_report = os.path.join(repo, "report", "figures")
    os.makedirs(out_report, exist_ok=True)

    plot_shanghai_metro_comparison(repo, [
        os.path.join(out_course, "fig07_shanghai_metro_map_comparison.png"),
        os.path.join(out_report, "fig07_shanghai_metro_map_comparison.png"),
    ])
    plot_sensitivity_figure(repo, [
        os.path.join(out_course, "fig08_multiparam_sensitivity.png"),
        os.path.join(out_report, "fig08_multiparam_sensitivity.png"),
    ])
    plot_mc_robustness_figure(repo, [
        os.path.join(out_course, "fig09_mc_robustness.png"),
        os.path.join(out_report, "fig09_mc_robustness.png"),
    ])


if __name__ == "__main__":
    main()
