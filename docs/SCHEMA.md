# Schema (v6)

Source of truth: `Schema.migrations` in `Packages/StrapLogCore/Sources/StrapLogCore/Schema.swift`. Each `sql` block below is one migration, verbatim and in order; `SchemaTests.docsMatch` fails if they drift.

Times are **Unix epoch ms UTC**; `tz_offset_s` is the local offset at start, stored per recording. Local wall-clock = `ms/1000 + tz_offset_s`.

```sql
CREATE TABLE meta(
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
);
CREATE TABLE recording(
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  started_at_ms INTEGER NOT NULL,
  ended_at_ms INTEGER,
  tz_offset_s INTEGER NOT NULL,
  device_id TEXT,
  firmware TEXT,
  battery_start INTEGER,
  battery_end INTEGER,
  notes TEXT
);
CREATE TABLE notification(
  id INTEGER PRIMARY KEY,
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  received_at_ms INTEGER NOT NULL,
  hr_bpm INTEGER NOT NULL,
  contact INTEGER,
  n_rr INTEGER NOT NULL
);
CREATE INDEX notification_by_recording ON notification(recording_id, received_at_ms);
CREATE TABLE beat(
  id INTEGER PRIMARY KEY,
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  notification_id INTEGER NOT NULL REFERENCES notification(id) ON DELETE CASCADE,
  idx INTEGER NOT NULL,
  rr_1024 INTEGER NOT NULL,
  rr_ms REAL NOT NULL,
  t_end_ms_est INTEGER NOT NULL,
  UNIQUE(notification_id, idx)
);
CREATE INDEX beat_by_recording ON beat(recording_id, id);
CREATE TABLE event(
  id INTEGER PRIMARY KEY,
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  at_ms INTEGER NOT NULL,
  kind TEXT NOT NULL,
  note TEXT
);
CREATE INDEX event_by_recording ON event(recording_id, at_ms);
CREATE TABLE motion(
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  second_ms INTEGER NOT NULL,
  rms_mg REAL NOT NULL,
  gx_mg REAL NOT NULL,
  gy_mg REAL NOT NULL,
  gz_mg REAL NOT NULL,
  n INTEGER NOT NULL,
  PRIMARY KEY(recording_id, second_ms)
);
INSERT INTO meta(key, value) VALUES ('format', 'straplog'), ('schema_version', '1');
```

### v2: `motion` without rowid (Phase 6)

`motion` becomes a `WITHOUT ROWID` table, so its primary key is the table itself: no rowid and no separate key index. With whole-mg values (SQLite stores integral `REAL`s as small integers), an 8 h night adds ~0.7 MB rather than ~1.2 MB (`MotionSessionTests.nightlySize`). v1 never wrote `motion`, so dropping it loses nothing.

```sql
DROP TABLE motion;
CREATE TABLE motion(
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  second_ms INTEGER NOT NULL,
  rms_mg REAL NOT NULL,
  gx_mg REAL NOT NULL,
  gy_mg REAL NOT NULL,
  gz_mg REAL NOT NULL,
  n INTEGER NOT NULL,
  PRIMARY KEY(recording_id, second_ms)
) WITHOUT ROWID;
UPDATE meta SET value = '2' WHERE key = 'schema_version';
```

### v3: activities and typed markers (straplog-9rp.1)

A recording knows what it is: `activity` is an `ActivityPreset.id` (`sleep`, `breathing`, `other`; more presets come later as values, not migrations), and `context` is a free JSON object (pack kg, route, ...), NULL when unset. Markers get `label`, a word from the preset's vocabulary, so skills key off labels instead of parsing text; `note` keeps free text. Rows from v2 become `other`, and their markers keep the label in `note` with `label` NULL, so loaders read `COALESCE(label, note)`.

```sql
ALTER TABLE recording ADD COLUMN activity TEXT NOT NULL DEFAULT 'other';
ALTER TABLE recording ADD COLUMN context TEXT;
ALTER TABLE event ADD COLUMN label TEXT;
UPDATE meta SET value = '3' WHERE key = 'schema_version';
```

### v4: raw PPG (ArmLog, straplog-ydg.3)

