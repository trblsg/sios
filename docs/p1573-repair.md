# P1573 / 15.2.53 paired smoke

Installer fix/s9-p1573-installer; kernel s9/p15-2-53-vt-lazy, pinned by tools/p1573-kernel.sha. Same P1572 boot arguments c68=1, metal=true fps=false tweaks=true time_limit=0 SYSTEM. Start new workflow. Build must verify patched runtime alignment proof and exact dylib digest; otherwise c68 packaging stops. Native build not tested on Windows.

After successful native build and flash, use cool supervised device:
powershell -ExecutionPolicy Bypass -File .\s9-rev1573-auto.ps1 -Port COM125

Read-only, no navigation; no bypass of stop guard, return safe recovery and retain serial.log and charger-protect.json. Inspect p1573-vt-install/lazy/real-open/compare and phase4 native lock; match=0 stops host. Compare CPU burst and GPU initialization count/time at same starting temperature. BO/close/MFC first/mid/last snapshots and serial rows. MFC refusal/zero IRQ is not proof of software decode. Original cap/charger/UFS/fence protections retained, no CCIC fix or ownership grant, no new forced decode or BO close bypass. P1572 remains rollback pair.
