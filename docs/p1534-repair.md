# Rev15.2.14 focused test

Installer fix/s9-p1534-installer, kernel_ref s9/p15-2-14-focused-qual, exact lock tools/p1534-kernel.sha. Boot args unchanged. Build fresh workflow, not old rerun. Native CI first, back up before flashing.

Keep Wi-Fi and Bluetooth OFF in Settings, awake quiet Home, fixed low brightness, close PuTTY. Let device cool naturally (no reboot just to cool). Recommended:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1534-auto.ps1 -Port COM125 -CoolQualification -CoolWaitSeconds 60

No default OFF/ON, boot trace export, or repeated APFS/IRQ/scratch benchmark. Wi-Fi off verified, BT operator-reported. Floor 949 up to 3 attempts only clean same-run I/O abort, 832 after qualified949. Existing hard thermal limits, 2.5s pulse. No automatic retry after unknown ACK, any error/fault/unverified restore, or missing fresh post-flush hint. Do not rerun an uncertain attempt.

Optional lease in same build, normal use only, not repeated benchmark:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1534-auto.ps1 -Port COM125 -AwakeOnly -ApfsUseSeconds 120 -CoolWaitSeconds 60

Or -CoolQualification -ApfsUseSeconds 120 for both in same run. Lease duration 120/300 seconds from enable, includes same-boot kernel qualification; no persistent cross-boot authority, no general mode3. Host returns stock with generation confirmation; expiry denies new reuse if host lost, mode readback still needs cleanup. No IRQ100 by default. Do not run simultaneous PuTTY. No device interaction needed for floor, for normal-use lease ordinary app navigation only if cool, avoid heavy load.

Host-only follow-up: admission checks and actual issued attempts are separate, a transient UFS-only guard has a short read-only grace before any write, each terminal/skip is printed, and floor summary is checkpointed before APFS. APFS prints thermal admission and lease progress. Never resume an uncertain setter. If a previous run used 949 and exited safely, do not restart floor on that boot; independent APFS-only is available after confirming stock and idle state.

Retain 00-awake/awake-summary.json, floor-1-seq*.json and floor-2-seq*.json, floor-1/2.json summaries, p1534-before/after.txt, serial/events, optional apfs-use.json. Return code2 means requested evidence incomplete, not device failure. No power conclusion from short pulse or missing external meter.
