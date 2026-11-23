# /// script
# dependencies = ["straplog>=0.3", "numpy", "pandas", "matplotlib"]
# ///
import sys, json
from pathlib import Path
import numpy as np, pandas as pd
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parents[1]))
import compare_straps as cs
I = Path.home()/"Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents"
NIGHTS = {"1113": "261113-2159-sleep_2026-11-13", "1116": "261116-2115-sleep_2026-11-16", "1118": "261118-2122-sleep_2026-11-18", "1119": "261119-2119-sleep_2026-11-19", "1121": "/Users/sprague/dev/iOS Projects/StrapLog/tools/overnight_compare/work/cmp/h10_1121"}  # 1121: marked copy of the H10 file (evening BaroShift end + lights_out at 21:31 added)
def best(w, x, xt, lo, hi):
    """slide watch IBI sequence over device RR sequence near the window; return IBI diffs at best shift"""
    m = (xt >= lo - 10000) & (xt <= hi + 10000); seq = x[m]
    best = None
    for k in range(0, len(seq) - len(w) + 1):
        d = w - seq[k:k+len(w)]
        s = np.nanmedian(np.abs(d))
        if best is None or s < best[0]: best = (s, d)
    return best[1] if best else np.array([np.nan])
out=[]
for n, ref in NIGHTS.items():
    R, T = cs.load(I/f"{ref}.sqlite"), cs.load(Path(f"cmp/band_{n}.sqlite"))
    rt, rr = cs.rebuild_times(R["beats"]), R["beats"]["rr_ms"].to_numpy()
    tt, tr = cs.rebuild_times(T["beats"]), T["beats"]["rr_ms"].to_numpy()
    for d in next(m for m in json.load(open(f"cmp/hae_{n}.json"))["data"]["metrics"] if m["name"]=="heart_rate_variability")["data"]:
        if "Watch" not in d["source"]: continue
        hb = d["heartbeatSeries"]; bt = np.array([b["date"] for b in hb])*1000
        gap = np.array([b["precededByGap"] for b in hb]); ibi = np.diff(bt); ibi[gap[1:]] = np.nan
        if bt[0] < max(R["t0"],T["t0"]) or bt[-1] > min(R["t1"],T["t1"]): continue
        dh = best(ibi, rr, rt, bt[0], bt[-1]); db = best(ibi, tr, tt, bt[0], bt[-1])
        f = lambda d: f"MAE {np.nanmean(np.abs(d)):5.1f} ms, ≤20ms {100*np.nanmean(np.abs(d)<=20):3.0f}%, gaps {np.isnan(d).sum()}"
        out.append((n, pd.Timestamp(d["date"]).strftime("%H:%M"), np.nanmean(np.abs(dh)), np.nanmean(np.abs(db))))
        print(n, pd.Timestamp(d["date"]).strftime("%H:%M"), "| Watch IBI vs H10:", f(dh), "| Watch IBI vs band:", f(db))
