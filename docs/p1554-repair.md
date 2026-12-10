# P1554 Demand Efficiency / Rev15.2.34
Installer fix/s9-p1554-installer, kernel s9/p15-2-34-demand-efficiency, tools/p1554-kernel.sha exact pin. Replace c53=1 with c54=1, all other verified arguments unchanged; do not combine profiles. c53 returns to P1553 policy; c50 removes elevated input lease.

One integrated build: confirmed sensor demand reconciliation and bounded rate retry (unknown keeps boot), kernel requested/applied SSP report, retained CCIC boot records and WATER/DRY classification with existing block preserved, retained kernel IOSurface page extent and own-task metadata publication, earlier bounded idle attribution, up to two demand-only clean restored LITTLE949 re-admissions within old budgets. Keep sensor batch, HID cache, GL, GPU, Mali, UFS and thermal protections. No actual new source grant/CCIC reset, 900mA not guaranteed, no zero-copy; no power saving claim. Userland publication is diagnostic only and may be refused or missed by interpose. Host script never writes publisher or control. No forced flush/replug/navigation/panel checks.

Optional passive smoke naturally cool awake Home, close PuTTY:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1554-auto.ps1 -Port COM125
```
Default30s, serial.log + demand-efficiency.json. Retained IRQ/extent/caller pages within existing time/thermal stop. Stop on fault; disconnect USB if safe on unresolved charger fault. No repeat if guard still blocked. Native build/device not yet validated.
