P1556 / Rev15.2.36 paired build

Kernel: s9/p15-2-36-charging-lifecycle, pinned by tools/p1556-kernel.sha.
Installer: fix/s9-p1556-installer. Replace only c55=1 with c56=1 in the previous 280-byte boot arguments. Old c55 is the fallback profile.

Qualified clean-source lease renewal and new detached-session qualification are implemented; contradictory CC00/08 and CC71/08 remain blocked. CCCTRL read-opcode audit is once per boot with fresh tuple checks and no CC configuration writes. CNFG02 raise, CNFG00 re-enable, expired WDT recovery, full CCIC initialization and raw IOSurface zero-copy are not implemented. Preserve prior GPU, GL, MAG, ALS and UFS safety policy. VM region diagnostics and UFS/floor evidence are integrated.

After flash: powershell -ExecutionPolicy Bypass -File .\s9-rev1556-auto.ps1 -Port COM125
Default 45s passive host smoke. No forced replug, panel inspection, workload, or manual sleep/wake. Existing thermal stop rules apply. Return serial.log and charging-lifecycle.json. No hardware-current or power-saving claim before device evidence.
