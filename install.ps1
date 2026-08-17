#requires -Version 5.1
$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'
try{[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12}catch{}
$Workspace='C:\Code'; $TempDir=Join-Path $env:TEMP 'LazyHuman'; $LazyHumanDir=Join-Path $env:USERPROFILE '.lazyhuman'; $BinDir=Join-Path $LazyHumanDir 'bin'
function Step([string]$Text){Write-Host "`n>>> $Text" -ForegroundColor Cyan}; function Ok([string]$Text){Write-Host "    [OK] $Text" -ForegroundColor Green}; function Skip([string]$Text){Write-Host "    [SKIP] $Text" -ForegroundColor DarkGray}; function Warn([string]$Text){Write-Host "    [!] $Text" -ForegroundColor Yellow}
function Refresh-Path{$machine=[Environment]::GetEnvironmentVariable('Path','Machine');$user=[Environment]::GetEnvironmentVariable('Path','User');$env:Path="$machine;$user"}
function Have-Command([string]$Name){return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)}
function Find-CodeExe{$c=@("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe","$env:ProgramFiles\Microsoft VS Code\Code.exe","${env:ProgramFiles(x86)}\Microsoft VS Code\Code.exe");try{$r=Get-Process Code -ErrorAction SilentlyContinue|Where-Object{$_.Path}|Select-Object -First 1 -ExpandProperty Path;if($r){$c+=$r}}catch{};try{$x=Get-Command code.exe -ErrorAction SilentlyContinue;if($x -and $x.Source){$c+=$x.Source}}catch{};$roots=@('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*');foreach($root in $roots){try{Get-ItemProperty $root -ErrorAction SilentlyContinue|Where-Object{$_.DisplayName -like 'Microsoft Visual Studio Code*'}|ForEach-Object{if($_.InstallLocation){$c+=(Join-Path $_.InstallLocation 'Code.exe')};if($_.DisplayIcon){$c+=($_.DisplayIcon -replace ',\d+$','')}}}catch{}};foreach($x in ($c|Where-Object{$_}|Select-Object -Unique)){$x=$x.Trim('"');if(Test-Path -LiteralPath $x -PathType Leaf){return $x}};return $null}
function Download-File{param([string]$Url,[string]$Destination);if(Test-Path $Destination){Remove-Item $Destination -Force -ErrorAction SilentlyContinue};Write-Host "    Downloading $Url" -ForegroundColor DarkGray;for($i=1;$i -le 2;$i++){try{Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing -TimeoutSec 900;if((Test-Path $Destination)-and(Get-Item $Destination).Length -gt 0){return}}catch{Remove-Item $Destination -Force -ErrorAction SilentlyContinue;if($i-lt 2){Start-Sleep 2}}};for($i=1;$i -le 2;$i++){try{$client=New-Object System.Net.WebClient;$client.Headers['User-Agent']='Lazy-Human-Installer/1.0';$client.DownloadFile($Url,$Destination);$client.Dispose();if((Test-Path $Destination)-and(Get-Item $Destination).Length -gt 0){return}}catch{try{$client.Dispose()}catch{};Remove-Item $Destination -Force -ErrorAction SilentlyContinue;if($i-lt 2){Start-Sleep 2}}};try{$bits=Get-Command Start-BitsTransfer -ErrorAction SilentlyContinue;if($bits){Start-BitsTransfer -Source $Url -Destination $Destination -DisplayName 'Lazy Human';if((Test-Path $Destination)-and(Get-Item $Destination).Length -gt 0){return}}}catch{Remove-Item $Destination -Force -ErrorAction SilentlyContinue};throw "Unable to download $Url."}
function Install-Exe([string]$Url,[string]$FileName,[string]$Arguments){$file=Join-Path $TempDir $FileName;Download-File $Url $file;$p=Start-Process $file -ArgumentList $Arguments -Wait -PassThru;if($p.ExitCode -ne 0){throw "Installer failed: $FileName (exit $($p.ExitCode))"};Remove-Item $file -Force -ErrorAction SilentlyContinue}
Clear-Host;Write-Host '============================================================' -ForegroundColor Magenta;Write-Host '                    LAZY HUMAN' -ForegroundColor Magenta;Write-Host '               Windows 11 Installer' -ForegroundColor Magenta;Write-Host '============================================================' -ForegroundColor Magenta;Write-Host ''
$identity=[Security.Principal.WindowsIdentity]::GetCurrent();$principal=New-Object Security.Principal.WindowsPrincipal($identity);if(-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){Write-Host 'Administrator permission is required. Restarting...' -ForegroundColor Yellow;$script=$MyInvocation.MyCommand.Path;if(-not $script){throw 'Save install.ps1 locally if the shell cannot relaunch the piped script.'};Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$script`"";exit};Ok 'Administrator privileges'
Step 'Checking Windows';$os=Get-CimInstance Win32_OperatingSystem;Ok "$($os.Caption) $($os.Version)";if(-not [Environment]::Is64BitOperatingSystem){throw '64-bit Windows is required.'};Ok '64-bit Windows';New-Item -ItemType Directory -Path $TempDir,$Workspace,$LazyHumanDir,$BinDir -Force|Out-Null
Step 'Checking Git';Refresh-Path;if(Have-Command git){Ok 'Git already installed'}else{Install-Exe 'https://github.com/git-for-windows/git/releases/download/v2.55.0.windows.1/Git-2.55.0-64-bit.exe' 'Git-2.55.0-64-bit.exe' '/VERYSILENT /NORESTART /NOCANCEL /SP- /CLOSEAPPLICATIONS';Refresh-Path;Ok 'Git installed'}
Step 'Checking Visual Studio Code';$codeExe=Find-CodeExe;if($codeExe){try{$codeVersion=(Get-Item $codeExe).VersionInfo.ProductVersion}catch{$codeVersion=$null};if($codeVersion){Ok "VS Code already installed ($codeVersion)"}else{Ok 'VS Code already installed'}}else{$codeInstaller=Join-Path $TempDir 'VSCodeSetup.exe';Download-File 'https://update.code.visualstudio.com/latest/win32-x64-user/stable' $codeInstaller;$p=Start-Process $codeInstaller -ArgumentList '/VERYSILENT /NORESTART /MERGETASKS="addcontextmenufiles,addcontextmenufolders,addtopath"' -Wait -PassThru;if($p.ExitCode -ne 0){throw "VS Code installer failed (exit $($p.ExitCode))"};Remove-Item $codeInstaller -Force -ErrorAction SilentlyContinue;Refresh-Path;Ok 'VS Code installed'}
Step 'Checking PowerShell 7';Refresh-Path;if(Have-Command pwsh){try{$psVersion=& pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'}catch{$psVersion=$null};if($psVersion){Ok "PowerShell 7 already installed ($psVersion)"}else{Ok 'PowerShell 7 already installed'}}else{$releaseApi='https://api.github.com/repos/PowerShell/PowerShell/releases/latest';$headers=@{'User-Agent'='Lazy-Human-Installer/1.0'};try{$release=Invoke-RestMethod -Uri $releaseApi -Headers $headers -TimeoutSec 60;$asset=$release.assets|Where-Object{$_.name -match '^PowerShell-[0-9.]+-win-x64\.msi$'}|Select-Object -First 1;if(-not $asset){throw 'No current Windows x64 PowerShell MSI was found.'};$psInstaller=Join-Path $TempDir $asset.name;Download-File $asset.browser_download_url $psInstaller}catch{throw "Unable to locate the current PowerShell 7 Windows x64 installer: $($_.Exception.Message)"};$p=Start-Process msiexec.exe -ArgumentList "/i `"$psInstaller`" /qn /norestart" -Wait -PassThru;if($p.ExitCode -ne 0){throw "PowerShell 7 installer failed (exit $($p.ExitCode))"};Remove-Item $psInstaller -Force -ErrorAction SilentlyContinue;Refresh-Path;if(Have-Command pwsh){Ok 'PowerShell 7 installed'}else{throw 'PowerShell 7 installed but pwsh is not visible in PATH.'}}
Step 'Installing OpenAI Codex';Refresh-Path;if(Have-Command codex){Ok 'Codex already installed'}else{& powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "irm https://chatgpt.com/codex/install.ps1 | iex";Refresh-Path;if(Have-Command codex){Ok 'Codex installed'}else{Warn 'Codex installed but is not yet visible in this shell. Open a new terminal and run codex.'}}
Step 'Creating workspace';New-Item -ItemType Directory -Path $Workspace -Force|Out-Null;Ok $Workspace
$readme=@'
# Lazy Human Code

This workspace was created by Lazy Human.

## Start Codex

```powershell
cd C:\Code
codex
```

## Start VS Code

```powershell
cd C:\Code
code .
```

## Lazy Human commands

```powershell
lazyhuman code
lazyhuman codex
lazyhuman doctor
lazyhuman help
```
'@;$readmePath=Join-Path $Workspace 'README.md';if(-not(Test-Path $readmePath)){Set-Content $readmePath $readme -Encoding UTF8;Ok 'README.md created'}else{Skip 'README.md already exists'}
$gitignore=@'
# OS
.DS_Store
Thumbs.db
Desktop.ini
# VS Code
.vscode/*
!.vscode/settings.json
!.vscode/extensions.json
# Secrets
.env
.env.*
!.env.example
# Node
node_modules/
# Python
__pycache__/
*.py[cod]
.venv/
venv/
# Build
build/
dist/
out/
# Logs
*.log
'@;$gitignorePath=Join-Path $Workspace '.gitignore';if(-not(Test-Path $gitignorePath)){Set-Content $gitignorePath $gitignore -Encoding UTF8;Ok '.gitignore created'}else{Skip '.gitignore already exists'}
Step 'Configuring Git defaults';if(Have-Command git){git config --global init.defaultBranch main;git config --global core.autocrlf true;Ok 'Git defaults configured'}
$helper=@'
param([Parameter(Position=0)][string]$Action='help')
$Workspace='C:\Code'
function D([string]$Name,[scriptblock]$Test,[string]$Value='') { try { if (& $Test) { Write-Host "    [OK] $Name $Value" -ForegroundColor Green; return $true } } catch {}; Write-Host "    [!] $Name" -ForegroundColor Yellow; return $false }
function Doctor {
  Write-Host ''
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host '                 LAZY HUMAN DOCTOR' -ForegroundColor Cyan
  Write-Host '============================================================' -ForegroundColor Cyan
  Write-Host ''
  $healthy=$true
  $gitOk=D 'Git' { $null -ne (Get-Command git -ErrorAction SilentlyContinue) } $(if(Get-Command git -ErrorAction SilentlyContinue){try{(git --version)-replace '^git version ',' '}catch{''}})
  if(-not $gitOk){$healthy=$false}
  $code=$null;try{$code=Get-Process Code -ErrorAction SilentlyContinue|Where-Object{$_.Path}|Select-Object -First 1 -ExpandProperty Path}catch{}
  if(-not $code){$paths=@("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe","$env:ProgramFiles\Microsoft VS Code\Code.exe","${env:ProgramFiles(x86)}\Microsoft VS Code\Code.exe");$code=$paths|Where-Object{Test-Path $_}|Select-Object -First 1}
  $codeOk=D 'VS Code' { $null -ne $code } $(if($code){try{(Get-Item $code).VersionInfo.ProductVersion}catch{''}});if(-not $codeOk){$healthy=$false}
  $psOk=D 'PowerShell' { $null -ne (Get-Command pwsh -ErrorAction SilentlyContinue) } $(if(Get-Command pwsh -ErrorAction SilentlyContinue){try{& pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'}catch{''}});if(-not $psOk){$healthy=$false}
  $codexOk=D 'Codex' { $null -ne (Get-Command codex -ErrorAction SilentlyContinue) } $(if(Get-Command codex -ErrorAction SilentlyContinue){try{codex --version 2>$null}catch{''}});if(-not $codexOk){$healthy=$false}
  $wsOk=D 'Workspace' { Test-Path $Workspace } $Workspace;if(-not $wsOk){$healthy=$false}
  $lhOk=D 'LazyHuman command' { $null -ne (Get-Command lazyhuman -ErrorAction SilentlyContinue) };if(-not $lhOk){$healthy=$false}
  Write-Host ''
  Write-Host '    [--] GitHub CLI: not required' -ForegroundColor DarkGray
  Write-Host '    [--] Microsoft Store: not used' -ForegroundColor DarkGray
  Write-Host ''
  if($healthy){Write-Host '    OVERALL: HEALTHY' -ForegroundColor Green}else{Write-Host '    OVERALL: NEEDS ATTENTION' -ForegroundColor Yellow}
  Write-Host ''
}
switch($Action.ToLower()) {
  'code' {Set-Location $Workspace;code .}
  'codex' {Set-Location $Workspace;codex}
  'open' {Set-Location $Workspace;code .}
  'doctor' {Doctor}
  'help' {Write-Host '';Write-Host 'LAZY HUMAN' -ForegroundColor Magenta;Write-Host '  lazyhuman code   - open C:\Code in VS Code';Write-Host '  lazyhuman codex  - start Codex in C:\Code';Write-Host '  lazyhuman doctor - check your Lazy Human setup';Write-Host '  lazyhuman help   - show this help';Write-Host ''}
  default {Write-Host "Unknown command: $Action" -ForegroundColor Yellow;Write-Host 'Try: lazyhuman help'}
}
'@;Set-Content (Join-Path $LazyHumanDir 'LazyHuman.ps1') $helper -Encoding UTF8
$cmd='@echo off'+"`r`n"+'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%USERPROFILE%\.lazyhuman\LazyHuman.ps1" %*';Set-Content (Join-Path $BinDir 'lazyhuman.cmd') $cmd -Encoding ASCII;$userPath=[Environment]::GetEnvironmentVariable('Path','User');if(-not(($userPath-split ';')-contains $BinDir)){[Environment]::SetEnvironmentVariable('Path',(($userPath.TrimEnd(';')+';'+$BinDir).TrimStart(';')),'User')};Refresh-Path;Ok 'lazyhuman command installed';Remove-Item $TempDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host '';Write-Host '============================================================' -ForegroundColor Green;Write-Host '                 LAZY HUMAN READY' -ForegroundColor Green;Write-Host '============================================================' -ForegroundColor Green;Write-Host '';Write-Host 'Workspace: C:\Code' -ForegroundColor Cyan;Write-Host '';Write-Host 'Try:' -ForegroundColor Cyan;Write-Host '  lazyhuman doctor' -ForegroundColor Yellow;Write-Host '';Write-Host 'Microsoft Store: NOT USED.' -ForegroundColor Green