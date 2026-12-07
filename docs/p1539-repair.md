# Rev15.2.19 — unattended idle lease

Kernel branch s9/p15-2-19-gpu-lease, installer fix/s9-p1539-installer. Exact kernel lock tools/p1539-kernel.sha. XNU pin unchanged. Build/flash once after CI succeeds and backup. For a polling control omit i37. To exercise new optional hybrid in the same build replace i37=2 with i37=3 (do not append both, or b33=0); never default early IRQ100. Same 280-byte boot arg cap. Candidate is not yet proven faster. i37=1/2 remain legacy options.

Use paired tools/s9-rev1539-auto.ps1. Prepare awake Home Screen, fixed brightness, Auto-Lock Never if available, radio OFF (Wi-Fi/Bluetooth/Location Services), close PuTTY. No Y/N/U or manual swipes.

1. Boot evidence, both polling and optional hybrid:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -CoolQualification -BootIrqEvidence
```
If i37=3, readback250, exact activation bracket and hybrid counters then one rollback to polling0/attached0/sleepers0. For no i37, read-only baseline. No repeated write on refusal. Don't compare unmatched boot totals as measured speedup.

2. GPU extended lease (prior 3 one-shot rounds need not repeat):
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -CoolQualification -GpuLeaseSeconds 300 -CoolWaitSeconds 180
```
Three independent five-minute A/B/A windows. Same script gestures each leg, no interaction. 600s optional instead (one lease per boot). Actual job and physical OFF required. Gauge signed battery power, not USB watts. If B stops early, don't rearm; report incomplete and verify rollback. In case of disconnect/unknown response, lease expires independently, no new writes before confirmed restore.

3. Progressive adaptive reason160 retry:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -CoolWaitSeconds 180
```
Isolated from GPU lease; no scratch or 832. Retry only on clean restore and fresh guard, within original budget.

4. DISP ladder unattended:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -DispLadder -MaxCycles 16 -OffSeconds 120
```
Corrected command4 -> rearm -> next arm. Optical not_observed, same guarded stock controls and isolated clock restoration. No composite/persistent low DISP.

5. Wi-Fi last, connected to stable network before test:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90
```
Candidate only B; stable epoch and actual RF avoidance needed. Preserve logs. No manual input. If exit2 safe incomplete, inspect rollback and cause; exit1 or unconfirmed restoration means stop, no further arm. Do not repeat APFS expansion/PosterBoard or old one-shot GPU proof. Native CI and device qualification separate from source/mock tests.
