# Re-check 10 Dec 2026: raw outputs

Verbatim command output behind the numbers in `docs/recheck.md` (trimmed to the relevant lines). The scripts that produced them were scratch files and are not in the repo.

## Fresh clone of b589bf8

```
$ tools/test.sh
Overall Summary: 248 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 0 orphans |
Executed test suites: (28/28)   Total execution time: 10s 664ms
$ tools/export.sh all
exported Web -> build/web/index.html
exported macOS -> build/macos/Moo.zip      (64,370,382 bytes)
exported Windows -> build/windows/Moo.exe  (112,824,992 bytes)
$ git status --short        (empty)
$ shasum -a 256 build/web/index.pck   (two exports in a row, same)
c7167ae60ad9c033a8336e68bcc380c0f7197e00a68b1933b5d55b6353c14e67
$ shasum -a 256 <repo>/build/web/index.pck ; curl -s https://moo.ontwrpn.com/index.pck | shasum -a 256
b279792d44a16d5a61b7d5f319b919de27707c5045c8aa15fe6aeaf27a4ac4f7   (both; 3,556,500 bytes like the clone's; built 19:41, the minute of b589bf8)
```

## Soak

```
START 2026-12-10T20:12:27 runs=1000 hours=0.00
run=1 nodes=20 objects=1810 orphans=0 resources=73 memory_mb=32.5
run=100 nodes=20 objects=1814 orphans=0 resources=73 memory_mb=32.8
run=500 nodes=20 objects=1815 orphans=0 resources=73 memory_mb=32.8
run=1000 nodes=20 objects=1815 orphans=0 resources=73 memory_mb=32.8 seconds=339.4
RESULT clean after 1000 runs
```

## Bot statistics (Run, 1/60 s steps, seeds 13 + 7919·i)

```
=== careful  n=1000 cap=90
score mean 23.1  median 23  p10 14  p90 33  max 47
causes { "dawn": 1000 }
farmer lamps 12153 fakes 2759 (23%) looks 9216  grandma looks 2310  barks 0
look without shadow 0  min shadow before look 0.600  gap between looks min 4.15 mean 7.86
haul [calf,cow,prize,chicken,scarecrow,laundry,dog] [5829, 6075, 412, 14546, 374, 557, 89]
29.7% Wrong animal | 18.5% Earth is out of cows | 18.0% It does not moo | 17.5% The crew thanks you | 8.9% The dog | 7.4% The one with the ribbon
=== hero  n=1000 cap=90
score mean 47.7  median 47  p10 39  p90 57  max 76
farmer lamps 11895 fakes 2662 (22%) looks 9452  grandma looks 2403  barks 515
look without shadow 0  min shadow before look 0.600
95.3% Earth is out of cows | 4.2% The dog has taken command
=== reckless1  n=1000 cap=90
score mean 47.8  p10 38  p90 57; catches 1000 by hour [975, 22, 3, 0, 0]
look without shadow 0  min shadow before look 0.600
94.0% Earth is out of cows | 5.5% The dog | 0.5% The one with the ribbon
=== never_let_go  n=1000 cap=90
score mean 21.3  p10 12  p90 32; elapsed median 33.267; causes { "no_lives": 1000 }
catches 3000 by hour [1704, 898, 362, 33, 3] by { farmer: 2977, grandma: 23 }
look without shadow 0  min shadow before look 0.600
80.0% The one with the ribbon | 13.6% Earth is out of cows | 6.1% The crew | 0.3% The slipper
=== calves_only  n=1000 cap=90
score mean 4.4  p10 1  p90 9
79.6% Acceptable | 14.3% The crew | 5.9% Wrong animal
=== prize_camper  n=1000 cap=90
score mean 36.8  median 36  p10 29  p90 46  max 68; causes { "dawn": 1000 }
=== careful  n=300 cap=60
score mean 15.6; elapsed min 60.000 max 60.000; fakes 25%; look without shadow 0; min shadow 0.600
38.3% Wrong animal | 25.0% ribbon | 13.7% It does not moo | 13.0% crew | 9.0% dog | 1.0% Earth is out of cows
=== hero  n=300 cap=60
score mean 29.5; elapsed 60.000; fakes 24%; look without shadow 0; min shadow 0.600
49.3% ribbon | 45.7% Earth is out of cows | 5.0% dog
=== careful  n=300 cap=150
score mean 39.0; elapsed 150.000; fakes 23%; look without shadow 0; min shadow 0.600
72.3% Earth is out of cows | 12.7% dog | 5.0% Wrong animal | 4.7% crew | 4.3% It does not moo | 1.0% ribbon
=== hero  n=300 cap=150
score mean 78.8; elapsed 150.000; fakes 23%; look without shadow 0; min shadow 0.600
94.0% Earth is out of cows | 6.0% dog
```

