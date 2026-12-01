# Host-only mock; never opens serial.
$ErrorActionPreference='Stop'
$tok=$null;$err=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev1462-capture.ps1'),[ref]$tok,[ref]$err)
if($err.Count){throw ($err|Out-String)}
foreach($name in @('Add-Field','Read-Wake','Compare-IRQ','Get-FieldPattern','Test-ThermalStop','Read-Chunk','Get-PanelField','Panel-Has','Assert-PanelIdentity','Assert-GuardOpen','Assert-GuardCompleted','Assert-PanelPreflight','Assert-PanelArmed','Assert-PanelCompleted','Assert-ProfileReady','Set-PanelOnce')){
 $f=$ast.Find({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
 . ([scriptblock]::Create($f.Extent.Text))
}
$script:mode='ok'
function Read-Field([string]$Name){
 $i=[int]($Name -replace 'p12710_wake','')
 $ev=42;$seq=$i+1
 if($script:mode -eq 'replaced' -and $i -eq 5){$ev=43}
 if($script:mode -eq 'gap' -and $i -eq 5){$seq++}
 $row=(@($seq)+@(1)*27)-join ','
 [pscustomobject]@{Ok=$true;Value="version=2 event=$ev page=$i rows=1 total=75 row=$row";Error='';Attempts=1}
}
foreach($case in @('ok','replaced','gap')){
 $script:mode=$case
 $r=Read-Wake ([Collections.Generic.List[string]]::new())
 $expected=@{ok='complete rows=75 event=42';replaced='replaced';gap='sequence_error'}[$case]
 if($r -ne $expected){throw "$case : expected $expected got $r"}
}
$a=[pscustomobject]@{Ok=$true;Value='waits=10 late=1 spins=2 naps=3 fallback=4 arm_fail=0'}
$b=[pscustomobject]@{Ok=$true;Value='waits=11 late=1 spins=2 naps=3 fallback=4 arm_fail=0'}
if((Compare-IRQ $a $b) -ne 'monotonic'){throw 'monotonic'}
if((Compare-IRQ $b $a) -ne 'decreased:waits'){throw 'decreased'}
'Rev14.6.2 capture mock: 75 rows, replacement, sequence gap, IRQ monotonicity PASS'

$pattern=(Get-FieldPattern 'p12710_wake14')+'\s*=\s*([^\r\n]+)[\r\n]'
$line="WifiScan log fragment,usb: kern.hakios.p12710_wake14 = version=2 event=7 page=14 rows=1 total=75 row="+((1..28)-join ',')+"`n"
$m=[regex]::Match($line,$pattern)
if(!$m.Success -or $m.Groups[1].Value -notmatch '^version=2 event=7 page=14'){throw 'interleaved USB response'}
if([regex]::IsMatch($line.Replace('wake14','wake15'),$pattern)){throw 'wrong key matched'}
'Rev14.6.2 interleaved response and exact key PASS'

if(!(Test-ThermalStop 'p12714-thermal: critical stop reason=1 SoC=93000 battery_cached=39')){throw 'thermal stop classification'}
if(Test-ThermalStop 'p127141-thermal: ticks=123 fps=20 stop=0'){throw 'false stop classification'}
if(Test-ThermalStop 'p12714-thermal: critical stop reason=0 SoC=92000'){throw 'zero reason'}
'Rev14.6.2 thermal stop classification PASS'

$sp=[pscustomobject]@{IsOpen=$false}
$closed=$false
try{[void](Read-Chunk)}catch{$closed=$_.Exception.Message -match '^SERIAL_DISCONNECTED:'}
if(!$closed){throw 'closed port not classified'}
'Rev14.6.2 closed port wrapper PASS'

# Actual runtime baseline shape, no serial/driver writes.
$script:stopSeen=$false
$before=@(
 'p1273_boot_identity = version=1 nonce=1234567890abcdef'
 'panel_id = 9503811'
 'p1271462_rx_stats = version=1 id=910443 source=1 attempts=1 id_reason=0 boot_vendor_skipped=1'
 'p1271462_guard_stats = version=1 phase=0 gate=0 epoch=0 parks=0 adopts=0 releases=0 samples=0 violations=0 reason=0 start_frame=0 end_frame=0 start_shadow=0 end_shadow=0 start_trig=0 end_trig=0 seen=1 sleep_ms=0'
 'p1277_auto_stats = enabled=0 own_lease=0 live_mode=0 fault=0 ufs_safe=1'
 'p12711_pilot_owner = 0'
 'p1277_panel_stats = request=0 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0 sleep=0 latch29=1'
 'p1278_panel_stats = permission=1 failed=0 pending=0 reviewed=1 off_count=1 clean=1 replays=0'
 'p127144_panel_stats = pending=0 fenced=0 post_active=0'
 'p127143_cpu_only = 0'
 'p127143_shub_mag = 0'
 'p12713_ufs_hold = 0'
 'p12712_var_sync = 0'
 'p127545_disp_stats = active=0 closed=0 pending=0 fault=0'
 'p1277_gpu_dvs_stats = active=0 failed=0 fault=0'
 'p127545_mfc_stats = active=0 fault=0'
 'p1277_layer2_stats = request=0 state=0 restored=1'
 'p12714_thermal_stats = stop=0 stop_reason=0'
 'p1273_boot_identity = version=1 nonce=1234567890abcdef'
)
Assert-PanelPreflight $before 2
$armed=@(
 'p1278_panel_mode = 2'
 'panel_id = 9503811'
 'p1271462_rx_stats = version=1 id=910443 source=1 attempts=1 id_reason=0 boot_vendor_skipped=1'
 'p1271462_guard_stats = version=1 phase=0 gate=0 epoch=0 parks=0 adopts=0 releases=0 samples=0 violations=0 reason=0 start_frame=0 end_frame=0 start_shadow=0 end_shadow=0 start_trig=0 end_trig=0 seen=1 sleep_ms=0'
 'p127144_panel_stats = pending=0 fenced=0 post_active=0'
 'p12714_thermal_stats = stop=0 stop_reason=0'
 'p127146_panel_stats = version=1 profile=0 ready=0 rx_fenced=0'
 'p12711_pilot_owner = 2'
 'p1277_panel_stats = request=1 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0 sleep=0 latch29=1'
 'p1278_panel_stats = off_count=1 clean=1 replays=0 reviewed=1 failed=0 pending=0'
 'p1273_boot_identity = version=1 nonce=1234567890abcdef'
)
Assert-PanelArmed $armed $before 2
function Expect-Failure([scriptblock]$Action){
 $failed=$false
 try{& $Action}catch{$failed=$true}
 if(!$failed){throw 'expected refusal'}
}
Expect-Failure { Assert-PanelPreflight ($before -replace 'reviewed=1','reviewed=0') 2 }
Expect-Failure { Assert-PanelPreflight ($before -replace 'own_lease=0','own_lease=69') 2 }
Expect-Failure { Assert-PanelPreflight ($before -replace 'p12711_pilot_owner = 0','p12711_pilot_owner = 2') 2 }
Expect-Failure { Assert-PanelPreflight ($before -replace 'fenced=0','fenced=1') 2 }
Expect-Failure { Assert-PanelArmed ($armed -replace 'off_count=1','off_count=2') $before 2 }
Expect-Failure { Assert-PanelArmed ($armed -replace 'request=1','request=0') $before 2 }
Expect-Failure { Assert-PanelArmed ($armed -replace 'nonce=1234567890abcdef','nonce=0000000000000000') $before 2 }
Expect-Failure { Set-PanelOnce 'p1278_panel_review' 1 }
Expect-Failure { Set-PanelOnce 'p1277_panel' 0 }
'Rev14.6.2 preflight, early OFF, missing review, boot and write allowlist mocks PASS'

# ACK and explicit refusal use one write only; never retry a write.
$script:writes=0;$script:reply='';$script:replyMode='ack'
$sp=[pscustomobject]@{}
$sp | Add-Member ScriptMethod Write {
 param([string]$cmd)
 $script:writes++
 $script:reply=if($script:replyMode -eq 'ack'){"usb: kern.hakios.p1278_panel_mode = 2`n"}elseif($script:replyMode -eq 'refusal'){"usb: sysctl kern.hakios.p1278_panel_mode=2: EPERM: permission/admission refused (1)`n"}else{''}
}
function Read-Chunk { $q=$script:reply;$script:reply='';return $q }
Set-PanelOnce 'p1278_panel_mode' 2
if($script:writes -ne 1){throw 'ACK write count'}
$script:replyMode='refusal'
Expect-Failure {Set-PanelOnce 'p1278_panel_mode' 2}
if($script:writes -ne 2){throw 'refusal write count'}
$script:replyMode='missing'
Expect-Failure {Set-PanelOnce 'p1278_panel_mode' 2}
if($script:writes -ne 3){throw 'missing ACK must not resend'}
'Rev14.6.2 one-shot ACK/refusal/missing-ACK mock PASS'

# Qualification is explicit; no missing-ready fallback and no post/review writes.
Assert-ProfileReady 'version=1 ready=0 rx_fenced=1' 4
Assert-ProfileReady 'version=1 ready=3 rx_fenced=0' 15
Expect-Failure {Assert-ProfileReady 'version=1 ready=1 rx_fenced=0' 3}
Expect-Failure {Assert-ProfileReady 'version=1 ready=3 rx_fenced=1' 3}
Expect-Failure {Assert-ProfileReady 'version=1' 4}
Expect-Failure {Assert-PanelArmed $armed $before 2 4}
Assert-PanelArmed ($armed -replace 'profile=0','profile=4') $before 2 4
Expect-Failure {Set-PanelOnce 'p127146_profile' 16}
Expect-Failure {Set-PanelOnce 'p127146_probe' 4}
if($script:writes -ne 3){throw 'denied profile/probe must not write'}
'Rev14.6.2 explicit qualification, profile readback and post-probe exclusion mocks PASS'

# Real console error shape, independent boot ID and arm-only reconciliation.
Expect-Failure { Assert-PanelIdentity ($before -replace 'panel_id = 9503811','panel_id = 0') }
Expect-Failure { Assert-PanelIdentity ($before -replace 'source=1','source=0') }
Expect-Failure { Assert-PanelIdentity ($before -replace 'attempts=1','attempts=4') }
Expect-Failure { Assert-PanelIdentity ($before -replace 'id=910443','id=910444') }
Expect-Failure { Assert-PanelArmed ($armed -replace 'latch29=1','latch29=2') $before 2 }
Expect-Failure { Assert-PanelArmed ($armed -replace 'persistent=0','persistent=1') $before 2 }
Expect-Failure { Assert-PanelArmed ($armed -replace 'fenced=0','fenced=1') $before 2 }
Expect-Failure { Assert-PanelArmed ($armed -replace 'stop=0','stop=1') $before 2 }
$script:replyMode='refusal'
try{Set-PanelOnce 'p1278_panel_mode' 2;throw 'unexpected success'}catch{if($_.Exception.Message -notmatch '^PANEL_ARM_REFUSED p1278_panel_mode : EPERM:'){throw}}
if($script:writes -ne 4 -or $script:lastWriteAck -ne 'refused'){throw 'exact setter refusal'}
$sp | Add-Member -Force ScriptMethod Write {
 param([string]$cmd)
 $script:writes++
 $script:reply=if($script:replyMode -eq 'set'){"usb: sysctl kern.hakios.p1277_panel=1: set (0)`n"}elseif($script:replyMode -eq 'refusal'){"usb: sysctl kern.hakios.p1277_panel=1: EPERM: refused (1)`n"}else{''}
}
$script:replyMode='set'
Set-PanelOnce 'p1277_panel' 1 -AllowMissingAck
if($script:writes -ne 5 -or $script:lastWriteAck -ne 'set'){throw 'set ACK'}
$script:replyMode='refusal'
Expect-Failure {Set-PanelOnce 'p1277_panel' 1 -AllowMissingAck}
if($script:writes -ne 6 -or $script:lastWriteAck -ne 'refused'){throw 'explicit refusal must not reconcile'}
$script:replyMode='missing'
Set-PanelOnce 'p1277_panel' 1 -AllowMissingAck
if($script:writes -ne 7 -or $script:lastWriteAck -ne 'missing'){throw 'one arm write for missing ACK'}
Assert-PanelArmed $armed $before 2
Expect-Failure {Assert-PanelArmed ($armed -replace 'request=1','request=0') $before 2}
Expect-Failure {Set-PanelOnce 'p127146_profile' 8 -AllowMissingAck}
if($script:writes -ne 7){throw 'non-arm reconciliation not allowed'}
$src=Get-Content -LiteralPath (Join-Path $PSScriptRoot 's9-rev1462-capture.ps1') -Raw
if($src.IndexOf('Assert-PanelIdentity $before') -ge $src.IndexOf('$preFields=if')){throw 'identity must be early'}
if(!$src.Contains('if($FastPanel -and ($ProbeOnly -or $CheckOnly)){0}') -or !$src.Contains('$wakeStatus=''skipped_fast''') -or !$src.Contains('if(!$FastPanel -or $FullWake)')){throw 'fast windows or wake skip missing'}
'Rev14.6.2 identity fail-fast, actual setter format, same-boot arm reconciliation, fast probe and wake skip PASS'

# Use Rev145 observed final schema with Rev1461 identity and profile evidence.
$completedBefore=$before -replace 'pending=0 fenced=0 post_active=0','pending=0 fenced=0 post_active=0 host_clean=1 visual_pass=1 visual_fail=0'
$completed=@(
 'panel_id = 9503811'
 'p1271462_rx_stats = version=1 id=910443 source=1 attempts=1 id_reason=0 boot_vendor_skipped=1'
 'p1271462_guard_stats = version=1 phase=0 gate=1 epoch=1 parks=1 adopts=1 releases=1 samples=65 violations=0 reason=0 start_frame=4300 end_frame=4300 start_shadow=0 end_shadow=0 start_trig=1011 end_trig=1011 seen=1 sleep_ms=60000'
 'p1278_panel_mode = 2'
 'p12711_pilot_owner = 2'
 'p1277_panel_stats = request=0 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0 fallback=0 sleep=1 latch29=2'
 'p1278_panel_stats = off_mode=2 off_count=2 clean=2 replays=1 reviewed=1 failed=0 pending=0 reason=0 refusal=0 drain=3'
 'p127144_panel_stats = host_clean=2 visual_pass=1 visual_fail=0 pending=1 fenced=0 sync=3f sync_failed=0 ffc_blocked=1 post_active=0 post_gen=5 post_result=1 post_submit=4321 post_done=4322'
 'p127146_panel_stats = version=1 profile=8 applied=8 link_seq=5 ready=0 rx_fenced=1'
 'p127145_dpu_stats = seq=1 reason=0 last_valid=1 last_shadow=0'
 'p12714_thermal_stats = stop=0 stop_reason=0'
)
Assert-PanelCompleted $completed $completedBefore 2 8
Expect-Failure {Assert-PanelCompleted ($completed -replace 'applied=8','applied=0') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'post_result=1','post_result=2') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'post_done=4322','post_done=4321') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'off_count=2','off_count=3') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'link_seq=5','link_seq=4') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'profile=8 applied=8','profile=9 applied=9') $completedBefore 2 9}
Assert-PanelCompleted ($completed -replace 'profile=8 applied=8','profile=9 applied=9' -replace 'sync=3f','sync=1ff' -replace 'ffc_blocked=1','ffc_blocked=0') $completedBefore 2 9
'Rev14.6.2 host completion witness and no partial-profile approval PASS'

Expect-Failure {Assert-PanelIdentity ($before -replace 'boot_vendor_skipped=1','boot_vendor_skipped=0')}
Assert-PanelIdentity ($before -replace 'attempts=1','attempts=3')
Expect-Failure {Assert-GuardOpen ($before -replace 'seen=1','seen=0')}
Expect-Failure {Assert-GuardOpen ($before -replace 'gate=0','gate=80000000')}
Expect-Failure {Assert-PanelArmed ($armed -replace 'epoch=0','epoch=1') $before 2}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'end_frame=4300','end_frame=4301') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'end_shadow=0','end_shadow=8000003f') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'end_trig=1011','end_trig=1001') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'sleep_ms=60000','sleep_ms=40000') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'adopts=1','adopts=0') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'violations=0','violations=1') $completedBefore 2 8}
Expect-Failure {Assert-PanelCompleted ($completed -replace 'samples=65','samples=2') $completedBefore 2 8}
'Rev14.6.2 actual ID provenance, native ABI, sleep guard deltas and interval witness mocks PASS'
