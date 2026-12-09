# P1545 Rev15.2.25
Installer fix/s9-p1545-installer; kernel s9/p15-2-25-producer-idle. Keep P1544 boot arguments including w43=1, no new boot argument. Polling IRQ, fixed brightness, Home awake, close PuTTY, Wi-Fi OFF. No optical interaction. Fresh workflow/flash only once.

## T1/T2 boot provenance + Home idle
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1545-auto.ps1 -Port COM125 -HomeIdleWitness
```
Retained 32 large wrapped lifetimes read before/after, idle 180s read-only. No navigation or experimental leases. Report home-idle/idle-result.json, serial.log, bracketed counters. No claim of creator's framework, safe writable mapping or original dirty-page owner; latest consumer only.

## T3/T4 static/wake/mirror observations
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1545-auto.ps1 -Port COM125 -WakeGraphicsSuite -WakeOffSeconds 5 -CoolWaitSeconds 180
```
StaticHome / WakeOnly / WakeHome. No repeated HashExact or G2; optional legacy individual profiles retained. State0, fresh samples, observed cputop and <=2C matching; timeout means NOT_EXERCISED_THERMAL, not permission to bypass guard. WakeOnly restores Home after the recorded window. Output wake-suite.json and wake-reconciled.json, per-window provenanceBefore/After, producerMatches, targetCosts, hashThroughput. A static window with no GL/GPU/target rows is partial, not an FBO fault; the suite continues after confirmed rollback. Only an observed positive fbo_bad count is a target fault. Exit 3 incomplete safe evidence or thermal refusal, exit 2 hard/uncertain. No actual direct FBO or import policy change. Idle zero render cannot be inferred from missing GL.

## T5 fresh floor
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1545-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -AutoFloor -FloorFresh -CoolWaitSeconds 180
```
183, one use/boot; quiet preflight then true normal flush end ticks, 100ms delay, 300ms last-I/O quiet, <=750ms age, max two witnesses/ticket, retry no-entry only after physical stock and all live guards. 8 attempts/22s ACK/180s unchanged. Report auto-floor949.json admissionRows/noEntryRetryRows. No added flush, no I/O delays.

## T6 cool OFF baseline
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1545-auto.ps1 -Port COM125 -RequireCoolOff -NoDispPilot -NoDispHold -MaxCycles 1 -OffSeconds 120 -CoolWaitSeconds 180
```
For radio OFF, leave ExpectedWifiLink omitted and verify the before/after radio state. ExpectedWifiLink 0 instead requires radio ON and unlinked; it is a distinct workload, not radio OFF. Only execute with normal thermal admission. Stock DISP, existing guarded OFF policy, no low hold. No repeated ladder or Wi-Fi lease. If thermal refusal, retain evidence; do not force test. No standalone hash SIMD benchmark/new mapping/fence/CA hook in this revision; report existing sampled throughput. Native CI and device validation pending.
