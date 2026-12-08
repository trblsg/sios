# Rev15.2.21 (P1541) paired test plan

Use installer branch `fix/s9-p1541-installer`, exact kernel ref `s9/p15-2-21-awake-auto`, and the paired script `tools/s9-rev1541-auto.ps1`. Preserve established boot arguments; no p1541 boot argument. Start from a recovered, clean boot. If booted with hybrid IRQ (i37=3), use the separate BootIrqEvidence run before stock-mode awake tests. Do not reboot between clean tests unless needed to recover from a failure.

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1541-auto.ps1 -Port COM125 -CoolQualification -BootIrqEvidence
powershell -ExecutionPolicy Bypass -File .\s9-rev1541-auto.ps1 -Port COM125 -CoolQualification -GpuOperational -GpuLeaseSeconds 600 -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1541-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -AutoFloor -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1541-auto.ps1 -Port COM125 -NoDispPilot -NoDispHold -CpuRetryExtra -MaxCycles 3 -OffSeconds 120
powershell -ExecutionPolicy Bypass -File .\s9-rev1541-auto.ps1 -Port COM125 -DispLadder -MaxCycles 12 -OffSeconds 120
```

The first command is conditional on hybrid IRQ. GPU operational is a single B lease (not a matched comparison); autonomous LITTLE is bounded and uses kernel pacing. CPU retry extra remains optional and may not be exercised naturally. DISP ladder retains short pulses and 5 s hold, then worker20, stock20, periodic stock sampling20, short stock gate5. It never issues long low holds. Stop on uncertainty, no automatic retransmit. No optical claims.

Separate optional follow-ups with clean state: `-WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90`; `-PosterCacheSeconds 120 -NoDispPilot -MaxCycles 3 -OffSeconds 90 -PostWakeSeconds 20`. Use known Wi-Fi link for the first; poster scope is cache evidence, not exact optical frame. A matched 600 s GPU A/B/A remains available without `-GpuOperational` if comparative evidence is needed. External input measurements are required for total device watts; battery power alone while charging is not that measurement.
