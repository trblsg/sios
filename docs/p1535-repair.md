# Rev15.2.15 focused test

Installer fix/s9-p1535-installer, kernel_ref s9/p15-2-15-load-isolation, exact lock tools/p1535-kernel.sha. New workflow, unchanged boot args, backup before flash. Native CI first.

Before test: Wi-Fi/Bluetooth OFF in Settings, temporarily Location Services OFF, static wallpaper, no widget/gallery interactions, low fixed brightness, quiet Home. Let device cool naturally screen OFF, then wake once. Close PuTTY. These settings are temporary isolation, restore after. Script verifies Wi-Fi off, not BT/GNSS/Wallpaper hardware state. Do not kill daemons.

Recommended controlled read experiment on unused boot:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1535-auto.ps1 -Port COM125 -CoolQualification -UfsLowRead -CoolWaitSeconds 120

No new OFF/ON cycle by default, no APFS/IRQ/scratch repeat, no lower-OPP writes. A/B/A single fixed SYSTEM region hash and exact native overlap witness, normal UFS abort/restore still enforced. No continuous physical rate or general integrity proof. Stops on uncertainty and no same-boot restart after used ticket. 832 not exercised in this mode, and read overlap does not qualify 949 quiet floor.

Alternative quiet floor test on a fresh unused boot, not a second required test immediately:

    powershell -ExecutionPolicy Bypass -File .\s9-rev1535-auto.ps1 -Port COM125 -CoolQualification -CoolWaitSeconds 120

Conditional 832 only after quiet949 pass. Optional separate APFS lease on stock as Rev1534; no repeat A/B/A. Floor admission uses separate existing hard bounds +2 fresh samples, live guard and rising guard. APFS original margin remains. No forced radio toggle.

Retain 00-awake/awake-summary.json, floor-1/2-seq*.json, floor-1/2.json, ufs-low-stock.json, serial/events, p1534-before/after.txt. Exit 0 requested evidence matched; 2 safe incomplete; 1 uncertain/failed. No rerun to chase PASS. GNSS p1535-status reports once per minute; idle state only 10s cache heartbeat, actual fixes/session logs unchanged.
