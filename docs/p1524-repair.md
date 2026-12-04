# Rev15.2.4 unattended qualification

Use installer branch `fix/s9-p1524-installer`, kernel_ref `s9/p15-2-4-unattended-qualification`, previous Rev15.2.3 boot args and unchanged XNU pin. Build a new workflow run, not a rerun of an older commit.

Prepare S9 awake/unlocked on Home Screen, disable automatic lock if available, close PuTTY, connect serial. Run Windows PowerShell 5.1:

```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1524-auto.ps1 -Port COM125 -Integrated -MaxCycles 12
```

The default integrated suite automatically sends power events and host-only closure. No Y/N prompt or simulated optical pass. Baseline stock qualification precedes independent candidate/stock windows. A hot Stage 0 baseline stops early; retry and stock controls are skipped when prerequisites are absent, rather than inventing results. GL/APFS can continue independently. Stock 400 MHz 20/60-second controls run last when eligible. `-MaxCycles` bounds baseline cycles, not the complete integrated suite. `-IncludeIrq` adds independent IRQ100 and stock return with read fingerprints; backup first. Output includes integrated.json and child serial/reports. Missing workload evidence is not failure of the candidate; exit 2 means incomplete requested evidence. Uncertain transport, thermal hard stop, unexpected screen blank/lock or failed restore can stop the run. No automatic unlock/security changes or reboot.

Standalone stock control: `-StockHoldSeconds 20 -MaxCycles 3` (60 requires 20 same boot). Actual low-clock ladder is separate: `-DispLadder -VisualReview -MaxCycles 12`; long low holds require corresponding stock controls on that boot. Manual optical review remains mandatory for real clock trials; host-only closure cannot approve them. Once a DISP attempt has occurred, unattended mode refuses that boot. Keep the full report tree. Host/frame PASS is not optical PASS; visual=not_observed is expected unattended. Do not repeat an uncertain write.

## Host hotfix: ordinary iOS blank after review

The first hardware run 121705 confirmed Stage 5 and clean closure but iOS blanked the Lock Screen after approximately seven seconds. The host script now sends one ordinary Home button after confirmed host closure; a clean ordinary blank is recorded as a truncated wake window, not failed guarded panel wake. Before the next cycle (or required awake rollback), an already reviewed, unarmed, no-clock-pilot boot may use one verified ordinary wake followed by Home. No authentication entry, no repeated toggle, no relaxed panel fault/owner/thermal guards. Home ACK is not proof of Home Screen; scene evidence is reported separately. The host hotfix uses the original Rev15.2.4 kernel without rebuilding. If iOS does not accept normal navigation or a pre-review blank/fault occurs, stop safely.

## Host hotfix 2: PowerShell 5.1 multi-cycle JSON

Read JSON arrays into a variable before indexing, validate each baseline row and stock profile. Both baseline and single candidate result parsing are corrected. Optional `-Integrated -ResumeStock .\rev1524-20261204-122933\00-stock` reuses a clean existing stock report without repeating the baseline suite, while the next child still verifies the live boot nonce and exact reviewed cycle count before changing controls. Uses a new output directory. Resume only on the same boot, with matching OFF duration; no bypass of live preflight. Existing A0 stock comparison remains in the independent plan.
