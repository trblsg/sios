# P1547 installer — Active Efficiency (15.2.27)

Kernel branch: s9/p15-2-27-active-efficiency; exact SHA in tools/p1547-kernel.sha. Keep the validated P1546 arguments, replace c46=1 with c47=1 (not both). Retain p122=1 p1277=1 p1278=2 p1279=1 panel=1; no w43/i37. c46=1 selects the prior protective profile; remove both for stock behavior.

P1547 adds exact bounded Metal function/render/compute reuse, redundant SSP rate-command suppression, validated Mali MADVISE no-op outside the global BO lock, clean-stop bounded GPU automatic readmission, and clearer notification cap telemetry. It does not lower CPU or FPS further. No new allocator, shader-disk-cache format, unsafe wrapped-surface import, FBO, voltage or sensor batching changes.

After a single build/flash, optionally run once only when the phone is cool:
```powershell
powershell -ExecutionPolicy Bypass -File .\tools\s9-rev1547-auto.ps1 -Port COM125
```
The default passive sample is 30 seconds plus bounded readback. It retains the working USB-console drain, first temperature read, timeout and thermal stop guards. It does not navigate, write sysctl values, stress the GPU or force a lease. Do not repeat P1544–1546 qualification. Save serial.log and active-efficiency.json from the reported directory. An early stop is evidence, not a reason to repeat while warm.

See kernel docs/s9-p1547.md for cache scope, exclusions and lease accounting. A hit is not proof of cooling; active device benefit is unmeasured.
