@echo off
setlocal
rem Creates the "Millennium Rebirth" shortcut with the game icon on your Desktop.
rem Put this file in the repository root (next to RUN_GAME_GODOT_4_7_2.bat) and double-click it.
set "ROOT=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%CREATE_DESKTOP_SHORTCUT.ps1" -Root "%ROOT%"
if errorlevel 1 (
  echo Could not create the shortcut.
  pause
  exit /b 1
)
echo.
echo Done. Look for "Millennium Rebirth" on your Desktop.
echo If the old icon is still shown, press F5 on the Desktop or restart Explorer.
pause
