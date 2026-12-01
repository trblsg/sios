# Rev14.6.4 — unified DDIC recovery

Supersedes unbuilt Rev14.6.3. Kernel: `48552631eef4940ce1a030f435cd2627431125e6` (`s9/p12-4-guarded-thermal-rev14-6-4`). XNU remains `cb31ff14801b1807b0f5f33ca2b08628ecbe022e` via the existing source lock.

Run s9-installer.yml from `fix/s9-p1271464-installer`, kernel_ref `s9/p12-4-guarded-thermal-rev14-6-4`, packaging_ref `main`, partition SYSTEM, userdata_blocks 13917184 for starlte, metal/fps/tweaks true, time_limit 0. Boot arguments:

```
hi=2 panel=1 p122=1 p12_gpu_boot_auto=1 mali_gov=1 mali_gov_frame=450 mali_probe=1 p3power=1 max77705_fg_s=10 p1273=1 p1274=1 p1275=1 p12751=1 p12752=1 p12753=1 p12754=1 p127545_qch=1 p127545_disp=1 p127545_ect=1 p1277=1 p1278=2 p1279=1
```

Back up data before installation: USERDATA is formatted. After normal interactive startup, turn the display off for approximately 3–5 seconds and on once. No manual probe, review, serial cable, thermal baseline or profile matrix is needed. The automatic awake capture qualifies C5/CA/B1 using independent exact replies and drained link boundaries; base profile 12 combines DSU and SHORT, optional qualified FFC adds 1 and CA adds 2. Pending capture is skipped rather than delaying the first OFF. Clean unavailable optional data falls back to profile 12; uncertain transport fences instead of issuing more DCS/BTA. Do not repeatedly power cycle an abnormal display. Recover/reboot if necessary.

Host verification: actual recovery/parser/profile functions with simulated MMIO, previous ID/strict RX, replay, DPU/lease/idle regressions and source contracts passed; installer guards 176 PASS. No native kernel compilation, installation, real panel vendor-reply validation or optical confirmation has been performed. See kernel docs/s9-p1271464.md for implementation and retained trace fields.
