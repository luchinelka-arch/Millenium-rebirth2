# Установщик Millennium Rebirth (версия 2).
# Скачивает игру с GitHub (приватный репозиторий) по вашему токену, подтягивает движок Godot 4.7.2 (Git LFS),
# готовит ресурсы, создаёт на рабочем столе ярлык с иконкой игры и запускает игру.
# Список версий (веток) берётся с GitHub при каждом выборе: сверху самые свежие.
# При обновлении и смене версии папка игры сама приводится к точной копии ветки: изменённые файлы
# возвращаются, лишние удаляются, без вопросов про «локальные изменения».
param([switch]$ForgetToken)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$RepoFull      = 'luchinelka-arch/Millenium-rebirth2'
$RepoUrl       = 'https://github.com/' + $RepoFull + '.git'
$GodotExeName  = 'Godot_v4.7.2-stable_win64.exe'
$DefaultBranch = 'main'
$LfsInclude    = 'Godot_v4.7.2-stable_win64.exe,game/**'
$ConfigDir     = Join-Path $env:APPDATA 'MillenniumRebirthInstaller'
$TokenFile     = Join-Path $ConfigDir 'token.dat'
$ConfigFile    = Join-Path $ConfigDir 'config.json'
$IconFileName  = 'GameIcon.ico'
$script:AuthB64 = ''
$script:ApiToken = ''

function Say {
    param([string]$Text = '', [string]$Color = 'Gray')
    Write-Host $Text -ForegroundColor $Color
}

