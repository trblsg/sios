# Rev15.2.24 P1544

Installer fix/s9-p1544-installer, kernel s9/p15-2-24-wake-freshness. Keep previous P1543 boot args including w43=1 (280-byte guard; polling IRQ expected). No new boot args. Use new workflow run, not rerun old SHA. Fixed brightness, Home awake, close PuTTY, Wi-Fi OFF. No optical interaction.

## 1. Short wake exact A/B/A and G2
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1544-auto.ps1 -Port COM125 -WakeGraphicsSuite -WakeOffSeconds 5
```
Six windows: Baseline, HashExact, Baseline, G2Control, G2Verified, Baseline. Actual wake mode, retained deadline snapshots, per-surface costs, late reconciliation. HashExact uses exact mode1 only, 40s lease, stock readback. Existing P11 shadow budget 32 MiB. No mode2, low clock or optical checks. Safe partial window continues, exit 3 if suite completed with incomplete evidence. Exit 2/uncertain rollback stops. If hard fault/unknown ACK, recover before additional writes. Individual mode `-WakeGraphics -WakeProfile HashExact` (or G2Control/G2Verified/Baseline). Poster/DirectProbe/ShaderBO remain observational. Read wake-suite.json, wake-reconciled.json, per-run wake-result.json and serial.log. No guaranteed full coverage if process exits.

## 2. Autonomous quiet admission
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1544-auto.ps1 -Port COM125 -CoolQualification -AdaptiveSeconds 180 -AutoFloor -FloorQuiet -CoolWaitSeconds 180
```
New code 182, 8 attempts/22s ACK admission, post-flush delay 500ms, last I/O quiet 300ms, <=750ms freshness unchanged. One use per boot. No increase in attempt budget; log native abort and UPL extent. Compare achieved residency, not attempted count.

## 3. WiFi shadow
Enable Wi-Fi and link only after other tests. A/B/A:
```powershell
powershell -ExecutionPolicy Bypass -File .\s9-rev1544-auto.ps1 -Port COM125 -WifiReuseSeconds 120 -ExpectedWifiLink 1 -NoDispPilot -MaxCycles 3 -OffSeconds 90
```
Strict reuse remains unchanged. Shadow matches previous request only; no result-cache authority. Optional independent shorter stock observation with ExpectedWifiLink and NoDispPilot, not a qualified reuse result.

No repeat of P1543 combined DISP or P1542 GPU 600s required. GPU and DISP default unchanged. No measurement of total watts without independent external power measurement. No claim of solved import, shader cache, Poster burst, dirty page origin or full frame scanout.
