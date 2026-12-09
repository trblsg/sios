#requires -Version 5.1
$ErrorActionPreference='Stop'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev1546-auto.ps1'),[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors|Out-String)}
foreach($f in $ast.FindAll({param($n)$n -is [Management.Automation.Language.FunctionDefinitionAst]},$false)){. ([scriptblock]::Create($f.Extent.Text))}
function Check($a,$z){if([string]$a -cne [string]$z){throw "expected $z got $a"}}
$t=@{big='62000';little='61000';gpu='61000';battery='35';age_ms='600';valid='1';state='0';sample='26000000'}
Check (Get-CoolStop $t) ''
foreach($k in @('big','little','gpu','battery')){
 $z=$t.Clone();$z[$k]=@{big=70000;little=68000;gpu=70000;battery=42}[$k];Check (Get-CoolStop $z) 'THERMAL_LIMIT'
}
$z=$t.Clone();$z.age_ms='2001';Check (Get-CoolStop $z) 'INVALID_OR_STALE_TMU'
$z=$t.Clone();$z.valid='0';Check (Get-CoolStop $z) 'INVALID_OR_STALE_TMU'
$z=$t.Clone();$z.state='3';Check (Get-CoolStop $z) 'THERMAL_LIMIT'
$z=$t.Clone();$z.sample='52000000';$z.big='64000';Check (Get-CoolStop $z $t) 'RAPID_RISE'
$g=@{fault='0';wake_failed='0';active='1';domain='0';safe='0';mode='3';auto='0';limit='24';gates='1';jobs='0';off_ms='1000'}
Assert-GpuObserved $g
$g.domain='1';$g.safe='1';$g.jobs='1';Assert-GpuObserved $g
$g.active='0';$g.mode='2';$g.auto='1';Assert-GpuObserved $g
$g.fault='1';$caught=$false;try{Assert-GpuObserved $g}catch{$caught=$true};if(!$caught){throw 'GPU fault not stopped'}
$scriptText=Get-Content (Join-Path $PSScriptRoot 's9-rev1546-auto.ps1') -Raw
if($scriptText -match 'sysctl kern\.hakios\.[^"\r\n]+=' -or $scriptText -match 'Send-Navigation|Set-Once'){throw 'unexpected device write/navigation'}
# Initial receive-only settle is required before first thermal command.
if($scriptText -notmatch '\.Open\(\)\s+Receive-Startup\s+\$script:lastTemp=Read-Temperature'){throw 'missing serial settle'}
if($scriptText -notmatch '\$timeout=if\(\$first\)\{5000\}else\{2000\}'){throw 'first read deadline'}
if(([regex]::Matches($scriptText,'\$script:sp\.Write\(')).Count -ne 1){throw 'unexpected extra serial command path'}
foreach($hint in @('NO_SERIAL_RX','NO_RX_AFTER_REQUEST','RX_WITHOUT_MATCHED_REPLY')){if(!$scriptText.Contains($hint)){throw "missing $hint"}}
'PASS P1546 read-only smoke, cold/heat/slope guards and active/OFF GPU observation'
'PASS P1546 startup drain, single request and bounded transport diagnostics'
