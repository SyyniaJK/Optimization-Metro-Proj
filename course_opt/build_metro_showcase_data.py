"""Build lightweight, topology-snapped 18-line Chinese Shanghai Metro geometry + optimization data for docs/data.js.

Fixes both off-track station dots AND clumped multi-platform circles:
- Same-name platforms within 24 SVG units are merged into ONE canonical interchange hub (hx, hy).
- Every track edge endpoint connected to a merged hub is smoothly snapped to (hx, hy),
  so all lines converge cleanly into ONE crisp station circle (zero floating dots, zero stacked blobs).
- Same-name out-of-station stations farther than 24 units apart (e.g., L2 vs L14 浦东南路 at 30.6u)
  remain separate single-line nodes, each dead-center on its own track.
"""
import csv
import json
import math
import os


def perp_dist(pt, a, b):
    dx = b[0] - a[0]
    dy = b[1] - a[1]
    if dx == 0 and dy == 0:
        return math.hypot(pt[0] - a[0], pt[1] - a[1])
    t = max(0.0, min(1.0, ((pt[0] - a[0]) * dx + (pt[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(pt[0] - (a[0] + t * dx), pt[1] - (a[1] + t * dy))


def rdp(pts, eps=2.0):
    if len(pts) <= 2:
        return pts
    dmax = 0.0
    idx = 0
    for i in range(1, len(pts) - 1):
        d = perp_dist(pts[i], pts[0], pts[-1])
        if d > dmax:
            dmax = d
            idx = i
    if dmax > eps:
        left = rdp(pts[: idx + 1], eps)
        right = rdp(pts[idx:], eps)
        return left[:-1] + right
    return [pts[0], pts[-1]]


def read_csv_rows(path):
    with open(path, "r", encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def cluster_platforms(entries, max_dist=24.0):
    """Single-linkage clustering of same-name station platforms within max_dist."""
    clusters = []
    for e in entries:
        placed = []
        for ci, cl in enumerate(clusters):
            if any(math.hypot(e["x"] - m["x"], e["y"] - m["y"]) <= max_dist for m in cl):
                placed.append(ci)
        if not placed:
            clusters.append([e])
        else:
            base = placed[0]
            clusters[base].append(e)
            for ci in reversed(placed[1:]):
                clusters[base].extend(clusters.pop(ci))
    return clusters


def main():
    repo = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    net_path = os.path.join(repo, "Metro", "metro-web", "dist", "network.json")
    metrics_path = os.path.join(repo, "output", "course_opt", "showcase_metrics.json")
    out_dir = os.path.join(repo, "docs")
    os.makedirs(out_dir, exist_ok=True)

    with open(net_path, "r", encoding="utf-8") as f:
        raw_net = json.load(f)
    with open(metrics_path, "r", encoding="utf-8") as f:
        metrics = json.load(f)

    valid_ids = {str(i) for i in range(1, 19)}

    # Pass 1: Collect all platforms across Lines 1..18 grouped by station name
    by_name = {}
    raw_lines = []
    for line in raw_net["lines"]:
        if line["id"] not in valid_ids:
            continue
        lnum = int(line["id"])
        raw_lines.append((lnum, line))
        for st in line["stations"]:
            by_name.setdefault(st["name"], []).append({
                "sid": st["id"],
                "line": lnum,
                "name": st["name"],
                "x": float(st["x"]),
                "y": float(st["y"]),
            })
    raw_lines.sort(key=lambda t: t[0])

    # Pass 2: Build canonical snapped nodes (one per close cluster!)
    # Map (lineNum, sid) -> canonical node index
    key_to_node = {}
    station_nodes = []
    hubs = {}  # primary hub per station name (for heat rings & labels)

    for name, entries in by_name.items():
        clusters = cluster_platforms(entries, max_dist=24.0)
        best_cluster_node = None
        best_cluster_size = -1
        for cl in clusters:
            cx = round(sum(m["x"] for m in cl) / len(cl), 1)
            cy = round(sum(m["y"] for m in cl) / len(cl), 1)
            lnums = sorted(set(m["line"] for m in cl))
            node_idx = len(station_nodes)
            node = {
                "id": f"n{node_idx}",
                "name": name,
                "x": cx,
                "y": cy,
                "lines": lnums,
            }
            station_nodes.append(node)
            for m in cl:
                key_to_node[(m["line"], m["sid"])] = node
            if len(lnums) > best_cluster_size:
                best_cluster_size = len(lnums)
                best_cluster_node = node
        hubs[name] = best_cluster_node

    # Pass 3: Snap every edge endpoint cleanly onto its canonical node (cx, cy)
    lines_out = []
    xs, ys = [], []
    for n in station_nodes:
        xs.append(n["x"])
        ys.append(n["y"])

    for lnum, line in raw_lines:
        edges_out = []
        for ed in line["edges"]:
            node_a = key_to_node.get((lnum, ed["a"]))
            node_b = key_to_node.get((lnum, ed["b"]))
            if not node_a or not node_b:
                continue

            pts = [[float(p[0]), float(p[1])] for p in ed["points"]]
            # Orient pts so pts[0] is closest to node_a and pts[-1] closest to node_b
            d_normal = math.hypot(pts[0][0] - node_a["x"], pts[0][1] - node_a["y"]) + \
                       math.hypot(pts[-1][0] - node_b["x"], pts[-1][1] - node_b["y"])
            d_rev = math.hypot(pts[0][0] - node_b["x"], pts[0][1] - node_b["y"]) + \
                    math.hypot(pts[-1][0] - node_a["x"], pts[-1][1] - node_a["y"])
            if d_rev < d_normal:
                pts.reverse()

            # Simplify interior polyline first, then cleanly snap exact endpoints onto canonical hubs
            pts = rdp(pts, eps=2.2)
            # Drop any interior vertices closer than 10u to a snapped hub so lines enter straight without tiny hooks
            interior = []
            for p in pts[1:-1]:
                da = math.hypot(p[0] - node_a["x"], p[1] - node_a["y"])
                db = math.hypot(p[0] - node_b["x"], p[1] - node_b["y"])
                if da > 12.0 and db > 12.0:
                    interior.append([round(p[0], 1), round(p[1], 1)])
            snapped = [[node_a["x"], node_a["y"]]] + interior + [[node_b["x"], node_b["y"]]]

            is_fault = (lnum == 2) and ({node_a["name"], node_b["name"]} == {"人民广场", "南京东路"})
            edges_out.append({
                "a": node_a["name"],
                "b": node_b["name"],
                "fault": is_fault,
                "pts": snapped,
            })

        lines_out.append({
            "num": lnum,
            "name": f"{lnum}号线",
            "color": line["color"],
            "edges": edges_out,
        })

    pad = 80
    bbox = [round(min(xs) - pad, 1), round(min(ys) - pad, 1),
            round(max(xs) - min(xs) + 2 * pad, 1), round(max(ys) - min(ys) + 2 * pad, 1)]

    out_dir_csv = os.path.join(repo, "output", "course_opt")
    payload = {
        "bbox": bbox,
        "lines": lines_out,
        "hubs": hubs,
        "stationNodes": station_nodes,
        "metrics": metrics,
        "tables": {
            "exp1": read_csv_rows(os.path.join(out_dir_csv, "exp1_ch5_nlsq.csv")),
            "exp2": read_csv_rows(os.path.join(out_dir_csv, "exp2_solver_benchmark.csv")),
            "exp3": read_csv_rows(os.path.join(out_dir_csv, "exp3_mainline_comparison.csv")),
            "exp4": read_csv_rows(os.path.join(out_dir_csv, "exp4_surge_stress_test.csv")),
            "exp5": read_csv_rows(os.path.join(out_dir_csv, "exp5_dual_shadow_pareto.csv")),
        },
    }

    js_path = os.path.join(out_dir, "data.js")
    raw_js = "window.METRO_OPT_DATA = " + json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + ";\n"
    with open(js_path, "w", encoding="utf-8") as f:
        f.write(raw_js)
    print(f"Wrote {js_path} ({len(raw_js)/1024:.1f} KB), {len(lines_out)} lines, {len(station_nodes)} snapped station nodes")


if __name__ == "__main__":
    main()
