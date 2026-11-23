# overnight_compare — H10 vs armband vs Apple Watch vs ring, overnight

Analysis behind the "Four Sensors Overnight" artifact (https://claude.ai/artifact/Bth5DkYpD9XVaWvmwxvdpk). The write-up is in the vault: `Projects/Personal Science/StrapLog/H10 vs BaroShift Armband — Overnight 261113.md`.

All scripts run with the working directory set to `work/`, which is gitignored because it holds personal health data. H10 recordings are read straight from the StrapLog iCloud folder. Everything else lives in `work/cmp/`.

## Inputs (`work/cmp/`)

- `band_MMDD.sqlite`: the ArmLog (CL837 armband) export for the night starting MM-DD.
- `hae_MMDD.json`: Health Auto Export `get_health_metrics` output for `heart_rate,heart_rate_variability`, 20:00 to 07:00 −0800, `aggregate:false`. If the MCP is down, use the curl fallback in the vault note `0 Summaries/Howto/Health Auto Export MCP.md`.
- `ring.csv`: all ring 7-day CSV exports merged, deduplicated on `(sample_time_ms, metric_type, live)`.
- `out_MMDD/`: `compare_straps.py` output for each armband night.

## Adding a night

1. Copy the armband export to `work/cmp/band_MMDD.sqlite`, save the HAE JSON as `work/cmp/hae_MMDD.json`, and merge the new ring CSV into `ring.csv`.
2. Add the night's H10 recording name to the `N`/`NIGHTS` dicts in `all3.py` and `ibi2.py` (all nights), and in `three_way.py` and `ibi.py` (armband nights only; `three_way.py` also has a loop list).
3. Run these from `work/`:
   ```
   uv run --script ../../compare_straps.py --ref <iCloud H10 sqlite> --test cmp/band_MMDD.sqlite --out cmp/out_MMDD
   uv run --script ../all3.py      # per-night HR/RMSSD vs H10 for Watch + ring -> all_hr.csv, all_hrv.csv
   uv run --script ../ibi2.py      # Watch HRV windows, beat-matched to H10 -> watch_ibi.csv
   uv run --script ../three_way.py # Watch HR + HRV windows vs H10 and armband -> three_way_*.csv
   uv run --script ../ibi.py       # Watch vs H10 vs armband beat errors in the Watch's windows
   uv run --with pandas python ../errs.py   # -> errs.json (strip-chart data for the page)
   ```
4. Update `work/three-sensors.html`. `work/patch10.py` is the template: it injects the new night into `const D` and `const E` and rewrites the text with assert-checked replacements. Run `node fake.js` for a smoke test, then republish to the same artifact URL.

`ring.py` and `ringlag.py` are the one-off ring timing checks (a lag scan from −10 h to +10 h peaked at 0).

## Gotchas

- A Watch HR sample's timestamp marks the end of its ~10 s measurement, so compare it with the H10's preceding 10 s.
- Beat-match Watch HRV windows to the H10 (`ibi2.py`). Don't compare them with an H10 time window: the 20% artifact filter strips real swings. Check for clipped intervals, as on 11-19 at 23:28.
- Night numbering on the page: Night 1 = 11-11 … Night 9 = 11-19, Night 10 = 11-21 (11-20 has no H10 recording).
- `compare_straps.py` ends the sleep period at the first `BaroShift start` after `lights_out` (or after the start, if there is no `lights_out`). On 11-21 a BaroShift session at 21:21 had no end marker, so every script reads a marked copy, `work/cmp/h10_1121.sqlite`, with `BaroShift end` + `lights_out` added at 21:31. Its sleep period is 21:31–03:11. `work/gaps_1121.py` lines up the Watch's gapped HRV samples run by run.
- `three_way.py` used to crash on a Watch HRV sample with gaps (mask length mismatch); fixed 11-22, no change to earlier nights' output.
