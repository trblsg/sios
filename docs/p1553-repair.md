# P1553 Producer and Input / Rev15.2.33
Installer fix/s9-p1553-installer, kernel s9/p15-2-33-producer-input, tools/p1553-kernel.sha exact pin. Replace c52=1 with c53=1; keep other verified arguments. No combined c46..c52/w43/i37/max77705_wdt. c52 returns to P1552, c50 removes elevated input lease.

One integrated build: actual sensor multi-record read (up to8, no extra wait/rate change), HID cached event lock swap, bounded producer wrap callsite and VM region evidence plus kernel page offsets, unique thread IDs where available, serialized CCIC UIC/CC/PD read-to-clear latch observer after existing USB opcode work (PMIC raw3/HW13 FW32 only), generation invalidation and existing bounded input rollback. No CCIC reset/mask/role or PD writes. CC00/08 and71/08 still deny 900mA; lifecycle may lock elevated input for boot. Existing 500/450 maintenance remains, no guarantee actual hub qualifies. No raw wrapped zero-copy or backing repointing, no new floor frequency; P1552 paths retained. Callsite observation may miss internal calls and does not prove ownership. Native/device not yet validated.

Optional passive smoke naturally cool, close PuTTY:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1553-auto.ps1 -Port COM125
```
Default30s, serial.log + producer-input.json. No host writes, navigation/replug/stress/forced flush/panel test. Source/lifecycle block is coverage, not a reason to repeat same run. On hardware/rollback/thermal fault stop; disconnect USB if safe on unresolved charger fault. INPUT_900_REGISTER_VERIFIED only register ceiling, not meter reading. No watt/CPU savings claim from counters alone.