ArmLog records the BaroShift armband (Chileaf CL831), whose optical sensor sends raw PPG at about 32 Hz. One row per reading, `WITHOUT ROWID` like `motion`. StrapLog's H10 has no PPG, so its recordings leave the table empty and readers that ignore it lose nothing.

```sql
CREATE TABLE ppg(
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  received_at_ms INTEGER NOT NULL,
  counter INTEGER NOT NULL,
  value INTEGER NOT NULL,
  PRIMARY KEY(recording_id, received_at_ms, counter)
) WITHOUT ROWID;
UPDATE meta SET value = '4' WHERE key = 'schema_version';
```

### v5: temperature (ArmLog, straplog-ydg.9)

The armband sends three temperatures once a second in vendor frame `0x38` and changes them about once a minute. A row is written when any value changes or a minute has passed since the last row (`TemperatureThinner`), so a flat stretch still shows as data. StrapLog's H10 reports no temperature, so its recordings leave the table empty.

```sql
CREATE TABLE temperature(
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  received_at_ms INTEGER NOT NULL,
  ambient_deci INTEGER NOT NULL,
  skin_deci INTEGER NOT NULL,
  body_deci INTEGER NOT NULL,
  PRIMARY KEY(recording_id, received_at_ms)
) WITHOUT ROWID;
UPDATE meta SET value = '5' WHERE key = 'schema_version';
```

### v6: raw accelerometer (ArmLog training, straplog-xz4.1)

