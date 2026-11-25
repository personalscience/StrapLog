# StrapLog Guide

StrapLog records every heartbeat from a chest-strap heart-rate sensor and keeps it safe on your iPhone. It shows your heart rate and heart-rate variability (HRV) live, saves each recording as a file you own, and lets you mark moments as they happen: lights out, start of a workout, a cup of coffee.

Use it for overnight recordings, morning readiness checks, slow-breathing practice, or finding your training zones on a walk or ride.

StrapLog is a personal measurement tool, not a medical device. It does not diagnose anything. Use it to compare yourself against yourself, and talk to a doctor about anything that worries you.

---

## Getting started

### What you need

- An iPhone, and a chest strap that StrapLog supports. StrapLog requires a Polar H10-compatible heart-rate sensor. Watches and wrist sensors do not connect.
- Optionally, an Apple Watch to see the recording and add markers from your wrist.

### Put the strap on

1. **Wet the electrodes** (the textured pads on the inside of the strap) with water.
2. Snap the sensor onto the strap and fasten it around your chest, just below the chest muscles, snug but comfortable.
3. The sensor wakes up when it touches skin. It sleeps again when you take it off, so there is no switch.

### First launch

When StrapLog opens for the first time, iOS asks for permission to use **Bluetooth**. Allow it, or StrapLog cannot hear the strap.

StrapLog has four tabs along the bottom: **Record**, **Recordings**, **Breathe** and **Settings**. It opens on Record and looks for a strap nearby. The **heart** at the top left of Record shows what is happening:

- **Grey and pulsing:** searching.
- **Red and glowing:** connected. Your heart rate appears within a few seconds.
- **Orange and broken:** the strap disconnected or Bluetooth is off. StrapLog keeps trying.

The first strap StrapLog connects to becomes *your* strap. From then on it only connects to that one, so a partner's strap in the same room will not get mixed up with yours. (To switch to a different strap, see *Troubleshooting*.)

When you start your first recording, iOS also asks whether StrapLog may send **notifications**. Allow them if you want an alert when the strap stops sending beats (see *Alerts and gaps*).

### Your first recording

1. Put the strap on and wait for the red heart.
2. On **Record**, choose **Other**, and tap **Start recording**.
3. Sit still for a few minutes and watch the numbers fill in. Heart rate shows at once; the HRV numbers need about 2 minutes of beats.
4. Tap **Stop…** and choose **Save**. StrapLog saves the recording and writes its file.

![Record after a recording: the *Just recorded* card sums it up](guide-home.jpg)

That's it. The chapters below explain everything else.

## Recording

### Choosing an activity

Record offers two activities. StrapLog remembers the one you used last.

| Activity | Use it for | What's different |
|---|---|---|
| **Sleep** | Overnight recordings | Can stop itself at your wake time. Never sends link alerts. Marker buttons: *lights out*, *awake*, *up*. |
| **Other** | Everything else: rest, exercise, breathing practice | Marker buttons: *a*, *b*, *c*, *end*. |

You can give the recording a **name**, or leave it blank and StrapLog names it after the activity and the date ("sleep 2026-10-16"). You can rename it later.

You can start a recording before the strap connects. Beats are saved from the moment it does.

### The recording screen

![A recording in progress: heart rate, α1, the chart and the marker buttons](guide-recording.jpg)

**The title** shows a red dot, the elapsed time and the recording's name.

**Heart rate (bpm), left tile.** The strap's own beats-per-minute reading, sent about once a second. The strap smooths it, so it lags sudden changes by a few seconds. A warning appears under it when the strap loses skin contact.

**DFA α1, right tile.** The latest α1 (see *DFA α1 and training zones*), refreshed every **20 seconds**. The tile takes the colour of its intensity band, so a glance tells you how hard you are working. Until there are 2 minutes of beats it reads "First α1 after 2 min of beats".

**The line beneath** shows the latest RMSSD, the artifact % and how long ago α1 was computed. If that age keeps growing, too few clean beats are arriving.

**The chart.** Pick **HR**, **α1** or **RR**. The chart follows the newest beats.

- **Pinch** to zoom out (1, 2, 5, 15, 30, 60 min, or the whole recording) or in.
- **Drag sideways** to look back through the recording. A **Live** button appears; tap it to return to now.
- **Double-tap** to go back to 5 minutes, or tap the span chip to pick one.
- The α1 view shades the intensity bands and draws the 0.75 and 0.50 lines.
- Markers appear as labelled dashed lines.

**Markers** sit below the chart (see *Markers*). The **Breathe** tab has the breathing pacer (see *Paced breathing*); the recording carries on while you use it.

In landscape, the numbers sit on the left and the chart fills the right.

### Stopping

Tap **Stop…** and choose:

- **Save** closes the recording, writes its file and shows a summary on Record.
- **Save and share** does the same, then opens the share sheet with the file (AirDrop, Mail, Messages).
- **Delete** stops and throws the recording away, file and all. It asks again first, because this can't be undone.
- **Keep recording** changes nothing.

