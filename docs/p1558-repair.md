# P1558 / Rev15.2.38

Installer fix/s9-p1558-installer, kernel s9/p15-2-38-gnss-ccic (exact SHA in tools/p1558-kernel.sha). Replace only c57=1 with c58=1; 280 combined boot argument bytes. Keep metal=true, fps=false, tweaks=true, time_limit=0, SYSTEM.

Actual efficiency change: GNSS no-position unchanged cache 3s heartbeat, forced/changed/position-fix writes and previous idle heartbeat preserved. Exact initial historical CC IRQ audit separated from charge permission, no clearing latch, no role/CC configuration/reset/current increase. Per-leaf VM short object token relationship and all-selector public hook counts; per-type HID dispatch sampled costs. No additional LITTLE relaxation, zero-copy, sensor rate change or full CCIC recovery. Current may remain 500/450. No actual temperature/watt savings claim until device validation.

After flash: powershell -ExecutionPolicy Bypass -File .\s9-rev1558-auto.ps1 -Port COM125
45s passive capture with existing thermal guards. No manual display check, replug, sleep or workload. Return serial.log and gnss-cc-audit.json. Native XNU compile/link and phone testing separate from portable tests.
