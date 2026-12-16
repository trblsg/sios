# P1597 installer and idle timer evidence
Branch fix/s9-p1597-installer, kernel_ref s9/p15-2-77-timer-attribution pinned by tools/p1597-kernel.sha. metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Existing c68 boot arguments unchanged.

```
hi=2 panel=1 p122=1 p12_gpu_boot_auto=1 mali_gov=1 mali_gov_frame=450 mali_probe=1 p3power=1 max77705_fg_s=10 p1273=1 p1274=1 p1275=1 p12751=1 p12752=1 p12753=1 p12754=1 p127545_qch=1 p127545_disp=1 p127545_ect=1 p1277=1 p1278=2 p1279=1 c68=1
```

Backup before flash (formats USERDATA). Download s9-p1597-host-evidence and matching P1597-SYMBOLS.json.gz from encrypted installer, close PuTTY, run:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1597-auto.ps1 -Port COM125
```
No manual navigation or optical approval. Existing guards stop on charger fault or heat; no retry on the same faulted boot. Preserve full serial log, job audit (optional bounded backboardd disassembly only for matching UUID), parsed timer reasons, callbacks, coverage, CMU leaves and GNSS wait savings. No claim that callbacks are IRQ counts or calculated CMU clocks are watts. Native and device verification separate from fixtures.
