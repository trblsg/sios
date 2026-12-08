# Rev15.2.22 paired test plan

Installer branch `fix/s9-p1542-installer`; kernel ref `s9/p15-2-22-runtime`. Keep established boot args, no P1542 boot override. Recover cleanly before flash, use the new paired script. Close PuTTY. Home Screen at fixed brightness, radios OFF for awake tests. No optical check or manual interaction required by the script.

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1542-auto.ps1 -Port COM125 -CoolQualification -BootIrqEvidence
powershell -ExecutionPolicy Bypass -File .\s9-rev1542-auto.ps1 -Port COM125 -CoolQualification -GpuOperational -GpuAdaptive -GpuLeaseSeconds 600 -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1542-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -AutoFloor -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1542-auto.ps1 -Port COM125 -DispLadder -MaxCycles 10 -OffSeconds 120
```

First command only if hybrid IRQ is active (i37=2/3). No reboot between successful tests. GPU adaptive is a new policy, not a repetition of the already-qualified 10 s grace. CPU auto logs close reason, guard masks, completed aborts and crossing write path. DISP ladder is stock only (410020, 400020, 420020, 430005); never sends low hold or pulse. Stop if missing ACK/rollback or kernel fault; no retry on uncertainty. Prior P1541 extra CPU retry not re-run unless needed.

Optional later tests (radio OFF for Poster, linked Wi-Fi for reuse):
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1542-auto.ps1 -Port COM125 -PosterCacheSeconds 120 -NoDispPilot -MaxCycles 3 -OffSeconds 90 -PostWakeSeconds 20
powershell -ExecutionPolicy Bypass -File .\s9-rev1542-auto.ps1 -Port COM125 -WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90
```

These runs collect new backend/rejection telemetry; no promise of cache hit. Optional new matched GPU A/B/A: omit -GpuOperational but keep -GpuAdaptive and 600 s. Requires fresh boot and stock IRQ. Existing battery reporting is not total input power; use an external meter separately for watt attribution. No exact scanout or app attribution claims. No low DISP writes until root cause isolated.
