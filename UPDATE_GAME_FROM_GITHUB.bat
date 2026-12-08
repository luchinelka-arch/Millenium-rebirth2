@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ================================================
echo Millennium Rebirth - безопасное обновление
echo ================================================
echo.

where git >nul 2>nul
if errorlevel 1 (
  echo ОШИБКА: Git for Windows не найден. Установите Git и повторите.
  goto failed
)

git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 (
  echo ОШИБКА: эта папка не является Git-клоном.
  echo Сначала скачайте репозиторий способом из DOWNLOAD_AND_UPDATE_GAME_RU.md.
  goto failed
)

for /f %%B in ('git branch --show-current') do set "CURRENT_BRANCH=%%B"
if not "%CURRENT_BRANCH%"=="main" (
  echo ОШИБКА: сейчас выбрана ветка "%CURRENT_BRANCH%", а не main.
  echo Переключитесь на main вручную, затем повторите обновление.
  goto failed
)

git lfs version >nul 2>nul
if errorlevel 1 (
  echo ОШИБКА: Git LFS не найден. Установите Git LFS и повторите.
  goto failed
)

set "STATUS_FILE=%TEMP%\millennium_rebirth_git_status.txt"
git status --porcelain > "%STATUS_FILE%"
for %%A in ("%STATUS_FILE%") do if %%~zA GTR 0 goto local_changes
del "%STATUS_FILE%" >nul 2>nul

echo [1/3] Инициализация Git LFS...
git lfs install
if errorlevel 1 goto failed

echo.
echo [2/3] Получение обновлений из main...
git pull --ff-only origin main
if errorlevel 1 goto failed

echo.
echo [3/3] Загрузка больших файлов Git LFS...
git lfs pull origin main
if errorlevel 1 goto failed

echo.
echo ================================================
echo ГОТОВО. Игра обновлена до актуального main.
echo Запуск: RUN_GAME_GODOT_4_7_2.bat
echo ================================================
pause
exit /b 0

:local_changes
del "%STATUS_FILE%" >nul 2>nul
echo ОСТАНОВЛЕНО: в проекте есть локальные изменения.
echo Скрипт не будет их перезаписывать.
echo Сохраните изменения отдельно или закоммитьте их, затем повторите.
goto failed

:failed
echo.
echo Обновление не завершено. Ничего принудительно не удалялось.
pause
exit /b 1
