# Runs the Godot ledger_core tests headless. Set $env:GODOT to use a different Godot 4 console exe.
# Prints only failures and the summary (saves agent context); -All also prints every PASS line.
param([switch]$All)
$godot = $env:GODOT
if (-not $godot) {
    $godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
}
$project = Join-Path $PSScriptRoot "godot"

# Fingerprint of the real save (the log, its .torn/.tmp siblings and the lock),
# taken before and after the run: a test run must leave it byte-for-byte alone.
$saveDir = Join-Path $env:APPDATA "Godot\app_userdata\LEDGER"
function Get-SaveFingerprint {
    if (-not (Test-Path -LiteralPath $saveDir)) { return "no save folder" }
    # Top level only (test temp folders live below it and change on every run),
    # plus whatever is inside a lock folder.
    $items = @(Get-ChildItem -LiteralPath $saveDir -Filter "ledger.ndjson*" -Force -ErrorAction Stop)
    $items += @($items | Where-Object PSIsContainer | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Recurse -Force })
    if ($items.Count -eq 0) { return "no save files" }
    ($items | Sort-Object FullName | ForEach-Object {
        $hash = if ($_.PSIsContainer) { "<dir>" } else { (Get-FileHash -LiteralPath $_.FullName -Algorithm MD5).Hash }
        "$($_.FullName.Substring($saveDir.Length + 1)) $hash"
    }) -join "`n"
}
$before = Get-SaveFingerprint

# Import once so class_name scripts are registered before --script runs.
& $godot --headless --path $project --import 2>&1 | Out-Null
# --ledger-test points the LedgerService autoload at a temp save, never the real one.
$output = & $godot --headless --path $project --script res://tests/run_tests.gd -- --ledger-test 2>&1
$code = $LASTEXITCODE
foreach ($line in $output) {
    $text = "$line"
    if ($All -or -not ($text.StartsWith("PASS  ") -or $text.StartsWith("Godot Engine v") -or $text.Trim() -eq "")) {
        Write-Host $text
    }
}

$after = Get-SaveFingerprint
if ($after -ne $before) {
    Write-Host "FAIL  the real save in $saveDir changed during the test run"
    Write-Host "      before:`n$before`n      after:`n$after"
    exit 3
}
Write-Host "real save untouched: $($before -replace "`n", '; ')"
exit $code
