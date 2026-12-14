@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Temp\gemmine-godot-4.5.1\Godot_v4.5.1-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=godot"
if not exist "%~dp0.godot\imported" "%GODOT%" --headless --path "%~dp0." --import
"%GODOT%" --path "%~dp0."
