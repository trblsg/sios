# Rev15.2.16 focused storage qualification

Installer fix/s9-p1536-installer, kernel_ref s9/p15-2-16-storage-qual, lock tools/p1536-kernel.sha. Start new workflow with unchanged boot args. Backup user data before flash/test. Keep Wi-Fi and Bluetooth OFF, Location Services OFF, static wallpaper, low fixed brightness, awake quiet Home, close PuTTY. Let cool naturally, no manual interaction during trial.

    powershell -ExecutionPolicy Bypass -File .\s9-rev1536-auto.ps1 -Port COM125 -CoolQualification -UfsLowWrite -CoolWaitSeconds 120

One explicit fixed scratch worker on unused boot; 16KiB A/B/A data, exact native payload and epoch match, fullfsync/reopen after restore. No raw partition writes. Existing ordinary I/O abort remains; no split/asynchronous/metadata-only write counted. After matched scratch only, quiet949 3.5s then quiet832 2.5s conditional. Total 3 attempts/mode including scratch. If safe incomplete, retain logs, do not repeatedly rerun on same boot. If uncertain, no more writes/arms. Failed scratch may leave private /private/var/tmp/p1536-ufs.* directory for diagnosis; don't delete arbitrary files. No repeated APFS/IRQ/boot or Wi-Fi scan trace. Existing Rev1535 -UfsLowRead still available as separate mode, not required after previous PASS.

Optional append -StockPowerSeconds 90 (or120) for stock-only battery baseline after suite; no meaningful comparison to seconds-long floor. External power meter required for USB/input watts; no forced USB disconnect. Compact idle-witness.txt existing display/GPU stats only, no changes to rendering or GPU awake gating. Radio OFF verified Wi-Fi, other settings operator reported.

Retain 00-awake/scratch949.json, awake-summary.json, floor-1/2-seq*.json, floor-1/2.json, p1536-before/after.txt, idle-witness.txt, serial/events, optional stock-power.json. Exit0 all requested bounded floor stages observed; exit2 safe incomplete; exit1 uncertain. No sustained power/long floor qualification or hardware claim from source tests.
