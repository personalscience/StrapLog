# App Store listing

Source of truth for what goes into App Store Connect (bead `straplog-kzk.6`). Paste fields as-is; `tools/check_listing.py` checks the length limits and the Polar-mark rule.

Rule from `straplog-kzk.3`: "Polar" and "H10" appear only in the one compatibility line of the description. Never in name, subtitle, keywords, promotional text or screenshots.

## App information

| Field              | Value                                                                                                        |
| ------------------ | ------------------------------------------------------------------------------------------------------------ |
| Seller             | Ensembio, Inc (team 4RZ2RJUXC8)                                                                              |
| Bundle ID          | com.personalscience.straplog                                                                                 |
| SKU                | ENS-STRAPLOG-001                                                                                             |
| Primary category   | Health & Fitness                                                                                             |
| Secondary category | Sports                                                                                                       |
| Price              | Paid, USD 0.99 tier                                                                                          |
| Content rights     | No third-party content                                                                                       |
| Availability       | 134 of 175: Americas, Asia-Pacific, Middle East/Africa, UK, Switzerland; not mainland China (ICP), not EU (DSA) |
| Mac / Vision Pro   | Both unchecked: untested; recording relies on iPhone background Bluetooth, Live Activity and the Watch      |
| Age rating         | 9+ (calculated; driven by Health or Wellness Topics = Yes, all else None/No; no override, not Made for Kids) |
| Export compliance  | `ITSAppUsesNonExemptEncryption = NO` in both Info.plists, so ASC does not ask                                |
| Support URL        | https://personalscience.com/docs/straplog/                                                                   |
| Privacy policy URL | https://personalscience.com/docs/straplog/privacy/                                                           |

## Version 1.1 text

<!-- listing:name -->
StrapLog HRV
<!-- /listing -->

<!-- listing:subtitle -->
Beat-by-beat chest strap data
<!-- /listing -->

<!-- listing:keywords -->
rmssd,dfa,alpha1,rr interval,heart rate variability,sleep,zones,breathing,threshold,recovery,aerobic
<!-- /listing -->

<!-- listing:promo -->
Record every heartbeat from your chest strap: live HRV and DFA alpha 1, overnight sleep recordings, markers from your Watch, and files you own.
<!-- /listing -->

<!-- listing:description -->
StrapLog records every heartbeat from a chest-strap heart-rate sensor and keeps it safe on your iPhone. It shows heart rate and heart-rate variability live, saves each recording as a file you own, and lets you mark moments as they happen.

StrapLog requires a Polar H10-compatible heart-rate sensor. Watches and wrist sensors do not connect.

BEAT BY BEAT
• Every RR interval the strap measures, stored as it arrives, so even a crash or a dead battery loses almost nothing.
• Live heart rate, RMSSD and DFA alpha 1, with artifact percentage so you know how clean the data is.
• Charts of HR, alpha 1 and RR that you can pinch from one minute to the whole session, and drag back through to any moment.

SLEEP AND MORNING READINGS
• Overnight recordings that stop themselves at your wake time, after a 5-minute resting reading if you are still lying down.
• The strap's motion sensor tells lying from upright, so the recording ends when you get up.
• The night's lowest heart rate so far, live on the recording screen.

TRAINING ZONES
• DFA alpha 1 refreshed every 20 seconds and coloured by intensity band, for finding your aerobic and anaerobic thresholds on a walk, ride or treadmill.
• A breathing pacer for slow-breathing practice, any time, recording or not, with a hands-free finder for your resonance rate.

MARKERS
• Tap to stamp "lights out", "start stage 3" or "coffee" into the recording, from the app, the Lock Screen, the Dynamic Island, your Apple Watch or Siri.

APPLE WATCH
• See heart rate and alpha 1 on your wrist, add markers, and start or stop the recording on your iPhone. Complications for the watch face, and an Always On view when you lower your wrist.

YOUR DATA, YOUR FILES
• Each recording is a single SQLite file in iCloud Drive or On My iPhone. Open it in Python, R or any SQLite tool.
• Optional: save each recording's heart rate, and overnight HRV (SDNN), to Apple Health. Off until you turn it on; StrapLog never reads from Health.
• No account, no server, no analytics. Nothing leaves your devices unless you share it.

ANALYZE IT
• Free, open-source skills for Claude Code read the files directly: overnight HRV reports, resting HRV against a 7-day baseline, workout summaries, and thresholds from a ramp test. The in-app guide shows how to install them.
• A Python package does the same from your own scripts.

StrapLog is a personal measurement tool, not a medical device. It does not diagnose, treat or prevent any condition.
<!-- /listing -->

## What's New (1.4)

Not yet built or submitted; collecting changes (bead `straplog-zb0.3`, plan `~/.claude/plans/straplog-sleep-sdnn-to-health.md`). The description and App Review notes above and below already carry the 1.4 Apple Health wording.

<!-- listing:whatsnew -->
• Save to Apple Health now saves heart rate for every recording and HRV (SDNN, every 5 minutes) for sleep recordings only, so workouts and breathing sessions no longer skew your HRV chart. Beat-to-beat detail stays in the recording's file.
<!-- /listing -->

## What's New (1.3)

Build 139 uploaded 2026-11-24 (build 138 rejected: no NSHealthShareUsageDescription); review submission started 2026-11-24 15:37 (Ready to Submit), with 7 screenshots incl. 07-health.

