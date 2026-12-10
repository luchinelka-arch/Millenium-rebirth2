param([string]$Root)
$ErrorActionPreference = 'Stop'
$engine = Join-Path $Root 'Godot_v4.7.2-stable_win64.exe'
$icon   = Join-Path $Root 'GameIcon.ico'
$game   = Join-Path $Root 'game'
if (-not (Test-Path $engine)) { Write-Host 'Engine exe not found (Git LFS not downloaded?): ' $engine; exit 1 }
if (-not (Test-Path $icon))   { Write-Host 'Icon not found: ' $icon; exit 1 }
$desktop = [Environment]::GetFolderPath('Desktop')
$lnk = Join-Path $desktop 'Millennium Rebirth.lnk'
$sh = New-Object -ComObject WScript.Shell
$s = $sh.CreateShortcut($lnk)
$s.TargetPath = $engine
$s.Arguments = '--path "' + $game + '"'
$s.WorkingDirectory = $Root
$s.IconLocation = $icon + ',0'
$s.Description = 'Millennium Rebirth'
$s.Save()
Write-Host 'Shortcut created:' $lnk
