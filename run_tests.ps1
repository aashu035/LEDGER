# Runs the Godot ledger_core tests headless. Set $env:GODOT to use a different Godot 4 console exe.
# Prints only failures and the summary (saves agent context); -All also prints every PASS line.
# Exit 0 only if Godot ran, the import and the test run both exited 0, a valid RESULT
# line reports no failures and at least $minPassed passes. Exit 3 if the real save changed.
param([switch]$All)
# Passing tests on 2026-10-22 (89 + 4 unreadable-save tests). Raise it on purpose when tests are added; never lower it to make a run pass.
$minPassed = 125
$godot = $env:GODOT
if (-not $godot) {
    $godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
}
$project = Join-Path $PSScriptRoot "godot"

# Fingerprint of the real save (the log, its .torn/.tmp siblings and the lock),
# taken before and after the run: a test run must leave it byte-for-byte alone.
$saveDir = Join-Path $env:APPDATA "Godot\app_userdata\LEDGER"
function Get-SaveFingerprint {
    if (-not (Test-Path -LiteralPath $saveDir)) { return "no ledger save files" }
    # Top level only (test temp folders live below it and change on every run),
    # plus whatever is inside a lock folder.
    $items = @(Get-ChildItem -LiteralPath $saveDir -Filter "ledger.ndjson*" -Force -ErrorAction Stop)
    $items += @($items | Where-Object PSIsContainer | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Recurse -Force })
    if ($items.Count -eq 0) { return "no ledger save files" }
    ($items | Sort-Object FullName | ForEach-Object {
        $hash = if ($_.PSIsContainer) { "<dir>" } else { (Get-FileHash -LiteralPath $_.FullName -Algorithm MD5).Hash }
        "$($_.FullName.Substring($saveDir.Length + 1)) $hash"
    }) -join "`n"
}
$before = Get-SaveFingerprint
$failures = @()

# The runner's own checks first (fake Godot, scratch APPDATA); the self-check sets the skip flag.
if (-not $env:LEDGER_SKIP_RUNNER_SELFCHECK) {
    $selfcheck = Join-Path $project "tests\runner_selfcheck.ps1"
    $selfOut = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $selfcheck 2>&1 | ForEach-Object { "$_" })
    $selfCode = $LASTEXITCODE
    foreach ($text in $selfOut) {
        if ($All -or -not $text.StartsWith("PASS  ")) { Write-Host $text }
    }
    if ($selfCode -ne 0) { $failures += "runner self-check failed (exit $selfCode)" }
}

if ($failures.Count -eq 0 -and -not (Get-Command $godot -ErrorAction SilentlyContinue)) {
    $failures += "Godot not found at $godot"
}
if ($failures.Count -eq 0) {
    # Import once so class_name scripts are registered before --script runs.
    $importOut = @(& $godot --headless --path $project --import 2>&1 | ForEach-Object { "$_" })
    if ($LASTEXITCODE -ne 0) {
        $importOut | Select-Object -Last 10 | ForEach-Object { Write-Host $_ }
        $failures += "import failed (exit $LASTEXITCODE)"
    }
}
if ($failures.Count -eq 0) {
    # --ledger-test points the LedgerService autoload at a temp save, never the real one.
    $output = @(& $godot --headless --path $project --script res://tests/run_tests.gd -- --ledger-test 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    foreach ($text in $output) {
        if ($All -or -not ($text.StartsWith("PASS  ") -or $text.StartsWith("Godot Engine v") -or $text.Trim() -eq "")) {
            Write-Host $text
        }
    }
    if ($code -ne 0) { $failures += "test run exited $code" }
    $results = @($output | Where-Object { $_ -match '^RESULT: \d+ passed, \d+ failed -> (OK|FAILED)$' })
    if ($results.Count -ne 1) {
        $failures += "no valid RESULT line (found $($results.Count))"
    } else {
        $null = $results[0] -match '^RESULT: (\d+) passed, (\d+) failed -> (OK|FAILED)$'
        $passed = [int]$Matches[1]
        $failed = [int]$Matches[2]
        if ($failed -gt 0) { $failures += "$failed test(s) failed" }
        if ($Matches[3] -ne "OK") { $failures += "RESULT says $($Matches[3])" }
        if ($passed -lt $minPassed) { $failures += "$passed passed, below the baseline of $minPassed" }
    }
}

$after = Get-SaveFingerprint
if ($after -ne $before) {
    Write-Host "FAIL  the real save in $saveDir changed during the test run"
    Write-Host "      before:`n$before`n      after:`n$after"
    exit 3
}
Write-Host "real save untouched: $($before -replace "`n", '; ')"
foreach ($reason in $failures) { Write-Host "RUNNER FAIL: $reason" }
exit $(if ($failures.Count -eq 0) { 0 } else { 1 })