ArmLog's Training mode keeps every accelerometer sample, so a breath-tracker replay sees the same 51 Hz stream the live tracker does (the 1 Hz `motion` rows round away the arm's small breathing sway). Written only for recordings started with `rawMotion` (an armband training run's own recording, ~3 k rows a minute); every other recording leaves it empty.

```sql
CREATE TABLE acc(
  recording_id INTEGER NOT NULL REFERENCES recording(id) ON DELETE CASCADE,
  idx INTEGER NOT NULL,
  at_ms INTEGER NOT NULL,
  x_mg INTEGER NOT NULL,
  y_mg INTEGER NOT NULL,
  z_mg INTEGER NOT NULL,
  PRIMARY KEY(recording_id, idx)
) WITHOUT ROWID;
UPDATE meta SET value = '6' WHERE key = 'schema_version';
```

## Columns that need explaining

- `beat.rr_1024`: RR in 1/1024 s, as the H10 sends it; canonical. The armband sends whole ms and ArmLog converts on arrival (`ArmbandTranslator`, `BeatTiming.rr1024(fromMs:)`, ≤ 0.49 ms off); ArmLog builds before 2026-11-16 stored the ms unconverted, so their beats are 2.4% short (straplog-d1h; those recordings were discarded, not migrated). `rr_ms = rr_1024 * 1000 / 1024` (exact in floating point).
- `beat.t_end_ms_est`: neither sensor sends beat timestamps, so this is an estimate. Within a notification, earlier beats end `round(Σ later rr_1024 × 1000/1024)` before its last. Builds up to 1.2 put that last beat at `received_at_ms`, so a backlog iOS held back from a backgrounded app (a minute or more, then one burst) left a hole and a stack of beats at the burst. From straplog-80h.16 (`BeatClock`) the last beat chains on from the previous notification's by the RRs, never after `received_at_ms`, and is pinned to the smallest delivery delay over the last 10 on-pace notifications; bursts and the first notification after more than 3 s of silence ride the chain. The chain restarts at each connect and disconnect. Beats sit up to a few hundred ms earlier than before (the delivery delay is gone). Beats the armband never sent still leave holes.
- `beat.idx`: position within the notification, oldest first. `notification.n_rr == count(beat)` always.
- `notification.contact`: 1/0, NULL when the sensor does not report skin contact.
- `recording.ended_at_ms` NULL ⇒ unfinished. A relaunch reattaches to the latest such recording (`relaunch` event) rather than starting a new one; `start` refuses while one exists. If its last event or notification is older than 6 h (`RecordingSession.defaultStaleAfterMs`), the relaunch instead closes it at that last activity with a `stop` noted `stale`.
- `recording.device_id`/`firmware`: first values seen (`firmware` arrives over DIS a few seconds after connect). The strap's serial number is shown in the app but not stored. `battery_start`: last reading before or at start; `battery_end`: latest reading.
- `event.kind` ∈ `start stop marker connect disconnect relaunch ble_off ble_on snapshot pacer_start pacer_stop low_battery foreground background posture diag` (`EventKind`). Markers carry a preset `label` (`ActivityPreset.markers`, defaults sleep `lights_out awake up`, breathing `settle start end`, other `a b c end`; the user can edit each bar, `MarkerPresets`), free text in `note`, or both (before v3 the label was in `note`); a note typed in the app is dated when its sheet was opened (tap of +, in builds after 1.2 (83)), so markers must be read by `at_ms`, not `id`; `connect` carries the device id; `disconnect` the reason, if any; `snapshot` the file name; `pacer_start` what was paced, `<rate>/min in<s> out<s> t0=<epoch ms>` (`in`/`out` reflect the chosen inhale:exhale ratio, 1:1, 4:6 or 1:2; e.g. `6.0/min in5.0 out5.0 t0=1762070400000`; `PacerStamp`), and is also written at a recording's start when the pacer was already running, so `t0` can precede the event's `at_ms`. The pacer is deterministic, so the note reconstructs every cue: inhale k at `t0 + k × 60000/rate`, its exhale `in` seconds later (`in`/`out` are rounded to 0.1 s; the rate is exact). Notes before 1.2 carry only `6.0/min`: equal halves, and `t0` is `at_ms`. This is `note` text, documented free form, so it takes no `schema_version` bump; `pacer_stop` is written when the user stops the pacer or the recording stops (the pacer itself keeps running); `low_battery` the strap's percent (once per recording, at ≤ 10 %). `diag` (ArmLog only, added 2026-11-18, no `schema_version` bump) is the source explaining itself, in `note`: `watchdog_resubscribe` and `watchdog_reconnect` (HR silent while the app was awake), `connect_attempt` (a `central.connect`), `restore` (a Bluetooth restoration launch) and `terminate` (`applicationWillTerminate`, best effort: the write may not finish). `foreground`/`background` are scene-phase changes while recording (none during a background-only restoration launch). `posture` (overnight presets only) is noted `upright` or `lying`: a change that held for 60 s, dated from its first second (`PostureTracker`; upright means |gx|/|g| ≥ 0.6, `Posture`). At the plan's wake time, unless already upright, the app logs a marker labelled `resting_start` and, 5 min later, `resting_end` just before the stop: the morning resting reading `hrv-resting` analyses (`OvernightPlan.restingMs`; a relaunch in between keeps the original start). A `stop` noted `wake_time` or `upright` ended itself (`AutoStop`): after that reading (or at once if upright at the wake time), or after 10 min upright following a confirmed `lying`; `stale` is described above; no note means the user tapped Stop. `snapshot` is written on Stop, every 30 min of recording, and on each move to the background.
- Training runs (`TrainingRunner`, activity `breathing`, recording named by the script) log one marker per script step, labelled by the step, then `end`; `aborted` if the run stopped early. The first marker, `training`, is noted with the script and version. ArmLog's scripts record `breath calibration`: `calibration v1` (`training settle follow_6 follow_10 follow_4.5 follow_8 hold_1 recover_1 hold_2 recover_2 move after_move armpos`) and `rehearsal v1`. Both apps' `resonance v1` records `resonance finder` (`training follow_7 follow_6.5 follow_6 follow_5.5 follow_5 follow_4.5`, 2 min each, no `acc`). A step's marker is logged when its spoken line starts; a paced step's truth is the `pacer_start` that follows (its `t0` is the marker plus the lead-in, 6 s, 10 s for `armpos`, 0 for `recover_*`), always 1:1. Paced steps stop their pacer 200 ms before an in-breath turn, i.e. at the end of an out-breath, so `hold_n` begins at its `pacer_stop`.
- Breathing rate (breaths/min, the summary card's Breathing) is not stored either: it is derived from `motion`'s gravity vector (StrapLogCore `BreathRate`: 120 s windows, 60 s stride, each detrended and projected onto its principal axis; the rate is the spectral peak in 4–30/min, and a window counts when that peak holds ≥ 50% of the band's power; the session rate is the median of counting windows, reported only with ≥ 3 of them and ≥ 25% of all windows; the card notes the minutes it came from, `10 of 17 min`). Chest H10 rows carry the breath at rest and asleep; the armband's carry it asleep but not sitting, so ArmLog sessions often show none.
- RSA results (heart rate following the breath, per pacer run) are not stored: they are derived from `beat` plus the `pacer_start`/`pacer_stop` events above (StrapLogCore `RSASummary`, straplog-py `export.rsa`). The resonance finder's ranking of rates by swing is derived the same way (`ResonanceRanking`: each rate's median fitted swing, runs at one rate pooled; the answer is the span of rates within 5% of the top swing, rates between them included, and a run whose pooled median sync is under 0.6 is not kept as the resonance rate). ArmLog offers the finder too (`resonance v1`, same steps).
- `connect`/`disconnect` are logged on transitions only. A recording started while connected opens with `start, connect`.
- `recording.context` for overnight presets (`sleep`) holds the auto-stop plan, `{"wake_at_ms": <epoch ms UTC>}` (`OvernightPlan`), or NULL with no wake time.
- `recording.name`: typed on Home, or `<activity> <local date>` (`ActivityPreset.defaultName`, e.g. `sleep 2026-10-16`) when left blank.
- `meta`: `format = straplog`, `schema_version = 6`, so loaders can recognise the file. Exports add (`ExportMeta`, not in the live DB): `app_version` (`0.2.0 (123)`: marketing version and build), `exported_at_ms`, `preset` (JSON of the recording's `ActivityPreset`: `id title markers overnight`, so the marker vocabulary travels with the file (exports before 1.1, 2026-10-23, also carry `pacer`, a bool for whether the activity offered the pacer; 1.1 dropped it when the pacer became available any time, so readers must not require it); `markers` is the bar as the user had it at export, edits included), `event_kinds` (JSON array of every `event.kind`), `time_basis` and `schema_doc` (this file's URL).
- `motion`: one row per wall-clock second of accelerometer data (25 Hz, 8 G), written only while recording. `second_ms` is the second's start (epoch ms UTC, a multiple of 1000). `rms_mg` is the spread (standard deviation) of |a| over the second: ~0 when still, larger with movement. It is measured around the second's own mean |a|, so a sensor whose scale is off still reads ~0 at rest. Builds up to 96 (before 2026-11-15) wrote the RMS of |a| − 1000 mg instead: the same for the H10, whose |a| is ~1 g at rest, but for the armband about 60 mg of offset at rest, since it reads 0.94–0.98 g depending on how the arm lies. Compare armband `rms_mg` across that change only by its changes, not its level. `gx/gy/gz_mg` are the mean acceleration per axis, i.e. the gravity vector, so posture. `n` is the sample count (≈ 25). All are whole mg. Sample times are placed back from the phone's receipt by the strap's own clock deltas (`MotionReducer.timesMs`), clamped to be non-decreasing. A second split by a relaunch is merged as if reduced whole (`MotionSecond.merged`). The partial last second is written on Stop. From ArmLog's armband (`SensorPlacement.arm`): about 51 Hz, raw counts scaled at an inferred 4096 counts/g, and no `posture` events (arm axes cannot tell lying from upright).
- `ppg` (ArmLog only): one row per raw PPG reading, written only while recording. `received_at_ms` is the phone's receipt of the packet (one reading per packet, about 32 Hz; several can share a millisecond). `counter` is the sensor's packet counter, 0–255, stepping by one: re-sent packets are dropped before storage (`PpgDeduper`), so a jump of more than one is lost packets. `value` is the raw reading, a signed 16-bit number with no unit; 32767 means off the skin.
- `acc` (ArmLog training runs only; scripts with `rawMotion`): one row per raw accelerometer sample, in the sensor's axes, whole mg (the armband: about 51 Hz, raw counts scaled at 4096 counts/g, like `motion`). `idx` counts the recording's samples from 0 in arrival order; `at_ms` is placed exactly as for `motion` (`MotionReducer.place`: back from receipt by the device clock, clamped non-decreasing), so equal times occur and `idx` is the order. A relaunch mid-run stops the raw capture (the run does not survive it).
- `temperature` (ArmLog only): degrees Celsius × 10, written only while recording. Which sensor each column comes from is inferred from captures, not documented by Chileaf: `ambient_deci` climbs slowly after the band goes on (23.0 → 26.2 °C over 3 min, 2026-11-03), `skin_deci` runs a few degrees above it on the arm (32.9 vs 31.4), and `body_deci` stays at 35–36.5 as if estimated from the other two. Treat `ambient` as the band's own housing, not room air.

## Files

- Live: `Application Support/StrapLog/live.sqlite`, WAL (`DatabasePool`), one transaction per notification or event.
- Export: `<YYMMDD-HHMM>-<name>.sqlite` (`Snapshot.fileName`, local start time, name sanitised) in the iCloud container's `Documents/` (iCloud Drive → StrapLog; on the Mac `~/Library/Mobile Documents/iCloud~com~personalscience~straplog/Documents/`), or `Documents/StrapLog/` (On My iPhone) when iCloud is unavailable (`ExportFolder`). `Snapshot.write` migrates a fresh temp file outside the export folder to the current schema, `ATTACH`es it to the live writer and copies in only this recording's rows (`recording` by id, every table with a `recording_id` by that, `meta` whole), sets `journal_mode = DELETE`, then atomically replaces the target under `NSFileCoordinator`, so readers never see a partial file or create `-wal`/`-shm`. The snapshot holds **only its own recording**, keeping its live-DB `recording.id`; its cost follows that recording, not the whole live database (until 1.4, `VACUUM INTO` of everything took 14–19 s on the phone and got ArmLog killed for background CPU, straplog-n7f.6). Going to the background exports only if the last snapshot (or the start) is at least 5 min old. Deleting a recording in the app (Home → swipe) removes its rows and its snapshot file from both export folders, file-coordinated so iCloud Drive drops it too; the recording being written cannot be deleted. Editing a finished recording (Home → tap → Details: name, activity, notes; `RecordingEdit`) writes its snapshot again, renamed to the new `Snapshot.fileName` with the old name removed from both folders, and refreshes both indexes; it logs no event.
- Index: `index.json` beside the snapshots (`ExportIndex`), rewritten after every export and delete, so an agent finds recordings by reading one file. `{"format": "straplog-index", "version": 1, "generated_at_ms", "app_version", "recordings": [...]}`, newest first; each entry has `file id name activity started_at_ms ended_at_ms tz_offset_s started_local duration_ms beats coverage labels` (`ExportIndexEntry`). `ended_at_ms`/`duration_ms` are absent while recording; `started_local` is ISO 8601 with offset; `coverage` is `Coverage.fraction` (4 places); `labels` are the marker labels in time order. Only recordings whose snapshot is in that folder are listed (an evicted iCloud placeholder `.<file>.icloud` counts), so each folder's index describes that folder.
- Import: when the app comes to the foreground, `SnapshotImport` brings back snapshots the live DB lacks (after a delete and reinstall wiped it). Files whose name is some live recording's `Snapshot.fileName` are not opened, so a run with nothing new costs a directory listing per folder. Each other file is copied out under a coordinated read (SQLite never opens a file inside iCloud Drive), migrated to the current schema, and yields only the recording whose `Snapshot.fileName` equals the file's name: older exports held every recording, and their since-deleted ones must not return. A recording whose `started_at_ms` and `device_id` are already present is skipped. The recording keeps its `id` when free, otherwise gets `MAX(id)+1`; `notification`/`beat`/`event` ids are shifted past the live maxima. A recording open in its snapshot is closed at its last activity with a `stop` noted `imported`. When a name is in both folders, the newer file wins. Evicted iCloud files are asked to download and import on a later foreground. A bad file is skipped. After an import, both indexes are rewritten.

## Invariants (`DBInvariants`)

`n_rr == count(beat)` per notification · beat and notification share `recording_id` · `rr_ms == rr_1024 * 1000/1024` · `received_at_ms` non-decreasing per recording · `acc.at_ms` non-decreasing in `idx` order · exactly one `start` per recording, and one `stop` iff `ended_at_ms` is set.
