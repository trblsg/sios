# Rev14.9 installer and serial suite

Kernel branch s9/p12-4-guarded-thermal-rev14-9; exact kernel source lock tools/p127149-kernel.sha. Keep all successful Rev14.8 boot arguments, including panel=1 p1277=1 p1278=2 p1279=1. No new boot argument. XNU fork pin retained with deterministic presenter overlay.

Close PuTTY, fresh boot, interactive PowerShell, replace COM5:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev149-capture.ps1 -Port COM5
```
Default one short and one long guarded baseline. Inspect display immediately at WAKE and unlock; follow prompts. Reboot before each separate invocation, not each trial in a suite. Stop on uncertain ACK, thermal stop, panel or rollback failure.

Presenter isolated A/B/A:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev149-capture.ps1 -Port COM5 -ShortCycles 0 -LongCycles 1 -Profiles Baseline,Presenter,Baseline
```
Auto stage qualification then A/B/A:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev149-capture.ps1 -Port COM5 -WarmupAuto 3 -ShortCycles 0 -LongCycles 1 -Profiles Auto,AutoPresenter,Auto
```
Use Auto,Retry,Auto to isolate early CPU/UFS retry; Auto,Composite149,Auto for integration. Warmup is not measurement. Stop if stage5/floor qualification unavailable. PM separate suite WifiPMOff,WifiPMOn,WifiPMOff, same network; script requires actual fresh association, GET_PM and connectivity confirmation. No periodic OFF sampling by default after admission; -SampleDuringOff diagnostic only, compare separately. -UsbMeter records external input watts separately. No FVP/INT/MIF/DISP writes or unused PD off in this revision; UFS hold remains fenced.

Output rev149-* directories: retain raw serial.log, before/after snapshots, module.json, power.json, result.json and results.json. Panel PASS separate from module exercised; compare actual residency and stage at start. Battery-side watts with USB attached are not total system watts. Native compile and physical tests pending.
