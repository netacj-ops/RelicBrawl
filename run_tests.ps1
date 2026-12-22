# Runs every GUT test headless. Usage: .\run_tests.ps1   (or .\run_tests.ps1 -gdir=res://tests/core)
# A full run (no arguments) also fails when fewer tests ran than $MinTests: a test file that stops loading cannot pass
# silently. Raise $MinTests when tests are added; never lower it to make a run pass.
$MinTests = 1541
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path $PSScriptRoot --import | Out-Null
& $godot --headless --path $PSScriptRoot -s res://addons/gut/gut_cmdln.gd @args 2>&1 | Tee-Object -Variable lines
$code = $LASTEXITCODE
if ($args.Count -eq 0) {
	$m = ($lines | Out-String) | Select-String -Pattern "(?m)^Tests\s+(\d+)"
	$ran = if ($m) { [int]$m.Matches[0].Groups[1].Value } else { 0 }
	if ($ran -lt $MinTests) {
		Write-Host "Only $ran tests ran; at least $MinTests are expected."
		exit 1
	}
}
exit $code
