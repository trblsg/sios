# Host-only mock; never opens serial.
$ErrorActionPreference='Stop'
$tok=$null;$err=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev143-capture.ps1'),[ref]$tok,[ref]$err)
if($err.Count){throw ($err|Out-String)}
foreach($name in @('Add-Field','Read-Wake','Compare-IRQ','Get-FieldPattern','Test-ThermalStop','Read-Chunk')){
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
'Rev14.3 capture mock: 75 rows, replacement, sequence gap, IRQ monotonicity PASS'

$pattern=(Get-FieldPattern 'p12710_wake14')+'\s*=\s*([^\r\n]+)[\r\n]'
$line="WifiScan log fragment,usb: kern.hakios.p12710_wake14 = version=2 event=7 page=14 rows=1 total=75 row="+((1..28)-join ',')+"`n"
$m=[regex]::Match($line,$pattern)
if(!$m.Success -or $m.Groups[1].Value -notmatch '^version=2 event=7 page=14'){throw 'interleaved USB response'}
if([regex]::IsMatch($line.Replace('wake14','wake15'),$pattern)){throw 'wrong key matched'}
'Rev14.3 interleaved response and exact key PASS'

if(!(Test-ThermalStop 'p12714-thermal: critical stop reason=1 SoC=93000 battery_cached=39')){throw 'thermal stop classification'}
if(Test-ThermalStop 'p127141-thermal: ticks=123 fps=20 stop=0'){throw 'false stop classification'}
if(Test-ThermalStop 'p12714-thermal: critical stop reason=0 SoC=92000'){throw 'zero reason'}
'Rev14.3 thermal stop classification PASS'

$sp=[pscustomobject]@{IsOpen=$false}
$closed=$false
try{[void](Read-Chunk)}catch{$closed=$_.Exception.Message -match '^SERIAL_DISCONNECTED:'}
if(!$closed){throw 'closed port not classified'}
'Rev14.3 closed port wrapper PASS'
