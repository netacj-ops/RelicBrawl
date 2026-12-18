# Every check before a hand-back or a merge (overhaul Stream 0): the full GUT suite with its test-count guard, then
# then the hitbox-on-art gate (needs Python with numpy and Pillow). Exits nonzero on the first failure. Usage: .\run_checks.ps1
& "$PSScriptRoot\run_tests.ps1"
if ($LASTEXITCODE -ne 0) { Write-Host "run_checks: the tests failed."; exit 1 }
python "$PSScriptRoot\tools\art\model3d\hitfit.py" --check
if ($LASTEXITCODE -ne 0) { Write-Host "run_checks: a hitbox sits off the drawing (hitfit.py --check above)."; exit 1 }
Write-Host "run_checks: all green."
exit 0
