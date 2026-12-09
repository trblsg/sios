# P1546 — Thermal First / Rev15.2.26
Installer fix/s9-p1546-installer; kernel s9/p15-2-26-thermal-first. One fresh workflow and flash, only after device cools naturally. Replace previous w43=1 with c46=1, NOT append both. Keep p122=1 p1277=1 p1278=2 p1279=1 and existing panel=1; omit i37. Same six-character extra argument budget (280 safe). Omit c46 for stock boot recovery. Profile activation starts when original TMU policy is enabled.

## Single short observation
Prepare Home awake, Wi-Fi OFF in Settings, fixed brightness, close PuTTY. If too hot, power off and unplug; no test needed. Run only:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1546-auto.ps1 -Port COM125
```
Default observation deadline 45s from entry with up to 10s for final readbacks; no retry, navigation, floor/GPU lease writes, screen toggles, or cooling wait. Read-only passive sampling; first read is temperature. Stops at BIG>=70C, LITTLE>=68C, GPU>=70C, battery>=42C, state>=3, invalid/stale sample or measured rapid rise >=2C/s in sampled intervals. Original critical protection remains in kernel. Any early stop means preserve logs and stop using device if hot, not rerun. No forced Home gesture. Output serial.log and thermal-first.json, including partial samples. OBSERVED_SHORT_SMOKE is not qualification or proof of watts. Automatic GPU admission may not occur during short observation or may still be active on exit; bounded watchdog stays in kernel. Auto lease once per boot, 600s/24 gates, old expiry/rollback. No repeat required. CPU cap after startup-ramp/first-present/quiet proxy. VSync 30fps maximum (20 if thermal budget calls for it); actual refresh unchanged.

Do not rerun P1545 WakeHome, long A/B tests, GPU600, LITTLE pulses, DISP ladder or WiFi reuse. Wrapped memory/direct FBO and bus writes remain blocked; P1546 does not promise the 1.8W target or guarantee lower temperature before actual logs. Optional Poster/chronod recovery helper suppressed, normal services unchanged; wallpaper may fail to recover if normal check-in fails. No automatic wallpaper freezing. Source contracts and host mocks separate from native/device validation.
