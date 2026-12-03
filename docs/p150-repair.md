# Rev15 installer and automatic suite

Kernel branch s9/p15-guarded-platform-idle; installer fix/s9-p150-installer, tools/p150-kernel.sha exact kernel SHA. Keep prior successful Rev14.9 boot args including panel=1 p1277=1 p1278=2 p1279=1. No new boot args. Do not reuse old workflow SHA.

After flash, boot, leave unlocked awake on Home Screen, close PuTTY, run:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15-auto.ps1 -Port COM5
```
Default one guarded 75s OFF cycle. Console USB button lock automatically sends normal HID lock button once for OFF and once for wake; script validates current screen, arm/park and phase, awaits button release and OFF/wake evidence; never retries an uncertain toggle. Do not press physical Power while automation runs. The host parser accepts a complete USB release ACK embedded mid-line in concurrent userland logging (Rev15 hardware capture 114105 L12081); exact text and terminating newline, refusal precedence and all phase/rollback checks are retained. Inspect panel at wake, unlock and respond Y/N/U once. Kernel requires actual visual review before rearm; no automatic false PASS. On unexpected transition, thermal stop, uncertain command or rollback failure stop and recover manually. If USB button injection is unavailable, fresh reboot and use -ManualPower.

Optional -MaxCycles 3 enables adaptive same-boot cycles (max 4), stops early if stage5 + actual floor598 + presenter and fast retry witnessed; visual review each cycle. -Profile Rev15Control disables new fast retry; -Profile Rev15Composite adds existing ABOX clock release/WiFi backoff/touch polling (functional peripheral test skipped, not certified). PM_FAST and Composite149 tests skipped. -OffSeconds 90 -UsbMeter optional external meter, no final OFF snapshot in meter mode; -SampleDuringOff diagnostic only. Default no periodic OFF reads but final passive OFF snapshot is a measurement disturbance, recorded as such.

Output rev15-* with serial.log, platform-before/after, platform-off-final, result.json, module.json, results.json. Exit 0 exercised + host/visual pass, exit1 failure/incomplete, exit2 panel passed but required event/qualification unobserved. FVP/MIF/INT/DISP/PD/UFS hold marked BLOCKED, not PASS. Battery signed watts are not total input. No new unsafe hardware writes or generated storage workload.