Total: 7,200 nights (6 × 1000 at 90 s, 4 × 300 at 60 and 150 s). "Stamp says COW but top is not a cow": 0 in every set.

## Broken files (Scores, BoothConfig, SessionLog on throwaway user:// paths)

```
scores empty / truncated / garbage / array / wrong_types / other_json -> {"entries":[],"version":1}
scores neg_and_huge  -> kept: score 99999999999, score -5, name trimmed to "BBB"
scores 1000 entries load 66681 us (table trimmed to 100)
20 submits 221831 us; file ok=true
booth empty / garbage / wrong -> vol 0.8 music true cap 90.0 screen 0
booth huge_vol -> vol 1.0 cap 150.0
10000 log rows: 410056 bytes, 1444.2 us/row avg (open+seek+close each)
append at 10k rows 137 us
```

## Flashes (tools/check_flashes.py on new takes)

```
take_catch  (seed 15, frames 3120+600, no catch in it): worst 1.0 flashes/s
take_hero   (seed 15, frames 4800+600):                 worst 1.5 flashes/s
take_catch2 (seed 1 reckless, frames 380+360, slipper): worst 0.5 flashes/s
```

## Browsers (Playwright 1.65, https://moo.ontwrpn.com, 10 Dec ~20:20)

```
chromium headless 1920x1080: ready 15.4 s; 60 fps x4 windows of 5 s, worst frame 17 ms; JS heap 116→53 MB; console: none
webkit   headless 1920x1080: ready 13.5 s; 60 fps, worst frame 18–26 ms; console: 1 WebGL extension warning
firefox  headless: stalls at 9% after 90 s;  firefox visible window: ready 21.0 s, no errors
chromium 4 Mbit/s, 150 ms, cache off: ready 30.9 s
chromium 9 Mbit/s, 60 ms, cache off: ready 27.9 s; reload with cache: 13.4 s
sizes: 1366x768 → 1280x720 ×4 centred; 2560x1440 ×8; 1920x1080@2 ×12; 3840x2160 ×12; 1512x982@2 → 1440x810 ×9;
       iPhone 14 sideways 533x300 ×5, upright 320x180 ×3; no scrolling anywhere; lang="en"
after a key press closes the loader (Chromium and WebKit): a night is running, clock 00:08, 2.5 s later
```

## Contrast (WCAG ratio, text colour on background, from scripts/game/style.gd)

```
fg/bg      BAR(#121428) SKY(#1b1f3b) INK(#0e1020) SKY_LOW(#262b52)
TEXT       15.4     13.6     16.0     11.5
MUTED       5.9      5.3      6.2      4.4
GOLD       13.1     11.6     13.6      9.8
DANGER      5.6      5.0      5.8      4.2
LAMP       12.8     11.3     13.3      9.5
GOOD       11.0      9.7     11.4      8.2
DANGER under protanopia #65635e: 3.0 on BAR, 3.1 on INK
```

## Test suite, 12 runs and mutations

`tools/test.sh` 12 times in a row: 248 cases, 0 failures every time; gdUnit time 10.7, 10.8, 11.3, 11.4, 12.0, 12.0, 12.6, 12.6, 14.9, 20.1, 31.4 and 127 s (the last four under load from other runs). Mutation results are in the report's table.

## Site and webhook

```
HTTP/2 200; cache-control: no-cache; x-content-type-options: nosniff; x-robots-tag: noindex, nofollow
index.wasm: content-encoding gzip, 10,084,286 bytes (39,514,754 raw)
certificate: Let's Encrypt, notAfter=Mar 10 07:43:22 2027 GMT
index.icon.png 200; index.apple-touch-icon.png 200; /favicon.ico 404; unknown path 404 (plain nginx page); robots.txt "Disallow: /"
<head>: title "Moo · be the moon", description present, no og: or twitter: tags
GODOT_CONFIG "args":[]; the page reads only ?sim and ?still (loader preview)
webhook moo-web, last delivery 2026-12-10T18:41:34Z → 200 "Deployment queued."
```

## Real user files

```
scores.json  27d604e5cbf956e32d5533d766d7b8841dff68c91e84f600ebad6a06f2e80648   before and after every run of the day
sessions.csv 832d53affb9904d63b825a23e066b9fd405de20b0228d79dbb52e32b0ea6e2cb   before and after
```
