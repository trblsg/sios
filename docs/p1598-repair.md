# P1598 installer and boot serial-bus evidence
Branch fix/s9-p1598-installer, kernel_ref s9/p15-2-78-serial-bus-thermal pinned by tools/p1598-kernel.sha. metal=true, fps=false, tweaks=true, time_limit=0, partition=SYSTEM. Existing c68 boot arguments unchanged.

```
hi=2 panel=1 p122=1 p12_gpu_boot_auto=1 mali_gov=1 mali_gov_frame=450 mali_probe=1 p3power=1 max77705_fg_s=10 p1273=1 p1274=1 p1275=1 p12751=1 p12752=1 p12753=1 p12754=1 p127545_qch=1 p127545_disp=1 p127545_ect=1 p1277=1 p1278=2 p1279=1 c68=1
```

Backup before flash (formats USERDATA). Download s9-p1598-host-evidence and matching P1598-SYMBOLS.json.gz from encrypted installer, close PuTTY, run:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\s9-rev1598-auto.ps1 -Port COM125
```
No manual navigation or optical approval. Recover the previous faulted boot and check the connection before testing. Never rerun on the same latched watchdog fault; original host stops and hardware guards remain. Bus statistics report cumulative counts and wall ticks, not CPU time. Idle admission first window extends to 125s without relaxing thermal/load criteria; data may still be missing if guard stops early. Keep complete serial.log, charger-protect.json, boot-xpc.json, profile raw/parsed, job audit and exact symbols. No claim of native build or cooling until device validation.
