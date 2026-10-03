# Runs the Godot ledger_core tests headless. Set $env:GODOT to use a different Godot 4 console exe.
$godot = $env:GODOT
if (-not $godot) {
    $godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
}
$project = Join-Path $PSScriptRoot "godot"

# Import once so class_name scripts are registered before --script runs.
& $godot --headless --path $project --import 2>&1 | Out-Null
# --ledger-test points the LedgerService autoload at a temp save, never the real one.
& $godot --headless --path $project --script res://tests/run_tests.gd -- --ledger-test
exit $LASTEXITCODE
