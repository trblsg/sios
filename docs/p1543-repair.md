# P1543 Rev15.2.23

Installer fix/s9-p1543-installer; kernel s9/p15-2-23-wake-graphics. Use prior P1542 boot args, replace i37=1/2/3 with w43=1 for WakeGraphics, or append w43=1 if enough boot budget. Do not enable global glblit=0/glwait=0/g2_bind=1/vblur=2. Check workflow 280 byte guard. Build once; polling IRQ is expected for diagnostic image. No optical checks.

## Independent wake graphics
Close PuTTY, Home awake, fixed brightness, Wi-Fi OFF. Keep thermal guards. No manual button action or CoolFirst. Script uses ordinary OFF/ON, no low clock or guarded panel arm.
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1543-auto.ps1 -Port COM125 -WakeGraphicsSuite -WakeOffSeconds 5
```
Or single -WakeGraphics -WakeProfile Baseline / Poster / DirectProbe / G2Control / G2Verified / ShaderBO. Same stock diagnostic for Baseline, Poster, DirectProbe, ShaderBO; only G2 comparator changes request/lease. Profiles report missed or partial coverage honestly. WallpaperFrozen is separate existing boot config only, not in suite; requires actual freeze evidence and matched boot control. No guaranteed runtime wallpaper freeze. Read wake-suite.json and per-run wake-result.json, serial.log and wake-snapshot.txt. Stop on uncertain ACK, missing rollback, unexpected blank/panic. No automatic recovery toggle.

## New power experiments
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1543-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -AutoFloor -FloorExtended -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1543-auto.ps1 -Port COM125 -DispLadder -MaxCycles 10 -OffSeconds 120
```
Stock ladder qualifies worker, stock, periodic, gate, then combined 440005; low clocks blocked. GPU adaptive already qualified; no repeat required. Optional GPU A/B/A only for matched power/thermal experiment, fresh boot one lease. Wi-Fi semantic observation optional after radio ON, same P1542 WiFiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90. No reuse policy relaxation. External USB power meter still needed for total watts.

Limits: native kernel build and device test required; no claims of permanent GPU gating, exact scanout, per-surface writer ownership proof, Poster cause, shader compile savings or Mesa cache/reclaim change. Source/host tests are separate.
