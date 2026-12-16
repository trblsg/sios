# P1596 installer thermal attribution

Installer branch fix/s9-p1596-installer; kernel_ref s9/p15-2-76-thermal-attribution, pinned by tools/p1596-kernel.sha. Use metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM.

Same c68 boot arguments:
```
hi=2 panel=1 p122=1 p12_gpu_boot_auto=1 mali_gov=1 mali_gov_frame=450 mali_probe=1 p3power=1 max77705_fg_s=10 p1273=1 p1274=1 p1275=1 p12751=1 p12752=1 p12753=1 p12754=1 p127545_qch=1 p127545_disp=1 p127545_ect=1 p1277=1 p1278=2 p1279=1 c68=1
```
Download s9-p1596-host-evidence and use exact P1596-SYMBOLS.json.gz from the matching encrypted installer. Close PuTTY before running:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1596-auto.ps1 -Port COM125
```
Backup before flashing because installer formats USERDATA. Preserve serial.log, profile JSON, folded stacks, host reports and job audit. Do not bypass thermal/charger stops or repeat the same faulted boot. No manual navigation or optical measurements required. Host mocks do not constitute a successful native build or measured cooling.