You can also stop from the Lock Screen, the Apple Watch, Siri or Shortcuts. A Sleep recording can stop itself (see *Sleep recordings*).

### If the app is closed

You do not need to keep StrapLog on screen. Lock the phone or switch apps and it keeps recording in the background.

If iOS or you close StrapLog during a recording, it picks the same recording up again the next time it opens. A recording left untouched for more than 6 hours is closed instead.

While recording, StrapLog rewrites the recording's file every 30 minutes and whenever it goes into the background, so even an unexpected shutdown loses very little.

## Sleep recordings

Choose **Sleep** on Record before bed. Two extra settings appear:

- **Stop at wake time** (on by default).
- **Wake at**: the time to stop (06:30 unless you change it).

### How a Sleep recording ends

StrapLog uses the strap's motion sensor to tell lying down from sitting or standing up. A change of posture only counts once you have held it for a minute.

- **At your wake time, if you are still lying down,** StrapLog marks *resting start* and records 5 more minutes. Stay still for those minutes: they give you a clean morning resting reading. Then it stops.
- **At your wake time, if you are already up,** it stops at once.
- **Once you have been upright for 10 minutes** after lying down, it stops, whatever the time. Sitting up in bed before you have lain down does not count.

While a Sleep recording runs, the heart-rate tile adds two lines, for example "Low 46 at 03:40" and "5 h 12 min": the night's lowest heart rate so far (the same 2-minute average as *Lowest HR* in the summary), when it happened, and how long you have been recording. A low late in the night often follows a late meal, alcohol, a hard evening workout or stress.

The recording screen spells out the plan, for example "5 min resting at 06:30, then stops; or after 10 min upright". Turn **Stop at wake time** off and only the 10-minutes-upright rule applies.

### Overnight tips

- **Keep the phone near the bed**, within a few metres. Distance and walls cause gaps.
- **Plug the phone in.** An all-night Bluetooth link uses a little battery.
- **Wet the electrodes** before bed and wear the strap snug. A loose strap loses contact when you roll over.
- Sleep recordings **never send link alerts**, so a lost connection won't wake you. Check the summary's coverage in the morning instead.

To start a Sleep recording automatically at bedtime, see *Shortcuts and Siri*.

## Markers

A marker stamps the current moment with a label: "lying down", "start stage 3", "coffee". Markers are saved with the recording, so you can later compare the parts of a session (before vs. after, rest vs. exercise). They never change any measurement.

- **Tap a marker button** (*a*, *b*, *c*, *end* for Other; *lights out*, *awake*, *up* for Sleep) to add it now. When it is saved the button pops and flashes green, the phone gives a tap of feedback and the line above the buttons shows what was marked and when.
- **Tap +** to type a note instead. The note is dated when you tap +, not when you finish typing. Your last 100 notes are listed, those from the same activity first, and typing narrows the list: "shou" finds *Shoulder Press 130*. Tap a note to log it, or tap its arrow to copy it into the field and edit it first, say to change the weight.
- **Settings → Marker buttons** lets you add, rename, delete or reorder the buttons (or long-press the marker row while recording and choose **Edit markers…**). Each activity keeps its own set. Changes apply at once, even mid-recording. **Restore … defaults** brings back the original set.

You can also add markers from the Lock Screen, the Dynamic Island, the Apple Watch and Siri.

## Lock Screen and Dynamic Island

While recording, StrapLog shows a **Live Activity** on the Lock Screen and in the Dynamic Island:

- The recording's name and a running timer.
- Heart rate, α1 (coloured by band) and RMSSD.
- A status line: the strap and its battery, or a problem such as "No skin contact", "No beats" or "Reconnecting…" in orange.
- Buttons for your first three markers, and **Stop**.

The Lock Screen **Stop** button stops at once, without asking. Use it with care.

The Live Activity updates every 10 seconds or so, and immediately for markers and link changes. If it says "No update for over a minute — open StrapLog", iOS has paused the app; opening it catches up. iOS ends a Live Activity after 8 hours; StrapLog starts a fresh one with the next update.

If you see no Live Activity, check that **Settings → StrapLog → Live Activities** is on.

## Apple Watch

The Watch app is a remote display and control for the recording on your iPhone. The iPhone does all the recording; the Watch never stores beats.

### The Watch app

- **Not recording:** buttons to **Start Sleep** and **Start Other**. A Sleep start uses the wake time set on the iPhone.
- **Recording:** the timer, your heart rate and α1, the status line, every marker button and **Stop** (which asks first).

![The Watch app during a recording](guide-watch-recording.jpg)

- **Mark next** (the green button) steps through your marker buttons in order, then repeats the last one. It suits a workout with several stages. A tap clicks as the marker leaves the Watch; a stronger buzz and a green flash mean the phone saved it.
- If the iPhone is out of reach, a command waits and is sent when it comes back ("Waiting for iPhone…"). You can cancel it.

