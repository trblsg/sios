# P1574 / 15.2.54 paired smoke

Installer fix/s9-p1574-installer, kernel s9/p15-2-54-vt-capabilities pinned by tools/p1574-kernel.sha. Same P1573 boot arguments c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM. New workflow; stock and opt vendor proof plus alignment proof must match exact output dylib hashes.

After native build and flash, cool supervised device:
powershell -ExecutionPolicy Bypass -File .\s9-rev1574-auto.ps1 -Port COM125

Read-only; no navigation, no bypass, retain serial.log and charger-protect.json, safe recovery after stop. Inspect p1574-vt-install/lazy/next/compare, p1574_lifetime_stats and lifetimeWatch, p1574-vt-mfc and p1574-burst. Compare actual private pages/flushes and unmap/release times; allocation bins distinguish size costs. Native performance unverified. No new CCIC fix, forced decode, BO pool or zero-copy. P1573 rollback pair remains.
