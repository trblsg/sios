#requires -Version 5.1
$ErrorActionPreference='Stop'
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 's9-rev1548-auto.ps1'),[ref]$tokens,[ref]$errors)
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
$scriptText=Get-Content (Join-Path $PSScriptRoot 's9-rev1548-auto.ps1') -Raw
if($scriptText -match 'sysctl kern\.hakios\.[^"\r\n]+=' -or $scriptText -match 'Send-Navigation|Set-Once'){throw 'unexpected device write/navigation'}
# Initial receive-only settle is required before first thermal command.
if($scriptText -notmatch '\.Open\(\)\s+Receive-Startup\s+\$script:lastTemp=Read-Temperature'){throw 'missing serial settle'}
if($scriptText -notmatch '\$timeout=if\(\$first\)\{5000\}else\{2000\}'){throw 'first read deadline'}
if(([regex]::Matches($scriptText,'\$script:sp\.Write\(')).Count -ne 1){throw 'unexpected extra serial command path'}
foreach($hint in @('NO_SERIAL_RX','NO_RX_AFTER_REQUEST','RX_WITHOUT_MATCHED_REPLY')){if(!$scriptText.Contains($hint)){throw "missing $hint"}}
'PASS P1546 read-only smoke, cold/heat/slope guards and active/OFF GPU observation'
# Replay the exact captured 127-character PuTTY buffer with the
# source-defined usbacm_line_feed semantics (DEL removes a byte).
function Invoke-LineModel([string]$Initial,[string]$Bytes){
 $line=$Initial;$commands=@()
 foreach($ch in $Bytes.ToCharArray()){
  $b=[int]$ch
  if($b -eq 10 -or $b -eq 13){if($line.Length){$commands+=@($line);$line=''};continue}
  if($b -eq 8 -or $b -eq 127){if($line.Length){$line=$line.Substring(0,$line.Length-1)};continue}
  if($b -ge 32 -and $b -le 126 -and $line.Length -lt 127){$line+=$ch}
 }
 return $commands
}
$stale=('PuTTY'*26).Substring(0,127)
$cmd='sysctl kern.hakios.p1530_temperature'
Check (Invoke-LineModel $stale ($cmd+[char]10)) $stale
$wire=New-ReadCommand 'p1530_temperature' $true
Check $wire.Length (128+$cmd.Length+1)
foreach($pending in @('', 'return', 'sysctl kern.hakios.p1541_floor_auto=183', $stale)){
 $out=@(Invoke-LineModel $pending $wire)
 Check $out.Count 1
 Check $out[0] $cmd
}
Check (New-ReadCommand 'p1546_revision' $false) ("sysctl kern.hakios.p1546_revision"+[char]10)
'PASS P1546 startup drain, single request and bounded transport diagnostics'
$g.fault='0';$g.active='1';$g.mode='3';$g.auto='0';$g.limit='23';Assert-GpuObserved $g
$g.limit='0';$caught=$false;try{Assert-GpuObserved $g}catch{$caught=$true};if(!$caught){throw 'zero budget accepted'}
$l=@{enabled=1;job_fail_boot=0;wake_fail_boot=0;sessions=2;closed_ms=35001;closed_gates=1;closed_off_ms=27814;last_clean=1;stop=0;stop_mask=0;active=1;madvise_unlocked=100}
Assert-GpuLifecycle $l
$l.closed_gates=25;$caught=$false;try{Assert-GpuLifecycle $l}catch{$caught=$true};if(!$caught){throw 'cumulative budget accepted'}
$l.closed_gates=1;$l.job_fail_boot=1;$caught=$false;try{Assert-GpuLifecycle $l}catch{$caught=$true};if(!$caught){throw 'boot job fault accepted'}
$c=@{policy_rev='2';cc_path='1';preview_guard='66';cc0='51';cc1='00';enabled='1';limit_writes='0';seq='4';at='100';age_ms='100';valid='1';cc_valid='1';temp_valid='1';state='3';input_ma='500';charge_ma='450';rp_ma='500';target_input_ma='0';stable='0';guard='0';result='4';kick_ack='2';verified='2';errors='0';host='1'}
Assert-Charger $c
$c.rp_ma='1500';$c.target_input_ma='900';$c.stable='3';$c.preview_guard='0';Assert-Charger $c
$c.rp_ma='500';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'unqualified preview accepted'}
$c.target_input_ma='0';$c.state='11';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'expired WDT accepted'}
$c.state='3';$c.errors='1';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'charger error accepted'}
$c.errors='0';$c.guard='512';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'latched fault accepted'}
$c.guard='0';$c.cc_path='2';$c.cc0='00';$c.cc1='08';$c.rp_ma='0';$c.preview_guard='70';$c.stable='0';Assert-Charger $c
$c.target_input_ma='900';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'legacy current grant accepted'}
$c.target_input_ma='0';$c.input_ma='900';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'legacy raised limit accepted'}
$c.input_ma='500';$c.policy_rev='1';$caught=$false;try{Assert-Charger $c}catch{$caught=$true};if(!$caught){throw 'old policy accepted'}
'PASS P1548.1 console recovery, GPU lifecycle, strict legacy witness and separate preview mocks'