The Watch taps your wrist when a command is sent, and buzzes twice if the strap stops sending beats while the app is on screen.

### The Action button and Siri on the Watch

The **Next Marker** action adds the next marker from the Watch. Assign it to the Apple Watch Ultra's Action button, or say "Mark next in StrapLog".

### When the iPhone is out of reach

If the Watch app is on screen and the iPhone has gone quiet (out of range, or left in another room), the Watch listens to the strap directly and shows its heart rate with the caption "no iPhone". This is heart rate only: no α1 and nothing is saved. It switches back as soon as the iPhone reports again. The first time, the Watch asks for Bluetooth permission.

![Heart rate straight from the strap while the iPhone is away](guide-watch-no-iphone.jpg)

### Complications

Add StrapLog to a watch face (circular, corner, rectangular or inline). While recording it shows a heart and your heart rate or the elapsed time, or an orange warning if the strap has a problem. When idle it reads "Not recording". Tap it to open the Watch app.

To save battery, the complication updates only now and then (at start, stop, link changes and about hourly). The heart rate it shows can be up to 20 minutes old and disappears after that; open the app for the live number.

### Keep StrapLog on screen

By default the Watch goes back to the clock face 2 minutes after you lower your wrist. To keep StrapLog up during a workout or a long session, on the Watch open **Settings › General › Return to Clock**, scroll to **StrapLog**, turn on **Custom** and choose **After 1 hour** (or **Always**).

With the wrist down, on a Watch with Always On, StrapLog stays on screen dimmed: just your heart rate, a heart (or an orange warning if the strap has a problem) and how many markers you have added. It updates about once a minute in that state, which costs little battery; raise your wrist for the full screen and the live number.

If the Watch has gone back to the clock anyway, the complication is the quickest way back: tap it.

## Alerts and gaps

### Link alerts

During a recording that isn't **Sleep**, StrapLog sends a notification when beats stop arriving:

- the strap disconnected,
- the strap lost skin contact, or
- the strap is connected but has sent no beats for 10 seconds.

You get one alert when the problem starts, not a stream of them, and it disappears once beats come back. The alert is time-sensitive: it can break through a Focus if you allow time-sensitive notifications for StrapLog. If your iPhone is locked, it also reaches your Apple Watch.

### Gaps and coverage

Beats that happen while the strap is out of touch are lost; the strap does not keep them for later. StrapLog keeps the recording open through any disconnect and carries on when the strap returns.

The summary's **Coverage** is the share of the recording that had heart data. Any silence longer than 3 seconds counts as a gap. A few short gaps overnight are normal. Long gaps mean stretches with no data, and analysis skips the windows they fall in.

### The strap sheet

Tap the heart at the top left of Record, or open **Settings → Strap**, for details:

- **Link, Device ID, Firmware, Serial, Battery.** What the strap reports about itself. Replace its coin-cell battery when it reads below about 20 %. A weak battery is the most common cause of dropouts.
- **Contact.** Whether the electrodes touch skin. Poor contact means noisy or missing beats: wet the electrodes and tighten the strap.
- **Beats** (while recording). How many heartbeats have been saved. At rest this grows by about your heart rate each minute. If it stalls while heart rate keeps updating, the strap is not sending beats: check contact.
- **Since last notification.** Seconds since the strap last reported. Normally under 1.5 s; a climbing number means the link has dropped.
- **Longest gap.** The longest silence in this recording.
- **Use a Different Strap.** Forgets your strap and connects to the next one StrapLog finds. Take the old strap off first. Not available while recording.

## Your recordings

The **Recordings** tab lists every recording under its month, with its name, local start time, duration and beat count. **open** means it is still recording.

After you stop, a **Just recorded** card on Record sums up the session:

- **Duration**, **Mean HR** and **RMSSD** over the whole recording, after artifact removal.
- **Lowest HR**: the lowest 2-minute average. For a night, this is your sleeping low. The 2-minute average means one missed beat cannot fake a low.
- **Beats**, and **Artifacts**: the share of beats removed as suspect.
- **Coverage**: the share of the recording that had heart data.
- **Minutes per α1 band.**

Tap the card or any row to open the recording: its summary, a chart of the whole session (pinch to zoom, drag to pan), the markers with their clock times and the strap's battery at start and end. Tap a marker to centre the chart on it.

You can change the name, activity and notes there. Saving renames the file to match.

