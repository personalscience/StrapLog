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
N = {"1111":"261111-2118-sleep_2026-11-11","1112":"261112-2122-sleep_2026-11-12","1113":"261113-2159-sleep_2026-11-13",
     "1114":"261114-2110-sleep_2026-11-14","1115":"261115-2104-sleep_2026-11-15","1116":"261116-2115-sleep_2026-11-16","1117":"261117-2125-sleep_2026-11-17","1118":"261118-2122-sleep_2026-11-18","1119":"261119-2119-sleep_2026-11-19","1121":"/Users/sprague/dev/iOS Projects/StrapLog/tools/overnight_compare/work/cmp/h10_1121"}  # 1121: marked copy of the H10 file (evening BaroShift end + lights_out at 21:31 added)
ring = pd.read_csv("cmp/ring.csv"); ring = ring[~ring.live]
ts = lambda s: int(pd.Timestamp(s).timestamp() * 1000)
def win(t, x, lo, hi, minb=0.6):
    m = (t >= lo) & (t < hi); raw = x[m]
    if raw.size < minb * (hi - lo) / 1000: return dict(hr=np.nan, rmssd=np.nan, sdnn=np.nan)
    td = time_domain(clean_rr(raw, 0.2)); return dict(hr=60000/td["mean_rr_ms"], rmssd=td["rmssd_ms"], sdnn=td["sdnn_ms"])
HR, HV, NI = [], [], []
for n, f in N.items():
    R = cs.load(I/f"{f}.sqlite"); t = cs.rebuild_times(R["beats"]); x = R["beats"]["rr_ms"].to_numpy()
    segs = cs.segments(R["events"], R["t0"], R["t1"]); sp, up = segs["sleep"], segs["_upright"]
    lo, hi = sp[0]
    hae = json.load(open(f"cmp/hae_{n}.json"))["data"]["metrics"]
    for d in next(m for m in hae if m["name"] == "heart_rate")["data"]:
        if "Watch" not in d["source"]: continue
        c = ts(d["date"])
        if lo <= c <= hi and cs.in_segment([c], sp, up)[0]:
            HR.append(dict(night=n, dev="watch", t=c, dev_v=d["Avg"], h10=win(t, x, c-10000, c, 0.5)["hr"]))
    rr = ring[(ring.sample_time_ms >= lo) & (ring.sample_time_ms <= hi)]
    for _, s in rr.iterrows():
        c = s.sample_time_ms
        if not cs.in_segment([c], sp, up)[0]: continue
        w = win(t, x, c - 15*60e3, c + 15*60e3)
        if s.metric_type == "heart_rate": HR.append(dict(night=n, dev="ring", t=c, dev_v=s.value, h10=w["hr"]))
        if s.metric_type == "hrv_rmssd": HV.append(dict(night=n, dev="ring", t=c, dev_v=s.value, h10=w["rmssd"]))
    for d in next(m for m in hae if m["name"] == "heart_rate_variability")["data"]:
        if "Watch" not in d["source"]: continue
        bt = np.array([b["date"] for b in d["heartbeatSeries"]]) * 1000
        if not (lo <= bt[0] and bt[-1] <= hi): continue
        gap = np.array([b["precededByGap"] for b in d["heartbeatSeries"]]); ibi = np.diff(bt); ok = ~gap[1:]
        dd = np.diff(ibi); okd = ok[1:] & ok[:-1]
        w = win(t, x, bt[0], bt[-1], 0.5)
        HV.append(dict(night=n, dev="watch", t=ts(d["date"]), dev_v=np.sqrt(np.mean(dd[okd]**2)), h10=w["rmssd"],
                       sdnn_dev=d["qty"], sdnn_h10=w["sdnn"]))
    # whole-night
    m = cs.in_segment(t, sp, up); td = time_domain(clean_rr(x[m], 0.2))
    rh = rr[rr.metric_type == "heart_rate"].value; rv = rr[rr.metric_type == "hrv_rmssd"].value
    NI.append(dict(night=n, hours=(hi-lo)/3.6e6, h10_hr=60000/td["mean_rr_ms"], ring_hr=rh.mean(), h10_rmssd=td["rmssd_ms"],
                   ring_rmssd=rv.mean() if len(rv) else np.nan, n_ring=len(rh)))
HR, HV, NI = pd.DataFrame(HR), pd.DataFrame(HV), pd.DataFrame(NI)
wv = HV[HV.dev == "watch"].groupby("night").dev_v.mean().rename("watch_rmssd_mean"); wh = HV[HV.dev=="watch"].groupby("night").h10.mean().rename("h10_at_watch_windows")
NI = NI.set_index("night").join([wv, wh]); NI["watch_hr"] = HR[HR.dev=="watch"].groupby("night").dev_v.mean()
HR.to_csv("all_hr.csv", index=False); HV.to_csv("all_hrv.csv", index=False); NI.to_csv("all_nights.csv")
def ag(df):
    d = (df.dev_v - df.h10).dropna(); x = df.loc[d.index]
    return pd.Series(dict(n=len(d), bias=d.mean(), loa=1.96*d.std(), mae=d.abs().mean(), mape=100*(d.abs()/x.h10).mean(),
                          w2=100*(d.abs()<=2).mean(), w5=100*(d.abs()<=5).mean(), r=np.corrcoef(x.dev_v, x.h10)[0,1]))
pd.set_option("display.width", 220)
print("HR, per device per night"); print(HR.groupby(["dev","night"]).apply(ag).round(2).to_string())
print("HR, pooled"); print(HR.groupby("dev").apply(ag).round(2).to_string())
good = HR[~((HR.dev=="ring") & HR.night.isin(["1111","1114"]))]
print("HR pooled, ring excl 1111/1114"); print(good.groupby("dev").apply(ag).round(2).to_string())
print("RMSSD per device per night"); print(HV.groupby(["dev","night"]).apply(ag).round(2).to_string())
print("RMSSD pooled"); print(HV.groupby("dev").apply(ag).round(2).to_string())
print("Nights"); print(NI.round(1).to_string())
