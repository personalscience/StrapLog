import pandas as pd, numpy as np, json
hr = pd.read_csv("all_hr.csv").dropna(); hr["e"] = hr.dev_v - hr.h10
tw = pd.read_csv("three_way_hr.csv"); tw = tw[tw.sleep].dropna(subset=["band_prev","h10_prev"])
tw["e"] = tw.band_prev - tw.h10_prev
print("band same moments", len(tw), tw.e.mean().round(2), (1.96*tw.e.std()).round(2), (tw.e.abs()<=2).mean().round(3))
w = (tw.watch - tw.h10_prev); print("watch same", w.mean().round(2), (1.96*w.std()).round(2))
print(hr.groupby("dev").e.describe().round(1))
hv = pd.read_csv("all_hrv.csv"); rg = hv[hv.dev=="ring"].dropna(subset=["h10"]).copy(); rg["e"] = rg.dev_v - rg.h10
wi = pd.read_csv("watch_ibi.csv"); wi = wi[wi.mae < 50].copy(); wi["e"] = wi.watch - wi.h10
print(rg.e.describe().round(1), wi.e.describe().round(1))
r1 = lambda v: round(float(v), 1)
O = {"hr": {}, "rm": {}}
for _, r in hr.iterrows(): O["hr"].setdefault(str(int(r.night)), {}).setdefault(r.dev, []).append([int(r.t/1000), r1(r.dev_v), r1(r.h10)])
for _, r in tw.iterrows(): O["hr"].setdefault(str(int(r.night)), {}).setdefault("band", []).append([int(r.t/1000), r1(r.band_prev), r1(r.h10_prev)])
for _, r in rg.iterrows(): O["rm"].setdefault(str(int(r.night)), {}).setdefault("ring", []).append([int(r.t/1000), r1(r.dev_v), r1(r.h10)])
for _, r in wi.iterrows(): O["rm"].setdefault(str(int(r.night)), {}).setdefault("watch", []).append([int(r.t/1000), r1(r.watch), r1(r.h10)])
json.dump(O, open("errs.json", "w"), separators=(",", ":")); print(len(open("errs.json").read()))