• Four tabs: Record, Recordings, Breathe and Settings. Every setting now lives on one Settings screen, and recordings are grouped by month.
• Save to Apple Health: an optional switch in Settings (off by default) saves each finished recording's heart rate, heartbeat series and SDNN. Delete a recording and its Health samples go too.
• The breathing session has a full screen of its own, with Breath and Heart gauges, a line telling you how closely your heart follows the pacer, and a ? that explains the screen.
• Resonance finder, improved: an unscored warm-up, a shuffled sweep from 6.5 down to 4.5 breaths a minute, a shorter re-check, and an estimate pooled from your recent runs with a range around it.
• The session summary shows your breathing rate, read from the strap's motion.
• Steadier beat timing when the phone delays Bluetooth delivery.
• Between recordings, the Live Activity keeps showing your heart rate once the strap is linked.

## What's New (1.2)

Build 115 submitted for review 2026-11-16.

• The pacer has a screen of its own: tap the wind button to go back and forth while it keeps running.
• Pacer sound: an optional bell at each turn of the breath that fades as you breathe, so you can follow with the phone locked or in a pocket. Off by default. It plays alongside your music.
• Heartbeat: see the strap's live ECG with the breath's turns marked, and a pulse on each beat to start a breath on.
• Inhale:exhale ratio: 1:1, 4:6 or 1:2.
• Heart follows breath: watch your heart rate rise and fall with each breath, with its swing and how closely it keeps time with the pacer.
• Resonance finder: a 13-minute spoken session paces you from 7 down to 4.5 breaths a minute and tells you the rates where your heart swings most. The pacer remembers it as your rate.
• New Breathing activity. Tap "Record this session" on the pacer to start recording without breaking the breath.
• Recordings now store exactly what was paced: rate, inhale, exhale and start time.
• Stopping a recording now offers Save, Save and share, or Delete.

## What's New (1.1)

Submitted for review 2026-10-25; Ready for Distribution 2026-10-26.

• Charts scroll: drag back through a recording, and tap a marker on a recording's page to jump to it.
• The breathing pacer works any time, with or without a recording.
• Sleep recordings show the night's lowest heart rate live.
• Apple Watch: StrapLog stays on screen, dimmed, when you lower your wrist on an Always On watch.
• An illustrated guide, with a new chapter on analyzing your recordings with Claude skills.

## What's New (1.0)

First release. Submitted for review 2026-10-18.

## App Privacy (nutrition label)

**Data Not Collected.** StrapLog has no server, account, analytics or third-party SDK that transmits data. Recordings stay on the device and in the user's own iCloud Drive; Apple does not count user-controlled iCloud storage as collection. The Polar BLE SDK talks only to the strap over Bluetooth.

**Apple Health (from the build with bead `straplog-zb0.1`):** the label stays Data Not Collected. Save to Apple Health writes to the on-device Health store and nothing is transmitted to us; the app requests no read access. In App Store Connect the HealthKit capability must be on for the App ID (automatic signing adds it), and the description and privacy page must mention Health, which they now do.

## App Review

**Sign-in required:** No.

**Notes:**

> StrapLog records beat-to-beat (RR) intervals from a Bluetooth chest-strap heart-rate sensor (Polar H10-compatible). It cannot show live data without a strap, so a demo video of a full session is here: https://youtu.be/6EbFDyPiAMs (unlisted).
>
> Without a strap, the app opens to the Record tab with a grey searching heart. You can still start and stop a recording, open the in-app Guide (Settings tab), browse settings and see the strap sheet.
>
> Background mode bluetooth-central: an overnight sleep recording runs for 7–9 hours with the phone locked. The app must keep receiving the strap's heart-rate and RR notifications in the background, or the night's data is lost. It uses no location background mode.
>
> Background mode audio: the optional breathing pacer plays short tones at each turn of the breath so it can be followed with the phone locked. The tones are real audible content and the user's only cue when the screen is off. The Sound toggle is off by default; the audio session is active only while the pacer runs with Sound on, mixes with other audio, and is deactivated when the pacer stops or Sound is turned off.
>
> Time-sensitive notifications: during a daytime recording, if the strap disconnects, loses skin contact or sends no beats for 10 seconds, one link alert tells the user to check the strap. Sleep recordings never send these alerts.
>
> HealthKit: the optional "Save recordings to Apple Health" toggle in the Settings tab (off by default) writes each finished recording's heart rate and, for sleep recordings, SDNN every 5 minutes, all measured by the user's own chest strap, to Apple Health. The app is write-only: it requests no read access and never reads Health data, so no Health data is stored in iCloud or sent anywhere. The iCloud Drive folder holds only the recording files the app itself creates from the strap, as a user-visible export the user can turn off by turning off iCloud Drive.
>
> The app is not a medical device and makes no diagnostic claims. All data stays on the device or in the user's iCloud Drive; there is no server or account.

**Demo video:** screen recording on a real device with the strap on: connect, start an Other recording, markers, Live Activity on the Lock Screen, Watch app, stop, summary, Files → iCloud Drive → StrapLog. Uploaded 2026-10-18 as an unlisted YouTube Short (screen recording plus a camera clip of the Watch).

## Support and privacy pages

Sources: `site/src/` (docs and privacy pages, shared GA4 tag; `tools/build_site.py` renders them, with the in-app Guide.md, into `site/straplog/`); `tools/publish_site.sh` builds and syncs them to the `personalscience-docs` bucket behind personalscience.com. Contact: support@personalscience.com.
