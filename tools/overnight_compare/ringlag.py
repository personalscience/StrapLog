# /// script
# dependencies = ["straplog>=0.3", "numpy", "pandas", "matplotlib"]
# ///
import sys
from pathlib import Path
import numpy as np, pandas as pd
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parents[1]))
import compare_straps as cs
I = Path.home()/"Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents"
NIGHTS = ["261111-2118-sleep_2026-11-11","261112-2122-sleep_2026-11-12","261113-2159-sleep_2026-11-13",
          "261114-2110-sleep_2026-11-14","261115-2104-sleep_2026-11-15","261116-2115-sleep_2026-11-16"]
r = pd.read_csv("cmp/ring.csv"); r = r[~r.live & (r.metric_type == "heart_rate")]
# H10 HR on 1-min grid across all nights
g = []
for f in NIGHTS:
    R = cs.load(I/f"{f}.sqlite"); t = cs.rebuild_times(R["beats"]); x = R["beats"]["rr_ms"].to_numpy()
    s = pd.Series(60000 / x, index=pd.to_datetime(t, unit="ms")).resample("1min").median()
    g.append(s)
G = pd.concat(g).sort_index(); G = G[~G.index.duplicated()]
def score(lag_min, win=5):
    T = pd.to_datetime(r.sample_time_ms + lag_min * 60e3, unit="ms")
    ref = [G[(G.index >= t - pd.Timedelta(minutes=win)) & (G.index < t + pd.Timedelta(minutes=win))].mean() for t in T]
    d = pd.DataFrame({"ring": r.value.values, "h10": ref}).dropna()
    return len(d), np.corrcoef(d.ring, d.h10)[0, 1], (d.ring - d.h10).abs().mean(), (d.ring - d.h10).mean()
for lag in list(range(-600, 601, 30)):
    n, c, mae, b = score(lag)
    print(f"lag {lag:+5d} min  n={n:3d}  r={c:+.3f}  MAE={mae:5.1f}  bias={b:+5.1f}")
