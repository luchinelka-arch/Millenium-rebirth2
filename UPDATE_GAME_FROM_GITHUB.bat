: <<'WINDOWS'
@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0" || exit /b 1
set "GB="
for /f "delims=" %%G in ('where git.exe 2^>nul') do if not defined GB if exist "%%~dpG..\bin\bash.exe" set "GB=%%~dpG..\bin\bash.exe"
if not defined GB if exist "%ProgramFiles%\Git\bin\bash.exe" set "GB=%ProgramFiles%\Git\bin\bash.exe"
if not defined GB goto missing
rem Strip CR from the shell section even when Git checks this file out as CRLF.
(
  "%GB%" -c "source <(tr -d '\r' < \"$1\")" updater "%~f0"
  if errorlevel 1 goto failed
  exit /b 0
)
:missing
echo Не найден Git for Windows. Установите Git for Windows с Git LFS.
:failed
pause
exit /b 1
WINDOWS
set -eu
update_game() {
  local url=https://github.com/luchinelka-arch/Millenium-rebirth2.git
  local root branch origin changes target launcher head expected separate=no answer
  root=$(pwd -P)
  if [[ ! -f game/project.godot || ! -f RUN_GAME_GODOT_4_7_2.bat ]]; then
    echo 'Положите этот файл в основную папку игры, рядом с RUN_GAME_GODOT_4_7_2.bat.' >&2; return 1
  fi
  git lfs version >/dev/null || { echo 'Для загрузки игры нужен Git LFS.' >&2; return 1; }
  target=$root
  if [[ -e .git ]]; then
    branch=$(git branch --show-current) || return 1
    origin=$(git config --get remote.origin.url) || origin=''
    case "${origin%.git}" in https://github.com/luchinelka-arch/Millenium-rebirth2|git@github.com:luchinelka-arch/Millenium-rebirth2) url=$origin;; *) separate=yes;; esac
    changes=$(GIT_OPTIONAL_LOCKS=0 git status --porcelain=v1 --untracked-files=normal) || return 1
    if [[ -n $changes || $branch != main ]]; then separate=yes; fi
  else
    separate=yes
  fi
  if [[ $separate == no ]]; then
    git fetch --no-tags origin refs/heads/main || return 1
    expected=$(git rev-parse FETCH_HEAD) || return 1
    if ! git merge-base --is-ancestor HEAD "$expected"; then separate=yes; fi
  fi
  if [[ $separate == yes ]]; then
    target=$(mktemp -d "$(dirname "$root")/Millenium-main-XXXXXX") || { echo 'Не удалось создать папку рядом с игрой.' >&2; return 1; }
    printf 'Скачиваю основную версию в новую папку: %s\n' "$target"
    GIT_LFS_SKIP_SMUDGE=1 git clone --single-branch --branch main -- "$url" "$target" || return 1
    expected=$(git -C "$target" rev-parse origin/main) || return 1
  else
    git merge --ff-only --no-overwrite-ignore "$expected" || return 1
  fi
  git -C "$target" lfs pull origin || return 1
  head=$(git -C "$target" rev-parse HEAD) || return 1
  launcher=RUN_GAME_GODOT_4_7_2.bat
  [[ $head == "$expected" && -s $target/$launcher && -s $target/game/project.godot ]] || { echo 'Файлы игры не прошли проверку.' >&2; return 1; }
  local engine="$target/Godot_v4.7.2-stable_win64.exe"
  [[ -f $engine && $(wc -c < "$engine") -gt 1000000 ]] || { echo 'Движок не загружен полностью. Проверьте доступ к Git LFS.' >&2; return 1; }
  if [[ $separate == yes ]]; then echo 'Игра обновлена в отдельной папке. Ваша прежняя копия сохранена.'; else echo 'Игра обновлена до актуального main.'; fi
  printf 'Папка для запуска: '; cygpath -aw "$target"
  printf 'Запустить игру сейчас? [Y/N] '
  read -r answer || answer=N
  case "$answer" in [YyДд]*) cd "$target" && MSYS2_ARG_CONV_EXCL='*' cmd.exe /d /c "$launcher";; *) return 0;; esac
}
update_game
