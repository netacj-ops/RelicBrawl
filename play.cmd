@echo off
rem Double-click to play Relic Brawl. It starts Godot 4.7.2 on this folder; the black window shows Godot's messages.
rem Extra words go to the game, for example:  play.cmd -- cpu=2 lives=1   (see docs\HOW_TO_TWEAK.md)
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 was not found here:
  echo %GODOT%
  echo Install it with this command, then double-click play.cmd again:  winget install GodotEngine.GodotEngine
  pause
  exit /b 1
)
rem The "." after %~dp0 keeps its last backslash from swallowing the closing quote.
"%GODOT%" --path "%~dp0." %*
rem On a failure or a crash, keep the window open so its messages can be read, and pass the code on.
if %errorlevel% neq 0 (
  pause
  exit /b %errorlevel%
)
