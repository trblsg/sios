# Host-only mock; never opens serial.
$ErrorActionPreference='Stop'
$tok=$null;$err=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev10-capture.ps1'),[ref]$tok,[ref]$err)
if($err.Count){throw ($err|Out-String)}
foreach($name in @('Add-Field','Read-Wake','Compare-IRQ')){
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
'Rev10 capture mock: 75 rows, replacement, sequence gap, IRQ monotonicity PASS'
