# Runs every GUT test headless. Usage: .\run_tests.ps1   (or .\run_tests.ps1 -gdir=res://tests/core)
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path $PSScriptRoot --import | Out-Null
& $godot --headless --path $PSScriptRoot -s res://addons/gut/gut_cmdln.gd @args
exit $LASTEXITCODE
