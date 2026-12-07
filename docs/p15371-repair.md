# Rev15.2.17.1 — one build, independent qualification

Kernel: s9/p15-2-17-adaptive-idle, exact lock tools/p15371-kernel.sha. Installer branch fix/s9-p1537-installer. XNU stays at cb31ff14801b1807b0f5f33ca2b08628ecbe022e. Use previous P1537 boot args; optionally append i37=1 for a single handoff-only IRQ100 boot (280-byte limit; not together with b33=0). No new boot-time policy flag.

Use the paired tools/s9-rev15371-auto.ps1, not an old host script. After build succeeds, backup and flash once. Fixed brightness, wallpaper, similar starting temperatures. For radio-off trials disable Wi-Fi, Bluetooth and Location Services in Settings. The host verifies Wi-Fi OFF, not the other two settings. Close PuTTY.

If i37=1 was included, first capture and restore boot IRQ:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15371-auto.ps1 -Port COM125 -CoolQualification -BootIrqEvidence
```
Requires terminal activation evidence and confirmed polling restore. Do not continue if restore unconfirmed.

USB ABI hotfix: kernel 51cd4dc81ddd560df5eb401f5ad2866ea38bd241 fixes nine missing CTLFLAG_KERN declarations for host-facing candidates and boot witnesses. The prior 8a440a8 firmware refuses these via USB with EPERM; script replacement alone cannot fix that. If already booted on the prior firmware, use PuTTY after the script exits: read `sysctl kern.hakios.p1522_ufs_irq` and `sysctl kern.hakios.p1522_ufs_irq_stats`. Only if mode is 100 and attached=1, request `sysctl kern.hakios.p1522_ufs_irq=0` once and confirm mode 0, spin_us=0, attached=0. On refusal/uncertain ACK stop, no repeated writes. Mode 0 by itself does not prove a pending boot attempt is terminal. Preserve old logs; do not label this a complete boot-IRQ qualification. Build the corrected pinned kernel before continuing candidate tests. Worker-only flush/scratch claim sysctls remain non-KERN.

Poster wake A/B/A (same boot, three stock-clock optical-reviewed cycles, cache only B, 30s post-wake window):
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15371-auto.ps1 -Port COM125 -PosterCacheSeconds 120 -NoDispPilot -VisualReview -MaxCycles 3 -OffSeconds 30 -PostWakeSeconds 30
```
Set Auto-Lock to Never if available and start at Home. At visible wake, inspect immediately and press Y/N/U on the PC without waiting for HOST PASS (key buffered after the pre-wake drain); five seconds maximum at the final prompt. No review is sent if display has already blanked. After confirmed review the host uses one ordinary Home navigation; if the 30s post-wake window truncates, the trial is incomplete and no further arm. Never press Power/Home on the phone during the trial unless using ManualPower. Cache hit evidence means avoided native pipeline creation, not total heat savings.
If the previous run stopped with review_pending=1, reboot (no reflash), then run BootIrqEvidence to restore polling if i37=1 was used. Do not retry review or rearm a pending cycle. The host-only wake timing fix does not change the pinned kernel. No global display-link pause, direct FBO or disk shader cache.

Expanded APFS and optional independent GPU/adaptive stages:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15371-auto.ps1 -Port COM125 -CoolQualification -ExpandedApfs -ApfsUseSeconds 300 -GpuAwakeSeconds 60 -AdaptiveSeconds 120 -CoolWaitSeconds 120
```
Each stage restores before next; skip on insufficient headroom. GPU: swipe once only on physical OFF prompt, observe display. New APFS slots 2/3 must have normal hits to claim expanded use, even if old roots qualify.

DISP ordered isolated ladder; optical review mandatory:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15371-auto.ps1 -Port COM125 -DispLadder -VisualReview -MaxCycles 12 -OffSeconds 120
```
Stop once all ordered pulses and holds are reviewed and transport clean; no sustained/composite approval.

Wi-Fi last, with radio ON and stably linked:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15371-auto.ps1 -Port COM125 -WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -VisualReview -MaxCycles 3 -OffSeconds 90
```
A/B/A only, B bounded reuse. No inflight merge or old history replay; pending-only and no strict match are not RF avoided. Do not force extra scans to produce a hit. Same link epoch and exact rollback required.

No automatic repeat after unknown ACK, visual failure, unsafe thermal, transport fault or unconfirmed restore. Preserve each report directory. Do not rerun scratch/write or 832 just to get a pass. Optional stages can be omitted; no new flash needed to switch candidates. If incomplete, retain logs and review before retry. Native build/hardware/power still require validation; source contracts and PowerShell mocks are not device results.
