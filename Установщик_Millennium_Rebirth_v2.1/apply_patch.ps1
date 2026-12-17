# Установщик патчей Millennium Rebirth: накладывает zip-архив с папкой game на вашу папку проекта.
# Перед заменой делает резервную копию, умеет откатить последний патч.
param(
    [string]$PatchZip = '',
    [string]$ProjectDir = '',
    [switch]$Rollback
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
Add-Type -AssemblyName System.IO.Compression.FileSystem

$ConfigDir  = Join-Path $env:APPDATA 'MillenniumRebirthInstaller'
$ConfigFile = Join-Path $ConfigDir 'config.json'

function Say {
    param([string]$Text = '', [string]$Color = 'Gray')
    Write-Host $Text -ForegroundColor $Color
}

function Stop-Patcher {
    param([string]$Message)
    Say ''
    Say $Message 'Red'
    Say ''
    Read-Host 'Нажмите Enter, чтобы закрыть окно' | Out-Null
    exit 1
}

function Ask {
    param([string]$Prompt, [string]$Default)
    $a = Read-Host ($Prompt + ' [' + $Default + ']')
    if ([string]::IsNullOrWhiteSpace($a)) { return $Default }
    return $a.Trim().Trim('"')
}

function Find-ProjectDir {
    if ($ProjectDir -and (Test-Path -LiteralPath (Join-Path $ProjectDir 'game\project.godot'))) { return $ProjectDir }
    # 1) рядом со скриптом или выше
    $d = $PSScriptRoot
    for ($i = 0; $i -lt 3 -and $d; $i++) {
        if (Test-Path -LiteralPath (Join-Path $d 'game\project.godot')) { return $d }
        $d = Split-Path -Parent $d
    }
    # 2) папка, куда ставил основной установщик
    if (Test-Path -LiteralPath $ConfigFile) {
        try {
            $cfg = Get-Content -LiteralPath $ConfigFile -Raw | ConvertFrom-Json
            if ($cfg.InstallDir -and (Test-Path -LiteralPath (Join-Path $cfg.InstallDir 'game\project.godot'))) { return $cfg.InstallDir }
        } catch {}
    }
    # 3) спросить
    Say 'Не нашёл папку проекта автоматически.' 'Yellow'
    $p = Ask 'Путь к папке, внутри которой лежит папка game' ''
    if ($p -and (Test-Path -LiteralPath (Join-Path $p 'game\project.godot'))) { return $p }
    Stop-Patcher 'В указанной папке нет game\project.godot. Укажите папку, внутри которой лежит папка game.'
}

function Find-PatchZip {
    if ($PatchZip -and (Test-Path -LiteralPath $PatchZip)) { return $PatchZip }
    $found = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.zip' -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'Патч*' -or $_.Name -like 'patch*' -or $_.Name -like 'Patch*' })
    if ($found.Count -eq 1) { return $found[0].FullName }
    if ($found.Count -gt 1) {
        Say 'Найдено несколько архивов с патчами:'
        for ($i = 0; $i -lt $found.Count; $i++) { Say ('  ' + ($i + 1) + ' - ' + $found[$i].Name) }
        $n = [int](Ask 'Номер архива' '1')
        if ($n -ge 1 -and $n -le $found.Count) { return $found[$n - 1].FullName }
    }
    $p = Ask 'Перетащите сюда zip-архив с патчем или введите путь' ''
    if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    Stop-Patcher 'Архив с патчем не найден. Положите zip рядом с этим скриптом (имя начинается с «Патч») или укажите путь.'
}

function Get-BackupRoot {
    param([string]$Project)
    return (Join-Path $Project '_patch_backups')
}

function Get-RelPath {
    param([string]$Name)
    return ($Name -replace '/', '\')
}

function Test-SafeEntry {
    param([string]$Name)
    if ($Name -match '^[A-Za-z]:' -or $Name.StartsWith('/') -or $Name.StartsWith('\')) { return $false }
    if ($Name -match '(^|[\\/])\.\.([\\/]|$)') { return $false }
    return $true
}

function Apply-Patch {
    param([string]$Project, [string]$Zip)
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $backup = Join-Path (Get-BackupRoot $Project) $stamp
    $filesBackup = Join-Path $backup 'files'
    $manifestPath = Join-Path $backup 'manifest.json'

    $arc = [System.IO.Compression.ZipFile]::OpenRead($Zip)
    try {
        $entries = @($arc.Entries | Where-Object { $_.Name -ne '' -and $_.FullName.StartsWith('game/') })
        if ($entries.Count -eq 0) { Stop-Patcher 'В архиве нет файлов внутри папки game/. Это не патч для проекта.' }
        foreach ($e in $entries) {
            if (-not (Test-SafeEntry $e.FullName)) { Stop-Patcher ('В архиве небезопасный путь: ' + $e.FullName) }
        }
        $newCount = 0
        $replaceCount = 0
        foreach ($e in $entries) {
            if (Test-Path -LiteralPath (Join-Path $Project (Get-RelPath $e.FullName))) { $replaceCount++ } else { $newCount++ }
        }
        Say ''
        Say ('Патч: ' + (Split-Path -Leaf $Zip)) 'Cyan'
        Say ('Проект: ' + $Project)
        Say ('Будет заменено файлов: ' + $replaceCount + ', добавлено новых: ' + $newCount)
        Say 'Заменяемые файлы сначала сохранятся в папку _patch_backups.'
        $go = Ask 'Применить патч? (д/н)' 'д'
        if ($go -notmatch '^(д|y|да|yes)') { Say 'Отменено. Ничего не изменено.' 'Yellow'; return }

        New-Item -ItemType Directory -Force -Path $filesBackup | Out-Null
        $replaced = New-Object System.Collections.Generic.List[string]
        $added = New-Object System.Collections.Generic.List[string]
        foreach ($e in $entries) {
            $rel = Get-RelPath $e.FullName
            $dest = Join-Path $Project $rel
            if (Test-Path -LiteralPath $dest) {
                $bk = Join-Path $filesBackup $rel
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bk) | Out-Null
                Copy-Item -LiteralPath $dest -Destination $bk -Force
                $replaced.Add($rel)
            } else {
                $added.Add($rel)
            }
        }
        # копирование после того, как резервная копия собрана полностью
        foreach ($e in $entries) {
            $rel = Get-RelPath $e.FullName
            $dest = Join-Path $Project $rel
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $dest, $true)
        }
        $manifest = [pscustomobject]@{ Patch = (Split-Path -Leaf $Zip); Replaced = @($replaced); Added = @($added) }
        $manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        Say ''
        Say ('Патч применён: заменено ' + $replaced.Count + ', добавлено ' + $added.Count + '.') 'Green'
        Say 'Если что-то пошло не так, запустите ROLLBACK_PATCH.bat: он вернёт всё как было.'
    } finally {
        $arc.Dispose()
    }
    Import-Project $Project
}

function Import-Project {
    param([string]$Project)
    $exe = Join-Path $Project 'Godot_v4.7.2-stable_win64.exe'
    if (-not (Test-Path -LiteralPath $exe) -or (Get-Item -LiteralPath $exe).Length -lt 20MB) {
        Say 'Движок Godot рядом не найден: пересборку ресурсов пропускаю (Godot сам сделает её при первом запуске).' 'Yellow'
        return
    }
    Say 'Готовлю новые ресурсы (до пары минут)...' 'Cyan'
    try {
        $argLine = '--headless --editor --path "' + (Join-Path $Project 'game') + '" --quit'
        Start-Process -FilePath $exe -ArgumentList $argLine -WorkingDirectory $Project -Wait -WindowStyle Hidden | Out-Null
    } catch {
        Say ('Подготовку ресурсов выполнить не удалось: ' + $_.Exception.Message) 'Yellow'
    }
}

function Undo-LastPatch {
    param([string]$Project)
    $root = Get-BackupRoot $Project
    if (-not (Test-Path -LiteralPath $root)) { Stop-Patcher 'Резервных копий нет: откатывать нечего.' }
    $last = Get-ChildItem -LiteralPath $root -Directory | Sort-Object Name -Descending | Select-Object -First 1
    if (-not $last) { Stop-Patcher 'Резервных копий нет: откатывать нечего.' }
    $manifestPath = Join-Path $last.FullName 'manifest.json'
    if (-not (Test-Path -LiteralPath $manifestPath)) { Stop-Patcher 'В последней резервной копии нет описания (manifest.json). Откат невозможен.' }
    $m = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $nRep = @($m.Replaced).Count
    $nAdd = @($m.Added).Count
    Say ('Откат патча «' + $m.Patch + '» от ' + $last.Name) 'Cyan'
    Say ('Будет возвращено прежних файлов: ' + $nRep + ', удалено добавленных патчем: ' + $nAdd)
    $go = Ask 'Откатить? (д/н)' 'д'
    if ($go -notmatch '^(д|y|да|yes)') { Say 'Отменено.' 'Yellow'; return }
    foreach ($rel in @($m.Replaced)) {
        $src = Join-Path (Join-Path $last.FullName 'files') $rel
        $dest = Join-Path $Project $rel
        if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination $dest -Force }
    }
    foreach ($rel in @($m.Added)) {
        $dest = Join-Path $Project $rel
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }
    }
    # пометить копию как использованную, чтобы повторный откат не трогал уже откатанное
    Rename-Item -LiteralPath $last.FullName -NewName ($last.Name + '_rolled_back')
    Say 'Откат выполнен.' 'Green'
}

try {
    Say '============================================' 'Cyan'
    Say '   Millennium Rebirth - установщик патчей' 'Cyan'
    Say '============================================' 'Cyan'
    $proj = Find-ProjectDir
    if ($Rollback) {
        Undo-LastPatch $proj
    } else {
        $zip = Find-PatchZip
        Apply-Patch $proj $zip
    }
    Say ''
    Read-Host 'Готово. Нажмите Enter, чтобы закрыть окно' | Out-Null
} catch {
    Say ''
    Say ('Непредвиденная ошибка: ' + $_.Exception.Message) 'Red'
    Read-Host 'Нажмите Enter, чтобы закрыть окно' | Out-Null
    exit 1
}
