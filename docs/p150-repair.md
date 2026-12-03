# Rev15.1 host suite on Rev15 kernel

Kernel branch s9/p15-guarded-platform-idle; installer fix/s9-p150-installer; tools/p150-kernel.sha is unchanged. Kernel p150_revision=150. No new kernel, boot arguments, build or flash required for this host-only revision.

## Resume qualification without reboot

Leave the phone unlocked and awake on Home Screen and close PuTTY:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev15-auto.ps1 -Port COM125
```

Default up to three guarded 110s OFF cycles. First invocation infers the cumulative count from live kernel witnesses, not a local report or guessed counter. Fresh boot is accepted; a reviewed guarded boot is accepted only when DCS28/DCS29/clean/visual_pass/cycles/reviewed/park/adopt/release/epoch match, rearms=cycles-1, direct admission and rollback are clean, no pending/fault/lease/owner/thermal stop, and the guard retained frame/shadow/trigger. The p1278 reviewed field is a mode bitmask (4), not the cumulative count; post_gen retains the last completed generation, while post_active must be zero. The 64-cycle limit is enforced. The nonce and live admission witnesses are checked again before the one-shot kernel rearm. No reset of counters, no fabricated review, no retry of uncertain writes or power events. An interrupted or unreviewed cycle still requires recovery/reboot. Stage 4/5 is retained if the live boot is the same and clean. A new boot starts from its own actual stage. Within a single suite a changed boot or inconsistent cumulative count stops the run.

Each cycle automatically sends one USB button lock for OFF and wake; exact release ACK may be embedded in userland log text. Operator unlocks and visually reviews Y/N/U after wake. Do not touch the phone during OFF. The script stops on failed review, transport uncertainty, thermal stop or other fault. If the USB button is unavailable, use -ManualPower after appropriate recovery. -FreshBootOnly rejects an existing reviewed boot on first invocation.

- MaxCycles 3 (default; max 4) and OffSeconds 110 (default). MaxCycles 1 is available for a short single-cycle continuation, without requiring a fresh boot. The suite stops early when Stage5 active floor, presenter and requested UFS retry event are witnessed, with at least two newly observed clean transport cycles. Stage 5 is not automatically ABOX qualification: report abox_driver_ok separately.
- Rev15Control disables fast retry; Rev15Composite adds existing ABOX/Wi-Fi backoff/touch polling options, peripheral functional status remains SKIPPED. Default profile Rev15; p127149_retry remains 0. No CPU guard/thermal/backoff policy change. No artificial I/O or mandatory PM_FAST/Composite tests.
- Optional -UsbMeter records an operator external input reading separately in power.json/results.json; use at least 90s (default 110). Battery fuel gauge and input policy mA do not prove USB watts. A connected USB input reading alone is not battery-corrected device dissipation. Default one passive final OFF snapshot; meter mode omits it. SampleDuringOff diagnostic only.

Output rev151-* with serial.log, snapshots including snapshot-admission.txt, platform-before/after, platform-off-final, result.json, module.json, results.json and suite.json. Local cycle ordinal and cumulative bootPrior/bootCycle are separate. Exit0 requested evidence observed and panel review passed; exit1 failure/incomplete; exit2 reviewed panel pass but requested module/transport evidence incomplete. CLEAN_OBSERVED is limited to sampled transactions with zero sticky uncertainty/timeouts, not proof the old race caused every timeout. UFS retry NOT_EXERCISED is not failure or PASS. Raw counters include queue anomalies and thermal/blocking intervals.

## DISP/MIF/INT/PD qualification boundary

Existing DISP boot opt-ins are present on the reviewed hardware (enabled=1) but the legacy p545_disp_dpu_quiesce/restore explicitly refuse p1278_hold or p1462_closed; entry requires unmasked trigger. Guarded Shallow holds the DPU and masks trigger. New host report records a passive stock-path snapshot and the actual blocker; it does not authorize a pilot. The park-aware implementation is deliberately deferred until a separate kernel ownership protocol is verified. Do not remove these interlocks or unmask the sleep guard to force an old pilot. FVP/MIF/INT/DISP/PD/UFS hold remain BLOCKED.

Park-aware design requirements for a subsequent kernel revision: a dedicated sublease tied to the exact park epoch; verify immutable frame/shadow/trigger, retained DMA idle and DSIM FIFO empty before a bounded domain8 transition; mutually exclusive legacy DISP owner and park sublease; no DPU unmask or release by DISP; validate exact stock path, stable other bus paths and physical domain witness; 200MHz pulse before 134MHz and actual selected-clock readback; always restore 400MHz exact path before park adoption/DCS29, including timeout or input demand; no panel_lock/DPU lock held during ACPM transaction; preserve fail-closed fence and sticky uncertainty; actual new scanout plus visual review before qualification. No MIF cap/INT writes based solely on conditional table, and no PD writes based solely on status. Separate read-only stock-path observations from ownership qualification.

## Verification

Host AST/mocks exercise fresh/resumed reviewed counts, bitmask and retained post generation, incomplete review and interrupted rearm rejection, stale nonce, owner/guard fault, limit, one-shot USB button and ACK interleaving, suite coverage and transport uncertainty. Reconstructed 120316 snapshot witness tested when logs are present; not a new live hardware capture. Native kernel is unchanged. Hardware resume path still needs one actual run.
