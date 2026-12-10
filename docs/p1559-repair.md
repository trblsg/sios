# P1559 / Rev15.2.39
Kernel s9/p15-2-39-gnss-preflight; installer fix/s9-p1559-installer. Replace only c58=1 with c59=1 (combined 280 bytes). metal=true fps=false tweaks=true time_limit=0 SYSTEM.

Firmware packaging: common vendor gpsd pin 2b130daba60bfb1d97cf6e520b226facddb62918, three extracted ESW hashes independently match upstream S9+ cb32d61e7718aa661b97ea55fdb80374f1d03d13 with same common source. Build checks manifest after packaging. No binary tracked; real receiver compatibility unverified. Missing firmware handled before session file/worker, preserve demand and error. CC early diagnostic-only gate, no current change or reset. Prior thermal and I/O safeguards retained.

Run powershell -ExecutionPolicy Bypass -File .\s9-rev1559-auto.ps1 -Port COM125; return serial.log and gnss-preflight.json. Passive 120s default (20–180s configurable), existing thermal stops; longer observation because the GNSS chip worker waits for 180s uptime. No optical, replug or forced sleep. No guaranteed thermal or charge improvement.
