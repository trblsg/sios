# P1552 Integrated source and efficiency / Rev15.2.32
Installer fix/s9-p1552-installer, kernel s9/p15-2-32-integrated-completion, tools/p1552-kernel.sha exact pin. Replace c51=1 with c52=1; keep other verified boot args including p122=1 p1277=1 p1278=2 p1279=1 panel=1. No combined c46/c47/c48/c49/c50/c51/w43/i37/max77705_wdt. c51 restores historical P1551, c50 disables new current lease.

Correct CNFG12 wired0x60 interpretation; actual observed CC00/08 still not a coherent source grant. Add clean CDP and high-Rp SDP paths, read-only CCIC status/fw/masks and candidate-only CC/role generation. Reuse one conditional input-only 900mA/600s lease, unchanged charge <=450mA and verified <=475mA rollback. No full CCIC port/reset, no unsafe bypass, no recharge/rearm or guaranteed continuous 900mA. Polling not atomic detach protection. If source remains contradictory, stays at conservative input. Fault/ambiguous rollback: stop USB use if safe. Combined EAGL policy read, exact redundant unpack/shared metadata elimination, natural flush queue12s at stock (same low budgets), bounded existing-cputop idle thread attribution. Keep prior GPU/Mali/SSP/UFS/thermal protections and full hash. No claim ownership conversion or proven backboardd CPU reduction.

Optional single passive smoke when naturally cool, close PuTTY, ordinary awake Home:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1552-auto.ps1 -Port COM125
```
Default30s, serial.log + integrated-completion.json, no host writes or navigation/replug/stress/forced flush. Source class does not prove permission; INPUT_900_REGISTER_VERIFIED only confirmed limit register, not meter reading. Keep logs even on thermal or hardware stop. No repeat required if CC remains incoherent. Source and mock tests do not replace native CI/device validation.