![A finished recording's page](guide-detail.jpg)

**Swipe a row left** in Recordings, or tap **Delete recording** at the bottom of its page, to delete a recording. This removes it from the iPhone *and* deletes its file from iCloud Drive, so share or copy the file first if you want to keep it.

## Analyzing your recordings

StrapLog's numbers on screen are a live view. The real product is the file each recording leaves behind: every beat, marker and posture change, in a format any tool can read (see *Exports and your data*). Ready-made analyses read those files directly.

**Claude skills.** Five open-source skills for Claude Code turn a recording into a report:

- **hrv-overnight**: how the night went. RMSSD and SDNN in blocks through the night, Bluetooth gaps, and Apple Watch sleep stages alongside.
- **hrv-resting**: today's resting HRV (RMSSD, LnRMSSD, SDNN, pNN50), logged against your rolling 7-day baseline.
- **h10-session**: a workout. Heart-rate zones, DFA α1, cardiac drift, and per-set peaks and recovery for strength sessions.
- **hrv-ramp-test**: your aerobic and anaerobic thresholds (α1 0.75 and 0.50) from a graded ramp, and the training zones they give.
- **h10**: picks the right skill for a recording by its activity.

To install them, run these two commands in Claude Code on a Mac (it also needs `uv`, from docs.astral.sh/uv):

1. `/plugin marketplace add personalscience/straplog-skills`
2. `/plugin install straplog-skills@personalscience`

In the app, **Copy install command** on the guide's contents page copies both lines. Then, with iCloud Drive on the Mac, ask Claude "How did I sleep last night?"

**Python.** The `straplog` package (`pip install straplog`) lists your recordings and prints beats, events and metadata as CSV or JSON, with the same HRV algorithms the skills use.

The skills, the package and StrapLog itself are open source; personalscience.com/docs/straplog links to all three.

## Exports and your data

### Where the files go

Every recording is saved as one file in **Files → iCloud Drive → StrapLog**, or in **Files → On My iPhone → StrapLog** if iCloud Drive is off. The exact location appears in **Settings** under **Last export**.

Files are named by start time and name, like `261016-2304-sleep_2026-10-16.sqlite`. The folder also holds an `index.json` listing every recording.

On a recording's page, **Share export** sends the file anywhere (AirDrop, Mail, Messages), and **Export again** rewrites it if it went missing.

### Opening the files elsewhere

Each file is a standard **SQLite** database holding one recording, so any SQLite tool opens it: DB Browser for SQLite, the `sqlite3` command line, Python, R or a spreadsheet add-in. Inside:

- **recording**: name, activity, start and stop, strap details.
- **beat**: every heartbeat interval, as the strap sent it (in 1/1024 s) and in milliseconds, with an estimated time.
- **event**: markers, connection changes, pacer use and posture.
- **motion**: the strap's motion sensor, summarised once per second.
- **notification**: each report the strap sent.
- **meta**: the file format and version.

All times are stored in UTC (milliseconds since 1970), with your time-zone offset saved for each recording. A beat's time is an estimate, because the strap does not time-stamp beats: StrapLog infers it from when the phone received each beat.

### Apple Health

Turn on **Save recordings to Apple Health** in **Settings** and allow StrapLog to write when iOS asks. Settings then shows whether Health allows it, and whether any recording is still waiting to be saved. From then on, each recording you keep is also saved to Apple Health when it stops:

- **Heart Rate**: the strap's reading, about once a second.
- **Heart Rate Variability**, for Sleep recordings only: SDNN of the clean beats in each 5 minutes. A stretch where most beats were lost gets none.

It is off until you turn it on. StrapLog only writes to Apple Health and never reads from it. A recording you delete in StrapLog is removed from Apple Health too. Recordings made before you turned it on are not added.

Apple Health reports HRV as SDNN, not RMSSD, and shows StrapLog's values on the same chart as your Apple Watch's. The Watch takes a reading of about a minute every couple of hours; over 5 minutes SDNN runs roughly a tenth higher, and a strap night adds about a hundred readings to the Watch's handful. Breathing and other recordings save no HRV, because paced breathing and exercise would not compare with sleep. The beats themselves are not saved to Apple Health; they stay in the recording's file.

### Reinstalling

Your recordings live in two places: the app's own database, and the files above. If you delete and reinstall StrapLog, it reads the files back in when it opens, and your recordings reappear in Recordings. Files that iCloud has moved off the phone come back a little later, once they have downloaded.

Files in *On My iPhone* are deleted along with the app. If iCloud Drive is off, copy the StrapLog folder somewhere safe before you delete the app.

## Shortcuts and Siri

StrapLog's actions work from Siri, the Shortcuts app and the iPhone's Action button, without opening the app:

- **Start Recording**: choose the activity, and optionally a name. "Start Sleep recording in StrapLog." If a recording is already open, it keeps running.
- **Stop Recording**: "Stop StrapLog." Stops and writes the file.
- **Add Marker**: "Mark StrapLog." Siri asks what happened. If you say the name of a marker button it is stored as that marker, otherwise as a note.

A Sleep start uses the wake time set on Record.

### Start recording automatically at bedtime

1. Open **Shortcuts → Automation → New Automation → Sleep** (or **Focus → Sleep**).
2. Choose **When Turning On**, then **Run Immediately**.
3. Add the StrapLog action **Start Recording** and set Activity to **Sleep**.

Put the strap on before Sleep Focus turns on, so the night's first beats are caught.

## What the numbers mean

### RR interval (ms)

The time from one heartbeat to the next, in milliseconds. This is the raw material for everything else. 1000 ms between beats is 60 bpm; 500 ms is 120 bpm (bpm = 60 000 ÷ RR).

The **RR** chart (a *tachogram*) plots it over time. Up means slower beats, down means faster. At rest it rises and falls with your breathing: beats speed up as you breathe in and slow down as you breathe out. Big, smooth waves are typical of a relaxed state. A flat line means little variability, which is normal during hard exercise.

A chest strap measures RR from the heart's electrical signal, accurate to about a millisecond. Optical wrist sensors can't match that, which is why StrapLog uses a strap.

### Artifacts and artifact %

Not every reported beat is real. A missed beat shows up as one interval twice as long as usual. An extra beat shows up as a short interval followed by a long one. Movement and poor contact add more. StrapLog removes suspect beats before computing anything:

1. It discards any interval shorter than 300 ms (above 200 bpm) or longer than 2000 ms (below 30 bpm).
2. It compares each beat with the median of its five-beat neighbourhood and drops any beat more than 25 % away from it, repeating up to three times.

**Artifact %** is the share of beats removed.

| Artifact % | Meaning |
|---|---|
| under 2 % | Clean. Trust every number. |
| 2–5 % | Fine for RMSSD and heart rate. Treat DFA α1 with care. |
| over 5 % | Fix the strap before reading anything into DFA α1. RMSSD may read high. |

Occasional extra beats are common, but they inflate HRV. That is why the cleaning matters.

### Analysis windows

The HRV numbers are computed over a **2-minute window**. In the saved analysis it moves forward every 60 seconds; on screen, α1 steps every 20 seconds over the same 2 minutes. Each window is cleaned on its own and needs at least **60 beats**, or it is skipped (shown as "--"). So:

- The first value appears about 2 minutes after you start.
- Every value describes the *last* 2 minutes, not this instant. After a change in effort or posture, wait 2–3 minutes before reading the new level.

### Heart rate

The live tile shows the strap's own reading. The summary and the analysis use the average over cleaned beats (60 000 ÷ mean RR), which is steadier.

### RMSSD (ms)

**Root mean square of successive differences:** how much each beat's interval differs from the one before, averaged over the window. It reflects fast, beat-to-beat changes driven mainly by the "rest and digest" (parasympathetic) side of the nervous system.

- **Higher than your normal** usually goes with being rested and relaxed.
- **Lower than your normal** often follows hard training, short sleep, alcohol, travel or stress.
- Resting values vary widely between people and fall with age. **Another person's number tells you nothing about yours.** Compare against your own baseline.
- Measure under the same conditions each time, for example on waking, lying still, after 1–2 minutes of settling. Posture, breathing, talking and caffeine all move it.
- During exercise RMSSD drops to a few ms. That is expected and says little. Watch α1 instead.

### LnRMSSD

The natural logarithm of RMSSD. A jump from 80 to 100 ms means less than a jump from 20 to 40, and taking the log evens this out, so averages and day-to-day comparisons behave better. Many HRV apps track this form (some show it × 20).

| RMSSD | LnRMSSD |
|---|---|
| 20 ms | 3.0 |
| 33 ms | 3.5 |
| 55 ms | 4.0 |
| 90 ms | 4.5 |

**How to use it:** keep a rolling 7-day average of your morning value. A single low day means little. Several days in a row well below your usual range are worth noticing.

### SDNN (ms)

**Standard deviation of all RR intervals** in the window: total variability, fast (breathing) and slow (posture shifts, slower body rhythms).

- It depends heavily on recording length. A 2-minute SDNN is not comparable to a 24-hour or overnight SDNN from other devices. Compare like with like.
- Slow, deep breathing raises SDNN sharply, which makes it a good gauge during paced breathing.

### Motion and posture

The strap's motion sensor is summarised once per second and saved with the recording. It shows when you were still and when you moved or turned over. StrapLog uses it to tell lying from upright for Sleep recordings. It isn't shown on screen; it's in the exported file.

## DFA α1 and training zones

**DFA α1** (detrended fluctuation analysis, short-term exponent) measures the *pattern* of variation rather than its size: whether one beat's interval tends to predict the next few.

- **About 1.0:** a correlated, complex pattern, typical at rest and in easy exercise.
- **About 0.5:** random; each beat unrelated to the last.
- **Below 0.5:** long beats tend to follow short ones, which happens at high intensity.

As exercise gets harder, α1 falls in a consistent way. That makes it a strap-only way to estimate your training zones without a lab test:

| α1 | Band (colour) | Rough intensity |
|---|---|---|
| above 1.0 | rest / very easy (blue) | Recovery effort |
| 0.75–1.0 | easy (green) | Comfortably conversational |
| **0.75** | **aerobic threshold** | Top of truly easy training |
| 0.50–0.75 | moderate (orange) | Between thresholds ("tempo") |
| **0.50** | **anaerobic threshold** | Hard; sustainable for tens of minutes at most |
| below 0.50 | very hard (red) | Above threshold |

![The α1 chart: shaded bands with the 0.75 and 0.50 lines](guide-alpha1.jpg)

### Finding your thresholds

1. Choose **Other** and start a recording. Warm up easily for 5–10 minutes.
2. Walk, cycle or row, raising the effort a little every 3 minutes. Tap a marker at each step.
3. Note your heart rate (or pace, or power) when α1 crosses **0.75**, and again at **0.50**.
4. Repeat every few months; the crossing points move as your fitness changes.

Only exercise as hard as is safe for you.

### Caveats

- α1 is very sensitive to artifacts. A few percent of bad beats pull it toward 0.5 and make easy work look hard. Check artifact % first.
- At rest, especially when breathing slowly, α1 often reads 1.2–1.5. That's normal; resting α1 is not a recovery score.
- Because of the 2-minute window, α1 lags. Hold each effort long enough for the window to fill with it.
- The 0.75 and 0.50 lines are averages from research. Your own thresholds may sit a little higher or lower.

## Paced breathing

Open the **Breathe** tab, set a rate and tap **Start pacer** to breathe along with a guide full screen, any time, recording or not. The wind button at the top right of that screen leaves it with the pacer still running; the Breathe tab's icon stays filled while it does, and **Back to the session** on that tab returns to it.

![The breathing pacer](guide-pacer.jpg)

### Resonance breathing in brief

Your heart rate is never perfectly steady. Each time you breathe in it speeds up a little, and each time you breathe out it slows down. This rise and fall is called **respiratory sinus arrhythmia** (RSA), and it is a healthy sign: it shows the vagus nerve, the brake on your heart, working with every breath.

A second rhythm runs alongside it. When your blood pressure rises, a reflex in your arteries (the *baroreflex*) slows the heart to bring it down, and the heart rate change itself nudges blood pressure a few seconds later. That loop has a natural period of about 10 seconds. If you breathe at the same period, about 6 breaths a minute, the two rhythms push together like a child on a swing pushed at just the right moment, and your heart rate swings far more than at any other pace. That pace is your **resonance rate**.

At resonance the RR chart turns into big, smooth waves, heart rate peaks just as you start to breathe out, and SDNN rises well above its usual resting value. Practising there exercises the baroreflex, which is why slow-breathing programmes (HRV biofeedback) aim for it, typically 10–20 minutes a day.

Most people's resonance rate lies between **4.5 and 7 breaths a minute**. Taller people tend to sit at the slower end. It is personal, but it is a range more than a point: near the top the swing changes little from one rate to the next, so a single measurement can land half a breath either way. See *Find your resonance rate* below.

### Setting up the pacer

- **Rate:** 6 breaths a minute by default (5 seconds in, 5 seconds out), adjustable from 4.5 to 10. The pacer remembers the rate you chose.
- **Your rate:** once you have found your resonance rate, the Breathe tab shows it above the rate (*Your rate: 5.5/min · found Nov 15*), with a **Use** button whenever the pacer is set to something else.
- **Inhale to exhale:** **1:1**, **4:6** or **1:2**, remembered with the rate. The ratio is a preference. Studies disagree on whether a longer exhale changes HRV, so the file records which ratio you used and you can compare for yourself.
- **Sound** (in **Settings → Breathing pacer**) is off by default. Turn it on to hear a bell at each turn: a higher one to breathe in, a lower one to breathe out, each fading across the whole half-breath. It plays with the phone locked or in a pocket. It plays alongside music and ignores the silent switch, so the Sound toggle is the mute. The phone also taps at each turn while the screen is on, so you can close your eyes.

### Watching while you breathe

Three switches in **Settings → Breathing pacer** show what your body is doing (the slider button at the top left of the session opens the same switches without leaving it). Each works only with the pacer screen open and the app in front, and each uses a little more strap battery.

**Heartbeat (ECG)** shows the strap's live ECG under the pacer, with a dot on each beat and a line at each turn of the breath (teal in, indigo out). The flower pulses on each beat too, so you can start a breath on a beat. The ECG is for watching only: it isn't saved in the recording. It shows a second or so late, because the strap sends ECG in batches.

**My breath** makes the flower follow your own breathing, read from the strap's motion sensor as your chest rises and falls. A dashed ring shows where the pacer wants you, so you can see whether you're ahead, behind or in step. For the first 20 seconds or so it shows "Finding your breath…" while it learns which way your chest moves, so follow the pacer closely at the start. After half a minute, the **Breath** gauge shows how closely your breathing has followed the pacer over the last minute. Movement drowns out the breath: if you shift or turn, it asks you to hold still and then finds your breath again.

**Heart follows breath** shows RSA as it happens. The flower shrinks to make room for a chart of the last minute of heart rate, one dot per beat, over the pacer's breath (shaded: full lungs at the top). Below it:

- **Swing**, under the **Heart** gauge: how far your heart rate rises and falls with the breath over the last four breaths, in beats per minute. Higher is better: push this one up. It grows as you near your resonance rate, and is usually larger in younger hearts.
- **Heart** (sync): how much of your heart rate's movement keeps time with the pacer. High when your heart follows the breath; low when you hold your breath, breathe at another pace, or ignore the chimes.
- **Where HR peaks**, against the turn from in to out, with its verdict in words (*on target*, *close*, *off target*). The **Aim** line beneath gives the target for your pace and ratio: just after you start breathing out at 1:1 (*Aim: 0.6 s into the out-breath* at 6 per minute), later with a shorter in-breath (1.6 s at 4:6, 2.3 s at 1:2), the timing you see at resonance. Green when on target, amber when close, red when far off, grey when sync is too low to judge. A second or two off is fine while Heart is high.
- One bar per breath, newest on the right: that breath's highest minus lowest heart rate. The label above gives the height of a full bar. A gap means too few clean beats to measure.

Tap **?** at the top of the session screen for a short explanation of each part showing.

Swing and sync appear after four full breaths and follow your breathing about four breaths behind. They start afresh each time you change the rate. Nothing here is saved live; the recording keeps every beat, and the recording's page works the numbers out again afterwards.

### Breath and Heart

With **My breath** or **Heart follows breath** on, two gauges sit under the flower. Both are percentages, but they check different things:

- **Breath** (*following the pacer*, with **My breath** on) checks your **lungs**. It compares your chest's rise and fall, from the motion sensor, with the pacer's wave over the last minute. It is high when your breathing keeps the pacer's pace. It can't tell in from out by itself: it learns which way is "in" from the first 20 seconds, assuming you followed the pacer then. Drifting off the pacer after that scores low, but breathing opposite to it from the very start still reads as following.
- **Heart** (*following your breath*, with **Heart follows breath** on) checks your **heart**. It is the share of your heart rate's rise and fall over the last four breaths that follows a wave at the pacer's pace; the recording's page calls it **sync**. It counts any timing, so a heart that peaks late can still score high; **Where HR peaks** shows the timing. The **swing** sits under it.

Breath tells you whether you are following the pacer; Heart tells you whether your heart is following your breath. With both on, one line under the gauges reads them together. Breath counts as following from 30%, Heart from 60%:

- **Both high**: *Breathing with the pacer, and your heart is following.* This is what you want.
- **Breath high, Heart low**: you are breathing well but your heart rate isn't rising and falling with it. This can happen at a rate far from your resonance rate, when you are tense, or when the strap is missing beats. Keep going, or try another rate.
- **Breath low, Heart low**: you are off the pacer. Slow down and match the chimes again.
- **Breath low, Heart high**: your heart is keeping the pace. Either you have drifted ahead of or behind the pacer, or the motion sensor isn't reading your breath well (after shifting position, or with the strap loose). Watch the dashed ring to tell which.

Breath needs half a minute of still breathing and is never saved. Heart is worked out again from the beats on the recording's page.

### Find your resonance rate

The **resonance finder** in the **Training** panel on the Breathe tab finds your rate hands-free, by measuring your swing at several rates in one sitting. Until you have a rate, the panel says *Find your rate*.

1. **Prepare.** Wet the strap and put it on. Sit upright in a chair, feet flat, hands resting in your lap, somewhere quiet. Not straight after a meal, coffee or exercise. Stop any open recording first; the finder makes its own.
2. **Start.** Tap **resonance · 12 min** and close your eyes. The bells sound at each turn during the run even with **Sound** off, and a voice tells you each step, through the phone's speaker or your headphones. You can lock the phone.
3. **Breathe.** A minute of warm-up at **6 breaths a minute** comes first; it is not scored, because your heart takes a little while to fall in with the chimes. Then the voice paces **6.5, 6, 5.5, 5 and 4.5**, 2 minutes each, in a different random order every run, announcing each rate. The order is shuffled so that no rate is always the fresh first one or the relaxed last one. Follow the chimes through the nose if you can, into the belly, gently. Slow breathing does not mean deep breathing: if you feel light-headed or tingly, breathe less air, not faster. Keep still and don't talk.
4. **Listen for the answer.** At the end the voice gives the rates where your heart swung most, for example *"Done. Largest swing from five to five and a half. Recording saved."* Rates within 10% of the largest swing count as a tie, and so does any rate between them, so the answer is usually a range. Throughout, the Training panel shows the step and the time left in it; **Cancel training** stops early and saves what was recorded so far, but a stopped run does not count toward your rate.

A rate needs at least 6 breaths with enough clean beats to be scored. If your heart barely followed the chimes during the run (median sync under 60%), the voice says so instead and the run does not count: slow-rate swings look large on such a run only because the faster ones never got going. Try again when you are more settled.

### Your rate is a range

One run's answer moves by half a breath a minute or more from day to day, even when nothing about you has changed: near the top, the swing differs between neighbouring rates by less than it varies from minute to minute. So StrapLog pools your runs. It takes your newest 8 runs that count, scales each to its own largest swing so a calm day doesn't outweigh a restless one, and ranks the rates on the combined curve. The Training panel shows the result, for example *5.0 /min (4.5–5.5) · 5 runs*, with a bar per rate and the range shaded. The middle of the range is **your rate**, and the pacer screen offers it from then on.

Anywhere in the range works about as well (Steffen 2017, Sumińska 2026), so if another rate in it feels easier, use that.

**Re-check to narrow it down.** Once you have a rate, the finder's tile becomes **resonance recheck · 8 min**: the same warm-up, then 2 minutes each at your rate and half a breath either side, again in random order. Re-checks pool with the full sweeps. When three runs in a row leave your rate where it was, the panel says it has **settled** and stops prompting. Settling needs at least one full sweep among the latest four runs, so that re-checks alone, which only see three rates, can't confirm themselves. Run a re-check now and then to keep the rate current.

**Runs** under the result lists each recent run, sweep or re-check, and whether it counted. A run that doesn't count says why: stopped before the end, too few breaths measured, heart rate barely followed the breath, or older than the newest 8 runs.

**When to run it.** How settled you are matters more than the time on the clock. Run it rested and calm, at a time of day you can repeat, so your runs are comparable. Straight after waking isn't required, and it isn't always best: heart rate can still be high and the heart slow to follow the chimes then. No study has tested whether the time of day changes the answer, so consistency is the safest choice.

**Then practise.** Pace at your rate for 10–20 minutes, once or twice a day, ideally with **Heart follows breath** on so you can watch the swing grow.

### What the recording shows

Open any recording that ran the pacer to see how your heart followed it.

- **Heart follows breath** lists each stretch of pacing at one rate (*6.0/min · 4:00*): its **swing**, **sync**, and how many of its breaths had enough clean beats to count. Use it to compare sessions, ratios or times of day.
- **Resonance** appears when a recording paced two or more rates, as the finder does. It ranks the rates by swing, largest first, and heads them with the range near the top (*Largest swing at 5.0–5.5/min*, the rates in it in bold). Beside each rate are its sync and how many 4-breath fits it rests on: a rate with only one or two fits, for example after the sensor lost contact, is a weak result. **Use 5.0/min for the pacer** makes the middle of this run's range your rate and sets the pacer to it. A run with low sync shows a warning instead of that button. On a finder run the section starts with your pooled rate and says whether this run counted toward it.

### Recording the pacer

The pacer is saved only while a recording is open. Start one while pacing and the recording notes the pacer from its first second; stop the recording and the pacer keeps going. While the pacer runs with no recording open, **Record this session** starts a **Breathing** recording without interrupting the breath. The recording stores the rate, the inhale and exhale lengths and the moment the pacer started, so your analysis knows exactly what was paced. Only **Stop pacer** stops it.

Don't compare RMSSD from breathing sessions with your normal resting baseline: slow breathing raises it.

## Getting good data

- **Wet the electrodes** every time, and wear the strap snug, just below the chest muscles.
- **Settle before you read.** Give resting measurements 1–2 minutes of stillness.
- **Keep conditions the same** when tracking trends: same time of day, posture and breathing.
- **Keep the phone within a few metres**, especially overnight.
- **Replace the strap's battery** at the first sign of dropouts.
- **Rinse the strap** after sweaty sessions; dried salt spoils contact.
- **Check artifact % and coverage** before trusting a number.

## Troubleshooting

**The heart stays grey and searching.**
Make sure you are wearing the strap with wet electrodes (it is off until it touches skin), Bluetooth is on, and StrapLog has Bluetooth permission (**Settings → StrapLog**). Check the strap's battery.

**I have a new strap, or StrapLog connects to the wrong one.**
StrapLog remembers the first strap it connected to. To switch, stop any recording, take the old strap off, put the new one on, then tap the heart and **Use a Different Strap**.

**Heart rate shows, but Beats doesn't grow and α1 stays at "--".**
The strap is connected but not sending beats, almost always because of poor contact. Wet the electrodes and tighten the strap.

**α1 reads oddly low at rest.**
Check artifact %. Bad contact or extra beats push α1 down.

**The recording has gaps.**
Keep the phone closer, replace the strap battery, and wear the strap snug. Each disconnect is saved in the file's events.

**I got no alert when the strap dropped.**
Sleep recordings never alert. For other recordings, check that notifications are allowed for StrapLog, and that your Focus lets time-sensitive notifications through.

**There is no Live Activity on the Lock Screen.**
Turn on **Settings → StrapLog → Live Activities**.

**The Watch says "Waiting for iPhone…".**
The iPhone is out of reach or locked away. The command is sent when the iPhone is back in range; you can also cancel it.

**Something else.**
The strap sheet (tap the heart) shows the app's version and build. Include it if you contact support.
