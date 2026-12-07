# Rev15.2.18 unattended test plan

Kernel branch s9/p15-2-18-auto-idle, installer fix/s9-p1538-installer, exact lock tools/p1538-kernel.sha. XNU pin unchanged. Build and flash once after successful CI and backup. Optional experimental boot IRQ: replace existing i37=1 with i37=2 (same 280-byte budget; do not append both or b33=0). No i37 flag means polling; i37=1 retains previous late policy. i37=2 may refuse early, not guaranteed improvement.

Use tools/s9-rev1538-auto.ps1. Before starting: close PuTTY, Home Screen, fixed brightness, Auto-Lock Never if available, no new passcode changes, Wi-Fi/Bluetooth/Location Services off for thermal tests. Do not touch the device during tests. No visual prompt by default. Optical not observed; user's clean panel assumption is not a measured result.

If booted i37=2 (or i37=1), collect and restore polling first:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1538-auto.ps1 -Port COM125 -CoolQualification -BootIrqEvidence
```
Check terminal activation and mode0/attached0; stop if unclear. Do not repeatedly write or rearm.

Awake new progressive adaptive and repeated GPU:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1538-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -GpuAwakeSeconds 60 -GpuRounds 3 -CoolWaitSeconds 180
```
No manual swipe. A real job witness is required, and each new GPU round requires stock restore and new readiness. Safe incomplete if no job or headroom. Preserve thermal / storage guards.

Isolated DISP ladder:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1538-auto.ps1 -Port COM125 -DispLadder -MaxCycles 16 -OffSeconds 120
```
No VisualReview. Kernel-only closure and assumed masks, never optical pass. Automatically runs missing stock controls. Stage 5, normal thermal and stock400 restoration still required. Stops on refusal, uncertainty or limit. No composite or sustained low DISP.

Wi-Fi last, after turning on and connecting to a stable known network before test:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1538-auto.ps1 -Port COM125 -WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90
```
No intervention during run. Don't induce scans. Preserve logs. Exit 2 is incomplete evidence, not necessarily fault. Exit1 or unconfirmed rollback: stop and review, no next arm. Don't rerun old APFS, scratch949 or Poster cache purely for prior evidence.

No native build or physical test locally; source contracts, fixture generation and PowerShell mock tests only.
