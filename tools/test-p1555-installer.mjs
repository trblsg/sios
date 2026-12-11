import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import path from 'node:path';
const env={...process.env};
if(process.platform==='win32'){
 const git=path.join(process.env.ProgramFiles||'C:\\Program Files','Git'),bash=path.join(git,'bin','bash.exe');
 if(!env.BASH_PATH && existsSync(bash))env.BASH_PATH=bash;
 env.Path=[path.join(git,'bin'),path.join(git,'cmd'),env.Path||env.PATH||''].join(path.delimiter);env.PATH=env.Path;
}
function check(cmd,args){const r=spawnSync(cmd,args,{env,stdio:'inherit'});if(r.error)throw r.error;if(r.status!==0)process.exit(r.status??1);}
check(process.execPath,['tools/test-p1273-build-guard.mjs']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1545-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1546-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1547-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1548-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1549-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1550-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1551-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1552-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1553-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1554-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1555-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1556-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1557-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1558-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1559-auto.ps1']);
check(process.execPath,['tools/test-p1559-firmware.mjs']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1560-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1561-auto.ps1']);
check(process.platform==='win32'?'powershell.exe':'pwsh',['-NoProfile','-ExecutionPolicy','Bypass','-File','tools/test-s9-rev1562-auto.ps1']);
console.log('PASS P1562 installer guard and host mocks (native and device validation separate)');
