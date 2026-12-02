# S9 Rev14.7 guarded shallow build pair

Use workflow branch fix/s9-p127147-installer and kernel_ref s9/p12-4-guarded-thermal-rev14-7. Keep the successful Rev14.6.9 boot args (including p1277=1 p1278=2 p1279=1, panel=1 and paired guarded thermal/GPU settings). No new boot argument. The exact kernel lock is tools/p127147-kernel.sha; existing XNU lock and packing settings remain unchanged. The prior Rev14.6.9 branch remains available as historical control.

New manifest identity p127147_revision=147; CI requires docs, source contract, power report self-test and native symbols. Runtime modes (not boot args): kern.hakios.p127147_mode=0 old Deep Profile31; =1 direct shallow comparator; =2 Guarded Shallow. Other values ENOTSUP. Each trial once per boot. Use existing p1271467_arm=1 and one OFF/ON within 30s; no vendor probe for shallow. See kernel docs/s9-p127147.md for full procedure and acceptance.

## Windows automated serial test (recommended)

Close PuTTY to release the COM port, boot the flashed Rev14.7 image to Home Screen and keep brightness fixed. In an interactive Windows PowerShell console:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\s9-rev147-capture.ps1 -Port COM5
```

Replace COM5 with the device serial port, or omit -Port if exactly one COM port exists. Default runs Guarded Shallow then Shallow comparator, with a manual reboot between trials (same flashed image). Script performs preflight, passive board/scanout probe, selector, one-shot arm, checks arm acknowledgement/readback, waits for kernel OFF marker, counts 5 seconds, prompts WAKE, gathers stats, requests physical review (Y clean, N defect, U unsure), and only writes review when host witness, explicit optical result and live display_requested=1 permit. Immediately after WAKE, inspect the panel, unlock to Home Screen and keep it awake; iOS can auto-blank its lock screen in about six seconds. The first guarded hardware trial (logs/rev147-20261202-115801) passed host and operator optics, but auto-blank at serial L10545 preceded review EPERM at L10555. The revised harness polls the post29 result instead of sleeping a fixed interval, saves the pre-review live display state and refusal diagnostics, and retains separate host/visual/kernelReview fields. Do not bypass the kernel awake requirement or retry review blindly. A missing ACK is never retried. The suite stops on any failure/thermal stop/uncertain optical outcome; no automatic recovery/reboot or further arm. After manual recovery and clean reboot, use -Mode Shallow or -Mode Guarded for a single independent trial. No Deep vendor probe or hardware lifecycle write is allowed.

After both short trials pass, optionally run with -Power -PowerSeconds 110 (90-120 seconds) and explicitly confirm qualification. Keep thermal conditions safe and record actual USB meter watts separately. The script calculates signed battery-side watts only from matched OFF/wake FG records and reports qualification in power.json, not total device consumption.

Each timestamped rev147-* directory contains guarded/ and shallow/ subfolders as applicable with serial.log, events.txt, snapshots, result.json and optional power.json; results.json is the suite summary. Send the entire directory for analysis. Host-only validation: powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\test-s9-rev147-capture.ps1 (does not open COM).

Board snapshot is passive only, no S2DOS05 transaction/reset/rail write. Native CI and visual qualification pending; no independent hardware test pattern or full hardware lifecycle writes in this revision. For each shallow test capture stats and actual physical result. Reboot between test modes, same flashed build.
