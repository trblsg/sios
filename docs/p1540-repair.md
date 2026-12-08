# Rev15.2.20 / P1540 — paired diagnostics

Installer branch `fix/s9-p1540-installer`; kernel `s9/p15-2-20-disp-trace`, pinned by `tools/p1540-kernel.sha`. Keep existing P1539 boot args (including p1277=1 p1278=1 or 2 p1279=1, and p12754=6); no p1540= boot-time control. Build/flash only after native CI succeeds. The separate host-only hotfix on `fix/s9-p1539-installer` works without flashing the current P1539 kernel; do not mix its script with this pair.

Recover/reboot after any missing ACK or unknown restoration. Fixed Home Screen, brightness, radio OFF for first three, close PuTTY. Run separately:

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1540-auto.ps1 -Port COM125 -CoolQualification -GpuLeaseSeconds 300 -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1540-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1540-auto.ps1 -Port COM125 -DispLadder -MaxCycles 16 -OffSeconds 120
```

GPU requires complete matched A/B/A, physical OFF + jobs + stock restore; only exact retired ACPM arrivals are benign, no hard error waived. Floor logs include native I/O identity and restore tick split, not application attribution. DISP runs worker controls 410020/410060 before corresponding long low holds, alongside stock 400020/400060. Low holds require a new terminal trace plus old readbacks and completion ACK; no retries or optical claims. Serial `p1540-disp` phase/ticket/timing distinguishes wait ACPM, dwell relock, restore and gate reopen as long as USB still alive. Missing ACK still stops; no conflicting forced restore. To isolate transport, use `-NoDispPilot -WorkerOnly -StockHoldSeconds 20 -MaxCycles 1 -OffSeconds 120` instead of ladder.

For IRQ comparison use independent, matched cold boots of same kernel: polling (omit i37) versus hybrid (i37=3; no duplicate i37 or b33=0). Capture `-CoolQualification -BootIrqEvidence` once per boot. No conclusions from unlike workloads. Wi-Fi last, after stable network connection: `-WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90`. Preserve logs. Do not repeat low command after an uncertain completion. EAGL/Wi-Fi benefit and reduced LITTLE restoration latency remain unproven until hardware evidence. Signed battery energy is not USB input power.