function Stop-Installer {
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

function Test-Yes {
    param([string]$Answer)
    return ($Answer -match '^(д|y|да|yes)')
}

function Load-Config {
    if (-not (Test-Path -LiteralPath $ConfigFile)) { return $null }
    try { return (Get-Content -LiteralPath $ConfigFile -Raw | ConvertFrom-Json) } catch { return $null }
}

function Save-Config {
    param([string]$InstallDir, [string]$Branch)
    $obj = [pscustomobject]@{ InstallDir = $InstallDir; Branch = $Branch }
    $obj | ConvertTo-Json | Set-Content -LiteralPath $ConfigFile -Encoding UTF8
}

# ---------- Git ----------

function Invoke-Git {
    param([string[]]$GitArgs, [string]$WorkDir = '', [switch]$Auth, [switch]$Capture, [switch]$SkipSmudge)
    $all = @('-c', 'core.longpaths=true')
    $all += $GitArgs
    if ($Auth) {
        # токен передаётся через переменные окружения, а не через командную строку
        $env:GIT_CONFIG_COUNT = '1'
        $env:GIT_CONFIG_KEY_0 = 'http.https://github.com/.extraheader'
        $env:GIT_CONFIG_VALUE_0 = ('Authorization: Basic ' + $script:AuthB64)
    }
    if ($SkipSmudge) { $env:GIT_LFS_SKIP_SMUDGE = '1' }
    $env:GIT_TERMINAL_PROMPT = '0'
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $oldLoc = Get-Location
    $out = $null
    $code = 1
    try {
        if ($WorkDir) { Set-Location -LiteralPath $WorkDir }
        if ($Capture) { $out = & git @all 2>$null } else { & git @all | Out-Host }
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
        Set-Location -LiteralPath $oldLoc.Path
        Remove-Item Env:\GIT_CONFIG_COUNT, Env:\GIT_CONFIG_KEY_0, Env:\GIT_CONFIG_VALUE_0 -ErrorAction SilentlyContinue
        Remove-Item Env:\GIT_LFS_SKIP_SMUDGE -ErrorAction SilentlyContinue
    }
    if ($Capture) { return [pscustomobject]@{ Code = $code; Out = (($out | Out-String).Trim()) } }
    return $code
}

function Test-GitReady {
    $g = Get-Command git -ErrorAction SilentlyContinue
    if (-not $g) { return $false }
    $r = Invoke-Git -GitArgs @('lfs', 'version') -Capture
    return ($r.Code -eq 0)
}

function Ensure-Git {
    if (Test-GitReady) { return }
    Say 'Git и Git LFS не найдены. Пробую установить автоматически (Git for Windows)...' 'Yellow'
    $w = Get-Command winget -ErrorAction SilentlyContinue
    if ($w) {
        & winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements | Out-Host
        foreach ($p in @(($env:ProgramFiles + '\Git\cmd'), (${env:ProgramFiles(x86)} + '\Git\cmd'))) {
            if ((Test-Path -LiteralPath $p) -and ($env:Path -notlike ('*' + $p + '*'))) { $env:Path = $env:Path + ';' + $p }
        }
        if (Test-GitReady) { Say 'Git установлен.' 'Green'; return }
    }
    Stop-Installer ("Не получилось установить Git автоматически.`n" +
        "Скачайте Git for Windows с https://git-scm.com/download/win (галочку Git LFS не снимайте),`n" +
        "установите и запустите установщик ещё раз.")
}

# ---------- Токен GitHub ----------

function Read-SavedToken {
    if (-not (Test-Path -LiteralPath $TokenFile)) { return $null }
    try {
        $sec = (Get-Content -LiteralPath $TokenFile -Raw).Trim() | ConvertTo-SecureString
        return (ConvertFrom-Secure $sec)
    } catch { return $null }
}

function ConvertFrom-Secure {
    param([System.Security.SecureString]$Secure)
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

function Save-Token {
    param([string]$Token)
    $sec = ConvertTo-SecureString $Token -AsPlainText -Force
    ($sec | ConvertFrom-SecureString) | Set-Content -LiteralPath $TokenFile -Encoding ASCII
}

function Get-ApiHeaders {
    param([string]$Token)
    return @{ Authorization = ('Bearer ' + $Token); 'User-Agent' = 'MillenniumRebirthInstaller'; Accept = 'application/vnd.github+json' }
}

function Get-HttpStatus {
    param([string]$Url, [string]$Token)
    try {
        Invoke-RestMethod -Uri $Url -Headers (Get-ApiHeaders $Token) -Method Get | Out-Null
        return 200
    } catch {
        if ($_.Exception.Response) { return [int]$_.Exception.Response.StatusCode }
        return 0
    }
}

# 'ok' / 'badtoken' / 'norepo' / 'net'
function Test-Repo {
    param([string]$Token)
    $c = Get-HttpStatus ('https://api.github.com/repos/' + $RepoFull) $Token
    if ($c -eq 200) { return 'ok' }
    if ($c -eq 401) { return 'badtoken' }
    if ($c -eq 403 -or $c -eq 404) { return 'norepo' }
    return 'net'
}

# 'ok' / 'nobranch' / 'net'
function Test-Branch {
    param([string]$Token, [string]$Branch)
    $enc = (($Branch -split '/') | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    $c = Get-HttpStatus ('https://api.github.com/repos/' + $RepoFull + '/branches/' + $enc) $Token
    if ($c -eq 200) { return 'ok' }
    if ($c -eq 404) { return 'nobranch' }
    return 'net'
}

function Set-Auth {
    param([string]$Token)
    $script:ApiToken = $Token
    $script:AuthB64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('x-access-token:' + $Token))
}

function Get-Token {
    $token = Read-SavedToken
    if ($token) {
        $st = Test-Repo $token
        if ($st -eq 'ok') { Set-Auth $token; return $token }
        if ($st -eq 'net') { Stop-Installer 'Нет связи с GitHub. Проверьте интернет и запустите установщик ещё раз.' }
        Say 'Сохранённый токен больше не подходит (истёк или отозван). Нужен новый.' 'Yellow'
        Remove-Item -LiteralPath $TokenFile -Force -ErrorAction SilentlyContinue
    }
    Say ''
    Say 'Для доступа к приватному репозиторию нужен токен GitHub (один раз, дальше он запомнится).' 'Cyan'
    Say '  1. Откройте https://github.com/settings/personal-access-tokens/new'
    Say '  2. Repository access -> Only select repositories -> Millenium-rebirth2'
    Say '  3. Permissions -> Repository permissions -> Contents: Read-only'
    Say '  4. Нажмите Generate token и скопируйте токен (начинается с github_pat_)'
    Say 'Токен хранится только на этом компьютере в зашифрованном виде (привязан к вашей учётной записи Windows).'
    Say ''
    for ($i = 1; $i -le 3; $i++) {
        $sec = Read-Host 'Вставьте токен (символы не отображаются) и нажмите Enter' -AsSecureString
        $token = (ConvertFrom-Secure $sec).Trim()
        if (-not $token) { continue }
        $st = Test-Repo $token
        if ($st -eq 'ok') { Save-Token $token; Set-Auth $token; Say 'Токен принят и сохранён.' 'Green'; return $token }
        if ($st -eq 'net') { Stop-Installer 'Нет связи с GitHub. Проверьте интернет и запустите установщик ещё раз.' }
        if ($st -eq 'badtoken') { Say 'GitHub не принял этот токен. Проверьте, что скопировали его целиком.' 'Yellow' }
        else { Say 'Токен верный, но у него нет доступа к репозиторию Millenium-rebirth2. Выберите этот репозиторий и право Contents: Read-only.' 'Yellow' }
    }
    Stop-Installer 'Не удалось подключиться к GitHub: токен не подошёл три раза.'
}

# ---------- Список веток: самые свежие сверху ----------

function ConvertTo-LocalDate {
    param($Value)
    try {
        if ($Value -is [datetime]) { return $Value.ToLocalTime() }
        return [DateTimeOffset]::Parse([string]$Value, [Globalization.CultureInfo]::InvariantCulture).LocalDateTime
    } catch {
        return [datetime]::MinValue
    }
}

# Один запрос GraphQL: все ветки сразу с датой и описанием последнего изменения.
function Get-BranchesGraphQL {
    param([string]$Token)
    $h = Get-ApiHeaders $Token
    $owner, $name = $RepoFull.Split('/')
    $q = 'query($o:String!,$n:String!,$c:String){repository(owner:$o,name:$n){refs(refPrefix:"refs/heads/",first:100,after:$c){pageInfo{hasNextPage endCursor} nodes{name target{... on Commit{committedDate messageHeadline}}}}}}'
    $result = New-Object System.Collections.Generic.List[object]
    $cursor = $null
    for ($page = 1; $page -le 10; $page++) {
        $body = @{ query = $q; variables = @{ o = $owner; n = $name; c = $cursor } } | ConvertTo-Json -Depth 6 -Compress
        $resp = Invoke-RestMethod -Uri 'https://api.github.com/graphql' -Headers $h -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json; charset=utf-8'
        if ($resp.errors) { throw ('GraphQL: ' + (($resp.errors | ForEach-Object { $_.message }) -join '; ')) }
        $refs = $resp.data.repository.refs
        $nodes = $refs.nodes
        foreach ($n in $nodes) {
            if (-not $n) { continue }
            $result.Add([pscustomobject]@{
                Name    = [string]$n.name
                Date    = (ConvertTo-LocalDate $n.target.committedDate)
                Message = ([string]$n.target.messageHeadline).Trim()
            })
        }
        if (-not $refs.pageInfo.hasNextPage) { break }
        $cursor = [string]$refs.pageInfo.endCursor
    }
    return $result
}

# Запасной путь через REST. Ответ сначала кладётся в переменную: в Windows PowerShell 5.1
# массив из Invoke-RestMethod иначе приходит одним объектом, и все ветки сливаются в одну строку.
function Get-BranchesRest {
    param([string]$Token)
    $h = Get-ApiHeaders $Token
    $found = New-Object System.Collections.Generic.List[object]
    for ($page = 1; $page -le 5; $page++) {
        $url = 'https://api.github.com/repos/' + $RepoFull + '/branches?per_page=100&page=' + $page
        $resp = Invoke-RestMethod -Uri $url -Headers $h -Method Get
        $cnt = 0
        foreach ($b in $resp) { if ($b -and $b.name) { $found.Add($b); $cnt++ } }
        if ($cnt -lt 100) { break }
    }
    $result = New-Object System.Collections.Generic.List[object]
    $i = 0
    foreach ($b in $found) {
        $i++
        Write-Host ("`r  Проверяю ветки: " + $i + ' из ' + $found.Count + '   ') -NoNewline -ForegroundColor DarkGray
        $date = [datetime]::MinValue
        $msg = ''
        try {
            $c = Invoke-RestMethod -Uri ('https://api.github.com/repos/' + $RepoFull + '/commits/' + $b.commit.sha) -Headers $h -Method Get
            $date = ConvertTo-LocalDate $c.commit.committer.date
            $msg = ([string]$c.commit.message -split "`n")[0].Trim()
        } catch {}
        $result.Add([pscustomobject]@{ Name = [string]$b.name; Date = $date; Message = $msg })
    }
    Write-Host ''
    return $result
}

function Get-RemoteBranches {
    param([string]$Token)
    $list = $null
    try { $list = Get-BranchesGraphQL $Token } catch { $list = $null }
    if (-not $list -or $list.Count -eq 0) { $list = Get-BranchesRest $Token }
    $sorted = $list | Sort-Object -Property @{ Expression = { $_.Date }; Descending = $true }, @{ Expression = { $_.Name }; Descending = $false }
    return ,@($sorted)
}

function Select-Branch {
    param([string]$Current)
    $wantName = $DefaultBranch
    if ($Current) { $wantName = $Current }

    Say ''
    Say 'Загружаю актуальный список версий (веток) с GitHub...' 'Cyan'
    $list = @()
    try { $list = Get-RemoteBranches $script:ApiToken } catch {
        Say ('Не удалось получить список веток: ' + $_.Exception.Message) 'Yellow'
    }
    if ($list.Count -eq 0) {
        return (Ask 'Название ветки' $wantName)
    }

    Say ''
    Say 'Доступные версии игры (сверху самые свежие):' 'Cyan'
    $defIndex = 1
    for ($i = 0; $i -lt $list.Count; $i++) {
        $it = $list[$i]
        if ($it.Name -eq $wantName) { $defIndex = $i + 1 }
        $when = 'дата неизвестна'
        if ($it.Date -ne [datetime]::MinValue) { $when = $it.Date.ToString('dd.MM.yyyy HH:mm') }
        $note = ''
        if ($it.Name -eq $DefaultBranch) { $note = '  [основная]' }
        if ($Current -and ($it.Name -eq $Current)) { $note = $note + '  <-- сейчас установлена' }
        $msg = [string]$it.Message
        if ($msg.Length -gt 50) { $msg = $msg.Substring(0, 47) + '...' }
        Say (('{0,3}) ' -f ($i + 1)) + $it.Name + $note) 'White'
        Say ('       ' + $when + '   ' + $msg) 'DarkGray'
    }
    Say ''
    for ($try = 1; $try -le 3; $try++) {
        $c = Ask 'Номер версии (или название ветки)' ([string]$defIndex)
        if ($c -match '^\d+$') {
            $num = [int]$c
            if ($num -ge 1 -and $num -le $list.Count) { return $list[$num - 1].Name }
            Say ('Такого номера нет. Введите число от 1 до ' + $list.Count + '.') 'Yellow'
            continue
        }
        $hit = @($list | Where-Object { $_.Name -eq $c })
        if ($hit.Count -eq 0) { $hit = @($list | Where-Object { $_.Name -ieq $c }) }
        if ($hit.Count -ge 1) { return $hit[0].Name }
        Say ('Ветки «' + $c + '» нет в списке. Введите номер из списка или точное название.') 'Yellow'
    }
    return $wantName
}

# ---------- Установка ----------

# Приводит папку игры к точной копии выбранной ветки на GitHub — без вопросов.
# Изменённые файлы (следы патчей, правки движка при импорте, другие концы строк) возвращаются как в репозитории,
# лишние файлы (остались от старых версий, веток и патчей) удаляются. Кэш движка (.godot) и сохранения не трогаются.
function Sync-Repo {
    param([string]$Dir, [string]$Branch)
    Stop-RunningGame $Dir
    # если прошлый запуск оборвался, git оставляет файл-замок и дальше отказывается работать
    $lock = Join-Path $Dir '.git\index.lock'
    if (Test-Path -LiteralPath $lock) { Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue }
    # прервать незавершённые операции, если они остались
    foreach ($a in @(@('merge', '--abort'), @('rebase', '--abort'), @('cherry-pick', '--abort'))) {
        Invoke-Git -GitArgs $a -WorkDir $Dir -Capture | Out-Null
    }

    Invoke-Git -GitArgs @('lfs', 'install') -Capture | Out-Null
    Invoke-Git -GitArgs @('remote', 'set-url', 'origin', $RepoUrl) -WorkDir $Dir -Capture | Out-Null
    # одинаковые настройки на всех компьютерах, чтобы не появлялись «изменения» на ровном месте
    foreach ($kv in @(@('core.longpaths', 'true'), @('core.autocrlf', 'false'), @('core.filemode', 'false'), @('advice.detachedHead', 'false'))) {
        Invoke-Git -GitArgs @('config', $kv[0], $kv[1]) -WorkDir $Dir -Capture | Out-Null
    }

    Say 'Получаю обновления с GitHub...' 'Cyan'
    $code = Invoke-Git -GitArgs @('fetch', '--prune', '--force', 'origin', '+refs/heads/*:refs/remotes/origin/*') -WorkDir $Dir -Auth -SkipSmudge
    if ($code -ne 0) { Stop-Installer 'Не удалось получить данные с GitHub. Проверьте интернет и запустите установщик ещё раз.' }
    $chk = Invoke-Git -GitArgs @('rev-parse', '--verify', '--quiet', ('refs/remotes/origin/' + $Branch)) -WorkDir $Dir -Capture
    if ($chk.Code -ne 0) { Stop-Installer ('Ветка ' + $Branch + ' не найдена на GitHub. Выберите в меню «Сменить версию».') }

    $st = Invoke-Git -GitArgs @('status', '--porcelain') -WorkDir $Dir -Capture
    if ($st.Out) {
        $n = @($st.Out -split "`n").Count
        Say ('Навожу порядок в папке игры: файлов с отличиями от GitHub — ' + $n + '. Они будут заменены или удалены.') 'DarkGray'
    }

    Say ('Устанавливаю версию «' + $Branch + '»...') 'Cyan'
    # переключиться на ветку и сделать её точной копией GitHub (локальные правки отбрасываются)
    $code = Invoke-Git -GitArgs @('checkout', '--force', '-B', $Branch, ('origin/' + $Branch)) -WorkDir $Dir -SkipSmudge
    if ($code -ne 0) { Stop-Installer ('Не удалось переключиться на ветку ' + $Branch + '.') }
    Invoke-Git -GitArgs @('branch', ('--set-upstream-to=origin/' + $Branch), $Branch) -WorkDir $Dir -Capture | Out-Null
    $code = Invoke-Git -GitArgs @('reset', '--hard', ('origin/' + $Branch)) -WorkDir $Dir -SkipSmudge
    if ($code -ne 0) { Stop-Installer 'Не удалось обновить файлы игры.' }

    # удалить лишние файлы, которых нет в этой версии (кэш движка .godot из .gitignore остаётся — так быстрее)
    Say 'Удаляю лишние файлы от прошлых версий...' 'Cyan'
    Invoke-Git -GitArgs @('clean', '-ffdq') -WorkDir $Dir | Out-Null
    # старые резервные копии патчей больше не подходят к новой версии
    $pb = Join-Path $Dir '_patch_backups'
    if (Test-Path -LiteralPath $pb) { Remove-Item -LiteralPath $pb -Recurse -Force -ErrorAction SilentlyContinue }
    # отложенные прошлыми версиями установщика изменения (git stash) больше не нужны
    Invoke-Git -GitArgs @('stash', 'clear') -WorkDir $Dir -Capture | Out-Null

    Say 'Загружаю большие файлы (движок и графика)...' 'Cyan'
    if ((Invoke-Git -GitArgs @('lfs', 'pull', '--include', $LfsInclude) -WorkDir $Dir -Auth) -ne 0) { Stop-Installer 'Не удалось загрузить большие файлы (Git LFS).' }
    Invoke-Git -GitArgs @('lfs', 'prune') -WorkDir $Dir -Capture | Out-Null
}

# Если игра открыта, файлы движка заняты и обновление не пройдёт — закрываем её сами.
function Stop-RunningGame {
    param([string]$Dir)
    try {
        $full = [IO.Path]::GetFullPath($Dir).TrimEnd('\') + '\'
        $procs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -like 'Godot*' -and $_.Path -and $_.Path.StartsWith($full, [StringComparison]::OrdinalIgnoreCase) })
        if ($procs.Count -gt 0) {
            Say 'Игра сейчас запущена — закрываю её, чтобы обновить файлы...' 'Yellow'
            $procs | Stop-Process -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
        }
    } catch {}
}

function Test-Engine {
    param([string]$Dir)
    $exe = Join-Path $Dir $GodotExeName
    if (-not (Test-Path -LiteralPath $exe)) { return $false }
    return ((Get-Item -LiteralPath $exe).Length -gt 20MB)
}

function Import-Project {
    param([string]$Dir)
    $exe = Join-Path $Dir $GodotExeName
    $game = Join-Path $Dir 'game'
    Say 'Готовлю ресурсы игры (в первый раз 1-3 минуты, окно может не появляться)...' 'Cyan'
    try {
        $argLine = '--headless --editor --path "' + $game + '" --quit'
        $p = Start-Process -FilePath $exe -ArgumentList $argLine -WorkingDirectory $Dir -Wait -PassThru -WindowStyle Hidden
        if ($p.ExitCode -ne 0) { Say ('Подготовка завершилась с кодом ' + $p.ExitCode + '. Игра обычно всё равно запускается.') 'Yellow' }
    } catch {
        Say ('Не удалось выполнить подготовку: ' + $_.Exception.Message) 'Yellow'
    }
}

# Иконка берётся из репозитория (если она там есть), иначе из папки установщика.
# Копия хранится в папке установщика в AppData: переключение веток её не удалит.
function Install-IconFile {
    param([string]$Dir)
    $src = $null
    $inRepo = Join-Path $Dir $IconFileName
    if ((Test-Path -LiteralPath $inRepo) -and ((Get-Item -LiteralPath $inRepo).Length -gt 1KB)) { $src = $inRepo }
    if (-not $src) {
        $bundled = Join-Path $PSScriptRoot $IconFileName
        if ((Test-Path -LiteralPath $bundled) -and ((Get-Item -LiteralPath $bundled).Length -gt 1KB)) { $src = $bundled }
    }
    if (-not $src) { return $null }
    $dst = Join-Path $ConfigDir $IconFileName
    Copy-Item -LiteralPath $src -Destination $dst -Force
    return $dst
}

function New-Shortcut {
    param([string]$Dir)
    try {
        $exePath = Join-Path $Dir $GodotExeName
        $iconPath = Install-IconFile $Dir
        $desktop = [Environment]::GetFolderPath('Desktop')
        $lnkPath = Join-Path $desktop 'Millennium Rebirth.lnk'
        $ws = New-Object -ComObject WScript.Shell
        $lnk = $ws.CreateShortcut($lnkPath)
        $lnk.TargetPath = $exePath
        $lnk.Arguments = '--path "' + (Join-Path $Dir 'game') + '"'
        $lnk.WorkingDirectory = $Dir
        $lnk.Description = 'Millennium Rebirth'
        if ($iconPath) { $lnk.IconLocation = ($iconPath + ',0') } else { $lnk.IconLocation = ($exePath + ',0') }
        $lnk.Save()
        if ($iconPath) {
            Say 'Ярлык «Millennium Rebirth» создан на рабочем столе, иконка игры установлена.' 'Green'
        } else {
            Say 'Ярлык создан, но файл иконки GameIcon.ico не найден: у ярлыка значок Godot.' 'Yellow'
        }
        try { & (Join-Path $env:windir 'System32\ie4uinit.exe') -show } catch {}
        Say 'Если значок на рабочем столе ещё старый, нажмите F5 на рабочем столе.' 'DarkGray'
    } catch {
        Say ('Ярлык создать не удалось: ' + $_.Exception.Message) 'Yellow'
    }
}

function Start-Game {
    param([string]$Dir)
    $exe = Join-Path $Dir $GodotExeName
    if (-not (Test-Engine $Dir)) { Stop-Installer 'Движок Godot не найден или не докачан. Выберите в меню «Обновить игру».' }
    Start-Process -FilePath $exe -ArgumentList ('--path "' + (Join-Path $Dir 'game') + '"') -WorkingDirectory $Dir
}

function Install-Fresh {
    $defaultDir = Join-Path $env:USERPROFILE 'Games\Millennium Rebirth'
    Say ''
    Say 'Куда установить игру? Нажмите Enter, чтобы выбрать папку по умолчанию.'
    $dir = Ask 'Папка установки' $defaultDir
    $existing = $false
    if (Test-Path -LiteralPath $dir) {
        $cnt = (Get-ChildItem -LiteralPath $dir -Force | Measure-Object).Count
        if ($cnt -gt 0) {
            if (Test-Path -LiteralPath (Join-Path $dir '.git')) {
                # в папке уже есть копия игры (например, после переустановки Windows) — просто приведём её в порядок
                Say 'В этой папке уже есть игра — обновлю её, скачивать заново не придётся.' 'Green'
                $existing = $true
            } else {
                Stop-Installer ('Папка ' + $dir + ' уже существует и в ней чужие файлы. Выберите другую или пустую папку.')
            }
        }
    }
    $token = Get-Token
    $branch = Select-Branch ''
    $b = Test-Branch $token $branch
    if ($b -eq 'nobranch') { Stop-Installer ('Ветка ' + $branch + ' не найдена в репозитории.') }
    if ($b -eq 'net') { Stop-Installer 'Нет связи с GitHub. Проверьте интернет.' }

    if ($existing) {
        Sync-Repo $dir $branch
    } else {
        Say ''
        Say ('Скачиваю версию «' + $branch + '» (может занять несколько минут)...') 'Cyan'
        Invoke-Git -GitArgs @('lfs', 'install') -Capture | Out-Null
        $cloneArgs = @('clone', '-c', 'core.autocrlf=false', '-c', 'core.longpaths=true', '-c', 'core.filemode=false',
                       '--branch', $branch, $RepoUrl, $dir)
        $code = Invoke-Git -GitArgs $cloneArgs -Auth -SkipSmudge
        if ($code -ne 0) { Stop-Installer 'Не удалось скачать проект с GitHub.' }
        Say 'Загружаю большие файлы: движок Godot и графику...' 'Cyan'
        if ((Invoke-Git -GitArgs @('lfs', 'pull', '--include', $LfsInclude) -WorkDir $dir -Auth) -ne 0) { Stop-Installer 'Не удалось загрузить большие файлы (Git LFS).' }
    }
    if (-not (Test-Engine $dir)) { Stop-Installer ('Файл ' + $GodotExeName + ' не докачался. Запустите установщик ещё раз и выберите «Обновить игру».') }

    Save-Config $dir $branch
    Import-Project $dir
    New-Shortcut $dir
    Say ''
    Say 'Установка завершена.' 'Green'
    if (Test-Yes (Ask 'Запустить игру сейчас? (д/н)' 'д')) { Start-Game $dir }
}

function Show-InstalledMenu {
    param($Cfg)
    $dir = $Cfg.InstallDir
    $branch = [string]$Cfg.Branch
    if (-not $branch) { $branch = $DefaultBranch }
    Say ''
    Say ('Игра уже установлена: ' + $dir) 'Green'
    Say ('Ветка: ' + $branch)
    Say ''
    Say '  1 - Обновить игру'
    Say '  2 - Играть'
    Say '  3 - Сменить версию (список веток с GitHub, сверху самые свежие)'
    Say '  4 - Обновить ярлык и иконку на рабочем столе'
    Say '  5 - Забыть сохранённый токен'
    Say '  0 - Выход'
    $c = Ask 'Ваш выбор' '2'
    if ($c -eq '1') {
        $token = Get-Token
        Sync-Repo $dir $branch
        Save-Config $dir $branch
        if (-not (Test-Engine $dir)) { Stop-Installer 'Движок Godot не докачался.' }
        Import-Project $dir
        New-Shortcut $dir
        Say 'Игра обновлена.' 'Green'
        if (Test-Yes (Ask 'Запустить игру? (д/н)' 'д')) { Start-Game $dir }
    } elseif ($c -eq '2') {
        Start-Game $dir
    } elseif ($c -eq '3') {
        $token = Get-Token
        $new = Select-Branch $branch
        $b = Test-Branch $token $new
        if ($b -eq 'nobranch') { Stop-Installer ('Ветка ' + $new + ' не найдена в репозитории.') }
        if ($b -eq 'net') { Stop-Installer 'Нет связи с GitHub.' }
        Sync-Repo $dir $new
        Save-Config $dir $new
        Import-Project $dir
        New-Shortcut $dir
        Say ('Теперь установлена ветка ' + $new + '.') 'Green'
        if (Test-Yes (Ask 'Запустить игру? (д/н)' 'д')) { Start-Game $dir }
    } elseif ($c -eq '4') {
        New-Shortcut $dir
    } elseif ($c -eq '5') {
        Remove-Item -LiteralPath $TokenFile -Force -ErrorAction SilentlyContinue
        Say 'Сохранённый токен удалён. В следующий раз установщик попросит новый.' 'Green'
    }
}

function Main {
    New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
    Say '============================================' 'Cyan'
    Say '   Millennium Rebirth - установка и обновление' 'Cyan'
    Say '============================================' 'Cyan'
    if ($ForgetToken) {
        Remove-Item -LiteralPath $TokenFile -Force -ErrorAction SilentlyContinue
        Say 'Сохранённый токен удалён.' 'Green'
    }
    Ensure-Git
    $cfg = Load-Config
    if ($cfg -and $cfg.InstallDir -and (Test-Path -LiteralPath (Join-Path $cfg.InstallDir '.git'))) {
        Show-InstalledMenu $cfg
    } else {
        Install-Fresh
    }
    Say ''
    Read-Host 'Готово. Нажмите Enter, чтобы закрыть окно' | Out-Null
}

try { Main } catch {
    Say ''
    Say ('Непредвиденная ошибка: ' + $_.Exception.Message) 'Red'
    Read-Host 'Нажмите Enter, чтобы закрыть окно' | Out-Null
    exit 1
}
