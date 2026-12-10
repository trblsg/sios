# P1555 Source Efficiency / Rev15.2.35
Installer fix/s9-p1555-installer, kernel s9/p15-2-35-source-efficiency, tools/p1555-kernel.sha exact pin. Replace c54=1 with c55=1; same 280-byte boot budget and other verified args, no simultaneous old profiles. c54 rollback.

One combined build: conservative coherent-initial-DRY classifier, retain hardreset quarantine and WDT (actual CC00/08 or71/08 still blocked), one automatic 30s OFF-only MAG pilot with 5s eligible witness and stock restore, callback coverage and known interval readback, exact ALS cache reference transfer, XNU own-task VM region evidence before surface lock, corrected interpose ABI prefix and stage counters. No forced screen-off, no automatic rate cut awake, no CCIC reset/role/PD writes or true raw wrapped zero-copy. Native build/device effect unverified.

Optional single passive smoke naturally cool awake Home, close PuTTY:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1555-auto.ps1 -Port COM125
```
Default30s; serial.log + source-efficiency.json. Host only reads, no manual screen/replug/forced flush/stress/panel test. No repeated test if blocked. MAG pilot may never be admitted during awake-only session, not an error. Stop on actual fault, no claim of measured current, zero-copy or watts.
