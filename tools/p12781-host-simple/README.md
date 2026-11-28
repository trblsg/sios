# S9 P1278.1 Rev8.1 — Simple host kit 1

**Host-only update.** Exact existing kernel 3c45996fd75320e8cf2326511983b2bb1932e04d, installer 780c62826f98987df061026ad1a2a2d6d880a450; revisions 6/7/81 unchanged. No rebuild, flash or boot-argument changes. Extract into a new folder and close PuTTY. Keep USB connected, start with the device cool and the display OFF. Do not run a second test on a warm device.

Windows PowerShell:
```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\s9-p125-timer-serial.ps1 -Port COM125 -P12754 -Scenario Rev8Suite -Execute
```

Default = Simple IRQ pilot. Wait at STEP 1/3 COOLING, no touching. At STEP 2/3 READY, press power once if OFF, unlock to Home, press Y on PC when normal; N stops. If already ON and cool, no power press needed. Do not lock again mid-test. At BASELINE and PILOT, one similar gentle swipe and release, no other action. Baseline 3s, chosen pilot 5s, plus readback/rollback time; this is not a matched FPS or energy test. At STEP 3/3 FINISH, controls have been restored; Y confirms UI normal, N rejects. Lock after test ends. If STOP, stop testing and leave OFF; no forced wake, no automatic retry.

Only one pilot per invocation. Optional `-ActivePilot CPU` or `-ActivePilot G2` selects that pilot instead of IRQ, not an additional sequence. Do not run them back-to-back while warm. IRQ requires actual waits increment and no new fallback/arm failure; CPU requires effective policy and tail_hits increment; G2 requires effective request only, not proof of context savings. All success labels are limited driver witnesses, not power/FPS proof.

Safety: OFF admission <=54/53/54 C (BIG/LITTLE/GPU) three nonrising fresh observations, max120s; already-ON admission <=58/57/58 C; selected pilot <=60/59/60 C. Early foreground stop >=64/63/65 C, existing hard stop >=67/66/68 C and fresh telemetry/battery checks unchanged. No relaxing limits if cooling plateaus. 1s thermal query deadline, no retry; 2s IRQ/active snapshot deadline. No policy writes until baseline and ready review pass. On any interruption rollback only owned control with same boot witness. No panel, voltage, Auto Idle or scheduler writes except selected existing control. Existing safe pre-DCS panel refusal can be accepted only with clean readback and normal visual; uncertain panel/foreign owner blocks. Explicitly selected legacy `-Rev8Modules Panel` or `AutoIdle` retains prior behavior, not recommended now. Do not run the old multi-module suite while investigating heat.

Console hides ordinary serial READ lines only; full events, raw log, readback journal and reports retained. `-VerboseSerial` restores them. Read-only status: `-Scenario Rev8Status -Execute`. Preview: omit -Execute. Same-boot checkpoint: `-Rev8Checkpoint '<actual .rev8-checkpoint.json>'`; completed SimpleIRQ/CPU/G2 can be skipped with no wake or policy write, mismatched boot rejected. No Auto Idle requalification in Simple, regardless of stage. KeepAutoIdle not permitted in Simple.

Send raw .log and .rev8-suite.json (and .rev8-checkpoint.json if present). STOP with verified cleanup is incomplete, not failure to restore; uncertain rollback is a hard error. Firmware panel drain refusal 128 is not repaired by this host-only update. No live device testing of this kit yet.
