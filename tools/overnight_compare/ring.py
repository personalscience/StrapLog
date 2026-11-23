# /// script
# dependencies = ["straplog>=0.3", "numpy", "pandas", "matplotlib"]
# ///
import sys, json
from pathlib import Path
import numpy as np, pandas as pd
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parents[1]))
import compare_straps as cs
from straplog.hrv import clean_rr, time_domain
I = Path.home()/"Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents"
NIGHTS = ["261111-2118-sleep_2026-11-11","261112-2122-sleep_2026-11-12","261113-2159-sleep_2026-11-13",
          "261114-2110-sleep_2026-11-14","261115-2104-sleep_2026-11-15","261116-2115-sleep_2026-11-16"]
r = pd.read_csv("cmp/ring.csv"); r = r[~r.live]
H = {}
for f in NIGHTS:
    R = cs.load(I/f"{f}.sqlite"); t = cs.rebuild_times(R["beats"]); x = R["beats"]["rr_ms"].to_numpy()
    segs = cs.segments(R["events"], R["t0"], R["t1"])
    H[f[:6]] = (t, x, R["t0"], R["t1"], segs["sleep"], segs["_upright"])
def h10(t, x, lo, hi):
    m = (t >= lo) & (t < hi); raw = x[m]
    if raw.size < 0.6 * (hi - lo) / 1000: return np.nan, np.nan  # need ≥0.6 beats/s
    c = clean_rr(raw, 0.2); td = time_domain(c)
    return 60000 / td["mean_rr_ms"], td["rmssd_ms"]
rows = []
for _, s in r[r.metric_type.isin(["heart_rate", "hrv_rmssd"])].iterrows():
    T = s.sample_time_ms
    for k, (t, x, t0, t1, sp, up) in H.items():
        if t0 + 30*60e3 <= T <= t1 - 30*60e3:
            row = dict(night=k, T=T, metric=s.metric_type, ring=s.value,
                       sleep=bool(cs.in_segment([T], sp, up)[0]))
            # candidate windows (minutes relative to timestamp)
            for name, (a, b) in {"prev30": (-30, 0), "next30": (0, 30), "c5": (-2.5, 2.5), "prev5": (-5, 0), "next5": (0, 5), "c30": (-15, 15)}.items():
                hr, rm = h10(t, x, T + a*60e3, T + b*60e3)
                row[name] = hr if s.metric_type == "heart_rate" else rm
            rows.append(row)
D = pd.DataFrame(rows); D.to_csv("ring_vs_h10.csv", index=False)
print(D.groupby(["night", "metric"]).size().unstack())
for m in ["heart_rate", "hrv_rmssd"]:
    x = D[(D.metric == m) & D.sleep]
    print(f"\n{m} (sleep, n={len(x)}): which H10 window does the ring value match?")
    for w in ["prev30", "next30", "c30", "prev5", "next5", "c5"]:
        d = (x.ring - x[w]).dropna()
        print(f"  {w:7s} n={len(d):3d} bias={d.mean():+6.2f} LoA=±{1.96*d.std():5.2f} MAE={d.abs().mean():5.2f} r={np.corrcoef(x.ring[d.index], x[w][d.index])[0,1]:.3f}")
