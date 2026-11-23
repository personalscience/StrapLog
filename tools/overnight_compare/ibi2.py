# /// script
# dependencies = ["straplog>=0.3", "numpy", "pandas", "matplotlib"]
# ///
import sys, json
from pathlib import Path
import numpy as np, pandas as pd
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parents[1]))
import compare_straps as cs
I = Path.home()/"Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents"
N = {"1111":"261111-2118-sleep_2026-11-11","1112":"261112-2122-sleep_2026-11-12","1113":"261113-2159-sleep_2026-11-13",
     "1114":"261114-2110-sleep_2026-11-14","1115":"261115-2104-sleep_2026-11-15","1116":"261116-2115-sleep_2026-11-16","1117":"261117-2125-sleep_2026-11-17","1118":"261118-2122-sleep_2026-11-18","1119":"261119-2119-sleep_2026-11-19","1121":"/Users/sprague/dev/iOS Projects/StrapLog/tools/overnight_compare/work/cmp/h10_1121"}  # 1121: marked copy of the H10 file (evening BaroShift end + lights_out at 21:31 added)
OUT = []
rmssd = lambda a: np.sqrt(np.nanmean(np.diff(a)**2))
for n, f in N.items():
    R = cs.load(I/f"{f}.sqlite"); rt = cs.rebuild_times(R["beats"]); rr = R["beats"]["rr_ms"].to_numpy()
    for d in next(m for m in json.load(open(f"cmp/hae_{n}.json"))["data"]["metrics"] if m["name"]=="heart_rate_variability")["data"]:
        if "Watch" not in d["source"]: continue
        bt = np.array([b["date"] for b in d["heartbeatSeries"]])*1000
        if bt[0] < R["t0"] or bt[-1] > R["t1"]: continue
        ibi = np.diff(bt)
        m = (rt >= bt[0]-10000) & (rt <= bt[-1]+10000); seq = rr[m]
        best = min((np.median(np.abs(ibi - seq[k:k+len(ibi)])), k) for k in range(len(seq)-len(ibi)+1))
        h = seq[best[1]:best[1]+len(ibi)]; dif = ibi - h
        big = np.abs(dif) > 50
        OUT.append(dict(night=n, t=int(bt[0]), watch=rmssd(ibi), h10=rmssd(h), mae=np.abs(dif).mean()))
        print(n, pd.Timestamp(d["date"]).strftime("%H:%M"), f"median |d| {best[0]:5.1f}  MAE {np.abs(dif).mean():5.1f}  >50ms: {big.sum():2d}/{len(ibi)}  RMSSD watch {rmssd(ibi):5.1f} H10-matched {rmssd(h):5.1f}  H10 max-min {h.max()-h.min():.0f}")
pd.DataFrame(OUT).to_csv("watch_ibi.csv", index=False)
