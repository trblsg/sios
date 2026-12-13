# P1571 / 15.2.51 paired smoke

Installer fix/s9-p1571-installer; kernel s9/p15-2-51-adaptive-poster, locked by tools/p1571-kernel.sha. Retain P1570 boot args (c68=1 only), metal=true, fps=false, tweaks=true, time_limit=0, SYSTEM. Start new workflow, not old rerun.

Once native kernel and Mesa build/export checks pass, use tools/s9-rev1571-auto.ps1 (powershell -ExecutionPolicy Bypass -File .\s9-rev1571-auto.ps1 -Port COM125) with cool device and stable cable, supervised. No user navigation; script only reads, stops on thermal or fault guards. Keep serial.log and charger-protect.json, then return device to safe recovery. Do not force retry or bypass stop.

P1571 changes BIG 15–65 s lower-only ceiling to 962 MHz, expands extension cold-open coordination, qualifies one lower background target using strict accounting, and adds late process/DRM/CC/core/GNSS evidence. Earlier c68 policies and P1570 bounded buck-only safeguards unchanged; no charge-speed fix or zero-copy grant. New critical late/hot observation uses only charger/input/GPU reads preceded by thermal guard, roughly every 10 s. The backend new export is verified at native build; portable fixtures cannot prove native build or device performance. P1570 branches remain rollback pair.
