# S9 P1278.1 Rev8.1 — Harvest1 host-only

Existing firmware: kernel 3c45996fd75320e8cf2326511983b2bb1932e04d, installer 780c62826f98987df061026ad1a2a2d6d880a450; ABI 6/7/81 unchanged. No new firmware build, flash, boot args or voltage changes. Stop old runner, extract into a clean folder, close PuTTY, keep USB connected.

Windows PowerShell:
```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\s9-p125-timer-serial.ps1 -Port COM125 -P12754 -Scenario Harvest -Execute
```

One bounded normal-use session, not a scripted A/B/A test. Do not intentionally heat device or repeatedly wake. Wait for HARVEST READY: if OFF, wake/unlock normally once; if already ON, use normally. No Y/N sequence. N stops at any point during capture. HARVEST CAPTURE means observe normal UI; no more prompts. HARVEST RESULT means the session ended. Lock screen if warm, do not immediately repeat. If UI becomes abnormal, press N, stop. If cleanup unconfirmed, do not assume controls are off; recover device if necessary.

Harvest removes the Simple2 artificial 60/59/60 cold admission and 64/63/65 early stop, not safety. Existing hard host ceiling 67/66/68 C (BIG/LITTLE/GPU), battery <45 C, valid TMU age <=2s and kernel guard unchanged. During serial reads, live raw CPU/GPU/battery temperatures use same hard limits. No deliberate temperature target; no kernel thermal writes. Skip starting new controls if BIG>=65 C and rapidly rising (slope>=2000 mC per guard sample), retain already acquired evidence. No need to wait to reach low temperature. If hard limit reached, restore immediately, keep existing evidence, end. No extra test to finish a fixed duration.

Active path checks revision, same-boot identity, clean baseline and ownership. Only lower-only Active CPU and Mali IRQ requested once before natural wake (or ON if already awake); G2 requested once while ON under existing native eligibility. Do not bypass native refusal; explicit rejected/zero readback is recorded, independent eligible controls may continue. Lost ACK, IRQ fault/fallback, stale data, thermal stop, changed boot or operator abort cause cleanup/stop. No foreign owner takeover, no rearm, no panel/AutoIdle/DVS/MIF/INT/PSCI writes. Target foreground window up to 10s, wake wait up to12s, overall control budget 25s plus bounded serial operations/rollback. These are host deadlines, not a new kernel lease. If host disconnects or process is killed, rollback cannot be guaranteed. Keep USB and console running until cleanup completes.

Report .rev8-suite.json contains incremental guard/snapshot, native refusal, per-control accepted request and observed witness, cumulative counter deltas, exact restore snapshots. Raw .log, events, .readback-journal.txt, .samples.csv retained. Early stop is partial evidence, not a full PASS. G2 effective request alone is not verified skipped binds; raw renderer counters may contain actual skip evidence, but windows may span phases. No isolated watts or matched A/B/FPS claims. This host-only update does not add a kernel flight recorder or fix panel drain128.

Optional **read-only** mode (only if a separate collection is actually needed):
```powershell
.\s9-p125-timer-serial.ps1 -Port COM125 -P12754 -Scenario Harvest -HarvestPassive -Execute
```
20s bounded passive sample window, no policy writes, natural display transitions, same hard safety stops. No cold gate, no automatic retries. Omit -Execute for no-I/O preview. -VerboseSerial restores readback console spam. No -KeepAutoIdle or checkpoint takeover in Harvest. Legacy Rev8Suite remains available but not recommended. Use Harvest only once now. Send existing raw log and .rev8-suite.json, even if stopped early.

Verification: host-only mocks and parser/preview checks; no actual S9 run of Harvest yet.
