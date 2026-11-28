# Rev9 autonomous candidate — S9 only

Use s9-installer workflow on fix/s9-p1279-installer, kernel_ref s9/p12-4-guarded-thermal-rev9, packaging_ref main, partition SYSTEM, metal/fps/tweaks true, time_limit 0, userdata_blocks starlte=13917184. Lock tools/p1279-kernel.sha must match the exact kernel commit. SOURCE-MANIFEST.json must report revisions 6/7/81/9.

Boot args (do not append optional pilots):
```
hi=2 panel=1 p122=1 p12_gpu_boot_auto=1 mali_gov=1 mali_gov_frame=450 mali_probe=1 p3power=1 max77705_fg_s=10 p1273=1 p1274=1 p1275=1 p12751=1 p12752=1 p12753=1 p12754=1 p127545_qch=1 p127545_disp=1 p127545_ect=1 p1277=1 p1278=1 p1279=1
```
Budget with existing metal/fps args: 274 / 280 bytes. No boot-time panel deep sleep, DVS, PSCI or manual IRQ override.

After successful CI native build, flash once and use normally. No Simple/Harvest, cold-start thresholds, prescribed gestures or repeated ON/OFF sequences. PuTTY raw serial logging is sufficient for summaries. Optional standalone passive collector (close PuTTY first):
```powershell
.\s9-rev9-capture.ps1 -Port COM125 -Seconds 180 -Snapshot
```
Use your actual COM port. Snapshot only sends whitelisted read-only sysctls after capture; page_headers_complete checks identity/page headers, not thermal qualification. Without -Snapshot the collector sends nothing. If UI becomes abnormal or device excessively warm, stop normal use; do not stress the phone to get more data. Read kernel docs/s9-p1279.md for schema and limitations.
No native build or on-device result has been established by host tests.
