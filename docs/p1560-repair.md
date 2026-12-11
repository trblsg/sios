# P1560 / Rev15.2.40

Installer fix/s9-p1560-installer, kernel s9/p15-2-40-poster-gnss. Replace c59=1 with c60=1, 280 combined bytes. metal=true fps=false tweaks=true time_limit=0 SYSTEM.
Enable existing Metal command-buffer dictionary; bound getter observations. Previous MPS SIGSEGV remains possible. Correct nonfault first CC IRQ subset; read only, no current or reset. Generation-aware GNSS cancellation and session log flush coalescing. Late bounded CPU process attribution; early retained read-only evidence. Keep firmware and all hardware guards; no new rate/zero-copy/charging changes.
Run powershell -ExecutionPolicy Bypass -File .\s9-rev1560-auto.ps1 -Port COM125 (120s default, 20–180 configurable). Return serial.log and poster-gnss.json. No forced display/replug or manual optical check. Script stops immediately on thermal guard. Native/device validation separate.
