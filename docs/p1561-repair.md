# P1561 / Rev15.2.41
Installer fix/s9-p1561-installer, kernel s9/p15-2-41-cc-transaction. Replace c60=1 with c61=1 (280 packed bytes). metal=true fps=false tweaks=true time_limit=0 SYSTEM.

Read-only CCCTRL transaction tolerates exact fresh UIC84 only under a new immutable nonfault history row and unchanged identity/live tuple, not a current grant; no reset, mask or hardware policy changes. DRM selector7e denial witness retained, no zero-copy. GNSS status vs session flush timing traces (not vnode identity), existing cache/firmware/session guard retained. CPU fast sampling may start between idle pairs from age240s. Host defaults260s, extends up to420s to reach ~400s boot age if safe; explicit Seconds override, unchanged thermal stops. No manual navigation/replug/optical check.

Run powershell -ExecutionPolicy Bypass -File .\s9-rev1561-auto.ps1 -Port COM125. Return serial.log and cc-transaction.json. Device/native validation separate; no claim of charging or thermal improvement.
