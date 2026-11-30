# Host-only mock; never opens serial.
$ErrorActionPreference='Stop'
$tok=$null;$err=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev146-capture.ps1'),[ref]$tok,[ref]$err)
if($err.Count){throw ($err|Out-String)}
foreach($name in @('Add-Field','Read-Wake','Compare-IRQ','Get-FieldPattern','Test-ThermalStop','Read-Chunk','Get-PanelField','Panel-Has','Assert-PanelPreflight','Assert-PanelArmed','Assert-ProfileReady','Set-PanelOnce')){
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
'Rev14.6 capture mock: 75 rows, replacement, sequence gap, IRQ monotonicity PASS'

$pattern=(Get-FieldPattern 'p12710_wake14')+'\s*=\s*([^\r\n]+)[\r\n]'
$line="WifiScan log fragment,usb: kern.hakios.p12710_wake14 = version=2 event=7 page=14 rows=1 total=75 row="+((1..28)-join ',')+"`n"
$m=[regex]::Match($line,$pattern)
if(!$m.Success -or $m.Groups[1].Value -notmatch '^version=2 event=7 page=14'){throw 'interleaved USB response'}
if([regex]::IsMatch($line.Replace('wake14','wake15'),$pattern)){throw 'wrong key matched'}
'Rev14.6 interleaved response and exact key PASS'

if(!(Test-ThermalStop 'p12714-thermal: critical stop reason=1 SoC=93000 battery_cached=39')){throw 'thermal stop classification'}
if(Test-ThermalStop 'p127141-thermal: ticks=123 fps=20 stop=0'){throw 'false stop classification'}
if(Test-ThermalStop 'p12714-thermal: critical stop reason=0 SoC=92000'){throw 'zero reason'}
'Rev14.6 thermal stop classification PASS'

$sp=[pscustomobject]@{IsOpen=$false}
$closed=$false
try{[void](Read-Chunk)}catch{$closed=$_.Exception.Message -match '^SERIAL_DISCONNECTED:'}
if(!$closed){throw 'closed port not classified'}
'Rev14.6 closed port wrapper PASS'

# Actual runtime baseline shape, no serial/driver writes.
$script:stopSeen=$false
$before=@(
 'p1273_boot_identity = version=1 nonce=1234567890abcdef'
 'p1277_auto_stats = enabled=0 own_lease=0 live_mode=0 fault=0 ufs_safe=1'
 'p12711_pilot_owner = 0'
 'p1277_panel_stats = request=0 persistent=0 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0'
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
 'p127146_panel_stats = version=1 profile=0 ready=0 rx_fenced=0'
 'p12711_pilot_owner = 2'
 'p1277_panel_stats = request=1 asleep=0 pending=0 failed=0 fault=0 wake_uncertain=0'
 'p1278_panel_stats = off_count=1 clean=1 replays=0'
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
'Rev14.6 preflight, early OFF, missing review, boot and write allowlist mocks PASS'

# ACK and explicit refusal use one write only; never retry a write.
$script:writes=0;$script:reply='';$script:replyMode='ack'
$sp=[pscustomobject]@{}
$sp | Add-Member ScriptMethod Write {
 param([string]$cmd)
 $script:writes++
 $script:reply=if($script:replyMode -eq 'ack'){"usb: kern.hakios.p1278_panel_mode = 2`n"}elseif($script:replyMode -eq 'refusal'){"usb: kern.hakios.p1278_panel_mode: permission/admission refused (1)`n"}else{''}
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
'Rev14.6 one-shot ACK/refusal/missing-ACK mock PASS'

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
'Rev14.6 explicit qualification, profile readback and post-probe exclusion mocks PASS'
