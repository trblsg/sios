# S9 P1278.1 Rev8.1 — Simple2 host-only update

Firmware unchanged: kernel 3c45996fd75320e8cf2326511983b2bb1932e04d, installer 780c62826f98987df061026ad1a2a2d6d880a450; revisions 6/7/81. No build, flash or boot-arg changes. Extract into a clean directory. Close PuTTY, keep USB connected. Stop any old Simple1 process before starting.

Windows PowerShell:
```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\s9-p125-timer-serial.ps1 -Port COM125 -P12754 -Scenario Rev8Suite -Execute
```

No 120-second cooldown loop or required 54/53/54 C plateau. Current fresh thermal sample is shown. If admission fails, STOP with measured temperatures; do not immediately rerun. Existing pilot cold ceiling <=60/59/60 C, rising guard slope <2000 mC per sample, early ON stop >=64/63/65 C, hard stop >=67/66/68 C, battery <45 C and telemetry age <=2s remain enforced. We removed the artificial stricter OFF gate, not thermal protection. No guarantee the physical device can complete the test.

Default IRQ: verify clean same-boot ownership and revision. Read pre-pilot counters without an ON baseline window. Existing Mali IRQ sysctl explicitly supports request while G3D off (first job attaches IRQ); Simple2 can enable it before wake, with no new driver/register writes. At START NOW, press power once if OFF, unlock and make one gentle swipe. If already ON or normal wake during preflight, no second power press. If no wake in 12s, restore. N aborts. Observe 5s ON with early thermal stop, record actual IRQ/driver counters, restore only owned request. At FINISH, lock screen; Y on PC if UI was normal, N if abnormal. Review may be entered with screen OFF. No extra wake required. All time windows exclude serial readback and rollback time. If STOP, lock screen and send logs. No automatic retry.

No Auto Idle, panel, voltage, MIF or PSCI experiment. Prior safe panel refusal is allowed with clean zero state; uncertain panel/foreign owner blocks. Same boot and restore readback mandatory. On serial loss cleanup cannot be guaranteed; stop testing and recover device if abnormal. Counter snapshots are NOT matched foreground A/B, not proof of power or FPS savings. Completed driver pilot requires actual IRQ waits increase, attached and enabled, no new fallback/arm failure, plus normal visual review. Partial IRQ counters retained in restore witness when possible, never declared PASS. Explicit CPU/G2 selected via -ActivePilot CPU or G2 remain ON-only independent pilots; do not run them now. Panel and AutoIdle explicit legacy scenarios still exist but not default. Do not run old full suite.

Read-only status: -Scenario Rev8Status -Execute. Omit -Execute for preview. -VerboseSerial restores read spam. Reports .rev8-suite.json, raw .log, events, journal, optional same-boot checkpoint .rev8-checkpoint.json. Simple2 checkpoint completion labels separate from Simple1. No actual hardware run of Simple2 yet. Kernel panel drain refusal128 is not repaired here. New host revision rev81-simple2.
