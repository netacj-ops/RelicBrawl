# Every check before a hand-back or a merge (overhaul Stream 0): the full GUT suite with its test-count guard, then
# the art gate once stream 3 adds it. Exits nonzero on the first failure. Usage: .\run_checks.ps1
& "$PSScriptRoot\run_tests.ps1"
if ($LASTEXITCODE -ne 0) { Write-Host "run_checks: the tests failed."; exit 1 }
# Stream 3 adds the hitbox-on-art gate here: python tools/art/model3d/hitfit.py --check
Write-Host "run_checks: all green."
exit 0
