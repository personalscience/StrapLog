# /// script
# requires-python = ">=3.11"
# dependencies = ["straplog>=0.3", "numpy", "pandas", "matplotlib"]
# ///
import sys, json
from pathlib import Path
import numpy as np, pandas as pd
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parents[1]))
import compare_straps as cs
from straplog.hrv import clean_rr, time_domain

I = Path.home()/"Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents"
S = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
NIGHTS = {"1113": "261113-2159-sleep_2026-11-13", "1116": "261116-2115-sleep_2026-11-16", "1118": "261118-2122-sleep_2026-11-18", "1119": "261119-2119-sleep_2026-11-19", "1121": "/Users/sprague/dev/iOS Projects/StrapLog/tools/overnight_compare/work/cmp/h10_1121"}  # 1121: marked copy of the H10 file (evening BaroShift end + lights_out at 21:31 added)

def ts(s): return int(pd.Timestamp(s).timestamp() * 1000)

def hr_at(t, rr, c, half=5000):
    m = (t >= c - half) & (t <= c + half)
    return 60000 / rr[m].mean() if m.sum() >= 3 else np.nan

rows_hr, rows_hrv = [], []
for n, ref in NIGHTS.items():
    R, T = cs.load(I/f"{ref}.sqlite"), cs.load(S/f"cmp/band_{n}.sqlite")
    rt, rr = cs.rebuild_times(R["beats"]), R["beats"]["rr_ms"].to_numpy()
    tt, tr = cs.rebuild_times(T["beats"]), T["beats"]["rr_ms"].to_numpy()
    t0, t1 = max(R["t0"], T["t0"]) + 60_000, min(R["t1"], T["t1"]) - 60_000
    tt = tt - cs.xcorr_lag(rt, rr, tt, tr, t0, t1)
    segs = cs.segments(R["events"], t0, t1); up = segs["_upright"]; sp = segs["sleep"]
    hae = json.load(open(S/f"cmp/hae_{n}.json"))["data"]["metrics"]
    hrm = next(m for m in hae if m["name"] == "heart_rate")["data"]
    hvm = next(m for m in hae if m["name"] == "heart_rate_variability")["data"]
    for d in hrm:
        if "Watch" not in d["source"]: continue
        c = ts(d["date"])
        if not (t0 <= c <= t1): continue
        # Watch spot HR: compare against H10/armband mean over the preceding 10 s and ±5 s; keep both
        rows_hr.append(dict(night=n, t=c, sleep=bool(cs.in_segment([c], sp, up)[0]), watch=d["Avg"],
                            h10=hr_at(rt, rr, c), band=hr_at(tt, tr, c),
                            h10_prev=hr_at(rt, rr, c - 5000), band_prev=hr_at(tt, tr, c - 5000)))
    for d in hvm:
        if "Watch" not in d["source"]: continue
        hb = d.get("heartbeatSeries") or []
        bt = np.array([b["date"] for b in hb]) * 1000
        gap = np.array([b["precededByGap"] for b in hb])
        ibi = np.diff(bt); ok = ~gap[1:]
        w_ibi = ibi[ok]
        lo, hi = bt[0], bt[-1]
        if not (t0 <= lo and hi <= t1): continue
        row = dict(night=n, t=ts(d["date"]), watch_sdnn_reported=d["qty"], n_watch_beats=len(bt),
                   watch_rmssd=np.sqrt(np.mean(np.diff(ibi)[ok[1:] & ok[:-1]] ** 2)) if ok.sum() > 3 else np.nan,
                   watch_sdnn=np.std(w_ibi, ddof=1), watch_hr=60000 / w_ibi.mean())
        for lab, t, x in (("h10", rt, rr), ("band", tt, tr)):
            m = (t >= lo) & (t <= hi); raw = x[m]
            td = time_domain(raw) if raw.size > 10 else {}
            row |= {f"{lab}_n": raw.size, f"{lab}_rmssd": td.get("rmssd_ms"), f"{lab}_sdnn": td.get("sdnn_ms"),
                    f"{lab}_hr": 60000 / raw.mean() if raw.size else np.nan}
        # beat-level: watch beat times vs H10 beat times (constant pulse-transit offset removed)
        j = np.clip(np.searchsorted(rt, bt), 1, len(rt) - 1)
        near = np.where(np.abs(rt[j-1] - bt) < np.abs(rt[j] - bt), j - 1, j)
        off = np.median(bt - rt[near])
        j = np.clip(np.searchsorted(rt, bt - off), 1, len(rt) - 1)
        near = np.where(np.abs(rt[j-1] - (bt - off)) < np.abs(rt[j] - (bt - off)), j - 1, j)
        resid = bt - off - rt[near]
        row |= dict(watch_offset_ms=off, watch_beat_jitter_ms=np.median(np.abs(resid)),
                    watch_beats_within_30ms=100 * np.mean(np.abs(resid) <= 30))
        rows_hrv.append(row)

H = pd.DataFrame(rows_hr); V = pd.DataFrame(rows_hrv)
H.to_csv(S/"three_way_hr.csv", index=False); V.to_csv(S/"three_way_hrv.csv", index=False)
pd.set_option("display.width", 250); pd.set_option("display.max_columns", 40)
def agree(a, b):
    m = a.notna() & b.notna(); d = (b - a)[m]
    return f"n={m.sum()} bias={d.mean():+.2f} LoA=±{1.96*d.std():.2f} MAE={d.abs().mean():.2f} within±2={100*(d.abs()<=2).mean():.0f}% within±5={100*(d.abs()<=5).mean():.0f}%"
for scope, h in (("all", H), ("sleep", H[H.sleep])):
    for n in ["1113", "1116", "1118", "1119", "1121", None]:
        x = h if n is None else h[h.night == n]
        print(scope, n or "both", "| Watch vs H10 (±5s):", agree(x.h10, x.watch), "| prev10s:", agree(x.h10_prev, x.watch))
        print(scope, n or "both", "| band vs H10 (same instants):", agree(x.h10, x.band))
print(V.round(1).to_string())
