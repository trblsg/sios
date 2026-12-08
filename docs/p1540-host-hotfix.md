# P1540 host-only qualification hotfix (retained P1539 ABI)

This script works with the verified Rev15.2.19 kernel (8598ad8); no flash is necessary for the host correction. It does not pretend the kernel has a new revision. Recover/reboot after the uncertain cycle-06 before any further trial.

- GPU lease: collect the retained P1537 ACPM queue witness at both ends and again at a separate readback. A single empty-snapshot publication race is accepted only with exact same sequence, one-slot modulo advance, valid empty live queue at endpoints, answer progress, stable last-event identity and unchanged hard-error counters. Multiple or unproven races stop the A/B/A as incomplete restored. Timeouts, mismatch, retry changes, stale, full, invalid indices and uncertainty are not waived. Preserve failed-leg report in the A/B/A JSON.
- DISP: require non-mutating worker-only 20s and 60s controls in addition to stock clock controls before the corresponding low holds. One control per reviewed cycle. ACK is still required; heartbeat is never rollback or clock proof. Track heartbeat counts and host elapsed silence independently of the truncated ACK buffer. Never extend the deadline or resend a missing ACK.
- Keep the kernel revision gate, panel rearm, radio/thermal, UFS and GPU restore guards. No optical result inferred; no USB input watts inferred.

Commands from the existing Windows directory, after updating the script:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -CoolQualification -GpuLeaseSeconds 300 -CoolWaitSeconds 180
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -DispLadder -MaxCycles 16 -OffSeconds 120
```

For a transport-only isolation trial instead of the ladder:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1539-auto.ps1 -Port COM125 -NoDispPilot -WorkerOnly -StockHoldSeconds 20 -MaxCycles 1 -OffSeconds 120
```
The worker-control bit does not prove a low clock is safe. If a hold still loses ACK, stop and recover; do not send further commands. Phase-level kernel telemetry, causal native I/O attribution, faster rollback, matched IRQ boot comparison, and EAGL/Wi-Fi efficacy are not established by this host fix. Test: npm run test (source guard + PowerShell mocks; no physical device).
