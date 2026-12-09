# P1550 Integrated Efficiency / Rev15.2.30
Installer fix/s9-p1550-installer; kernel s9/p15-2-30-integrated-efficiency; tools/p1550-kernel.sha exact pin. Replace c49=1 with c50=1; retain existing p122=1 p1277=1 p1278=2 p1279=1 panel=1 and existing validated args. No c46/c47/c48/c49/w43/i37/max77705_wdt together. c49=1 rolls back new integrated profile.

Active paths: retained WDT-only maintenance for observed CC71/08 after verified CC00/08 same fresh BC epoch at inherited limits; exact full-byte checksum unroll and existing same-frame metadata query elimination; single existing fresh183 awake LITTLE949 bounded window automatically admitted when quiet and safe; Mali immutable/no-op request fast paths; metadata-only provenance enabled. Preserve P1549 no raises/no enable/rearm and P1547 GPU, Metal, SSP. No input900 write, unsafe zero-copy, seed-only skip, permanent LITTLE floor, new BIG service disable, INT/MIF writes. Full/recharge management and source rollback remain unqualified. Exact CC contradiction not resolved; retained maintenance is a limited hypothesis. No claim actual power or thermal savings before observation.

One build/flash. Optional short passive smoke naturally cool, close PuTTY, ordinary awake Home; Wi-Fi state recorded but does not abort independent coverage:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1550-auto.ps1 -Port COM125
```
Default30s. serial.log + integrated-efficiency.json, no sysctl writes/navigation/stress/replug/forced flush/wake test. Thermal/panic/hardware fault/transport stop retains logs. Report per-module coverage, optional busy omissions, existing provenance pages within budget, last raw render/CPU/Metal lines. Kernel floor may be queued/active/restoring; not a test failure unless real fault. No new repeat qualification required. Native CI/device tests pending; source verification is not native build. If too hot stop use and unplug.
