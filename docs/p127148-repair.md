# S9 Rev14.8 installer and qualification

Workflow branch fix/s9-p127148-installer; kernel_ref s9/p12-4-guarded-thermal-rev14-8. Exact kernel lock: tools/p127148-kernel.sha. Keep successful Rev14.7 boot args (including p1277=1 p1278=2 p1279=1, panel=1 and guarded thermal/GPU options). No new boot arguments. Prior XNU lock unchanged. Source manifest p127148_revision=148; native symbol checks required.

Close PuTTY and reboot into the freshly flashed build, unlock to Home Screen and keep brightness fixed. Run from interactive Windows PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\s9-rev148-capture.ps1 -Port COM5
```

Replace COM5 with your device port. Default Baseline runs 10 short (5s) and 3 long (110s) OFF cycles in one boot. Follow prompts: READY/Y, press Power once to turn OFF, WAKE/Power once, inspect immediately and unlock, Y/N/U on computer for visual review. Exact cumulative guards and review required before rearm. Thermal stop, invalid boot nonce, refused/uncertain ACK, visual defect, failed rollback stop the suite; do not force the mask or retry arm. Each separate invocation requires a clean reboot (same flashed build), not reflash.

After baseline qualifies, compare individually:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\s9-rev148-capture.ps1 -Port COM5 -ShortCycles 0 -LongCycles 3 -Profiles Auto
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\s9-rev148-capture.ps1 -Port COM5 -ShortCycles 0 -LongCycles 1 -Profiles Baseline,Auto,Baseline
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\s9-rev148-capture.ps1 -Port COM5 -ShortCycles 0 -LongCycles 1 -Profiles Auto,Audio,Auto
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\s9-rev148-capture.ps1 -Port COM5 -ShortCycles 0 -LongCycles 1 -Profiles Baseline,WifiBackoff,Baseline
```

Auto runs existing staged floor and ABOX qualification, which may not complete in a single 110s trial. Only compare matched actual stage/residency; an owner ACK is not power qualification. Audio adds QCH/SYSPOWER experiment, requires actual pause/resume evidence and playback check. Additional separate profiles TouchPoll, TouchSense (explicit confirmation; Power wake only), Governor, Composite (Auto + audio clocks + Wi-Fi backoff + touch poll). Wi-Fi firmware PM must be compared separately using WifiPMOff,WifiPMOn,WifiPMOff, reconnect on each prompt; reboot before non-PM comparisons. Do not mix other profiles with PM sequence. Use -UsbMeter if an external meter is available; enter measured stable OFF mean watts at prompt, not an estimate. -PowerSeconds range 90–120, total cycles 1–64. Default Baseline leaves all new saving controls off.

Output rev148-* with per-cycle raw serial, before/OFF/after snapshots, profile, review, power.json (long cycle), result.json and results.json suite summary. Submit entire directory. FG battery-side watts while attached to USB are not total consumption. Actual USB meter data optional, separately identified. No FVP writes, MIF/INT SET, PD off, DISP relaxation, CPU_OFF, SHUB LDO37 cut, charger policy changes or new panel hardware writes. FVP and PD probes are passive. Native compile/flash/physical testing still required.
