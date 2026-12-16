# Checks that run_tests.ps1 reports failure when no real, complete test result exists.
# Each case runs the runner in a child process against a fake Godot (a .cmd file)
# with a scratch APPDATA, so real Godot is not started and the real save is never opened.
# A case passes only if the child's own exit code is what we expect AND the runner
# printed the matching "RUNNER FAIL:" reason (or none, for the good cases).
# Prints one line per case and exits 1 if any case is wrong.
$runner = Join-Path $PSScriptRoot "..\..\run_tests.ps1"
$wrong = 0
$match = [regex]::Match((Get-Content -LiteralPath $runner -Raw), '\$minPassed\s*=\s*(\d+)')
if ($match.Success) {
    $baseline = [int]$match.Groups[1].Value
} else {
    # Still run every case (against 89) so the output shows what the runner does.
    $wrong++
    $baseline = 89
    Write-Host "FAIL  runner self-check: run_tests.ps1 has no `$minPassed baseline"
}
$scratch = Join-Path ([IO.Path]::GetTempPath()) ("ledger_runner_selfcheck_" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force (Join-Path $scratch "appdata") | Out-Null

function New-FakeGodot([string]$name, [string[]]$body) {
    $file = Join-Path $scratch "$name.cmd"
    Set-Content -LiteralPath $file -Encoding ascii -Value (@("@echo off") + $body)
    return $file
}
# A fake that succeeds at --import, then prints $lines and exits with $code.
function New-FakeRun([string]$name, [string[]]$lines, [int]$code) {
    $body = @('echo %* | findstr /c:"--import" >nul && exit /b 0')
    $body += @($lines | ForEach-Object { "echo $($_ -replace '>', '^>')" })
    $body += "exit /b $code"
    return New-FakeGodot $name $body
}
$ok = "RESULT: $baseline passed, 0 failed -> OK"

$cases = @(
    @{ name = "Godot missing"; reason = "Godot not found"
       godot = (Join-Path $scratch "no_such_godot.exe") },
    @{ name = "import fails"; reason = "import failed"
       godot = (New-FakeGodot "import_fails" @(
        'echo %* | findstr /c:"--import" >nul && exit /b 1',
        "echo $($ok -replace '>', '^>')",
        'exit /b 0')) },
    @{ name = "test run exits non-zero"; reason = "test run exited 1"
       godot = (New-FakeRun "run_fails" @($ok) 1) },
    @{ name = "no RESULT line"; reason = "no valid RESULT line"
       godot = (New-FakeRun "no_result" @("PASS  something") 0) },
    @{ name = "malformed RESULT line"; reason = "no valid RESULT line"
       godot = (New-FakeRun "bad_result" @("RESULT: lots passed -> OK") 0) },
    @{ name = "RESULT reports failures"; reason = "1 test\(s\) failed"
       godot = (New-FakeRun "has_failures" @("RESULT: $baseline passed, 1 failed -> FAILED") 0) },
    @{ name = "zero tests ran"; reason = "0 passed, below the baseline"
       godot = (New-FakeRun "zero_tests" @("RESULT: 0 passed, 0 failed -> OK") 0) },
    @{ name = "below baseline"; reason = "$($baseline - 1) passed, below the baseline of $baseline"
       godot = (New-FakeRun "below_baseline" @("RESULT: $($baseline - 1) passed, 0 failed -> OK") 0) },
    @{ name = "baseline result passes"; reason = $null
       godot = (New-FakeRun "good" @($ok) 0) },
    @{ name = "empty save directory created during run is unchanged"; reason = $null
       godot = (New-FakeGodot "empty_save_dir" @(
        'echo %* | findstr /c:"--import" >nul && exit /b 0',
        'echo %* | findstr /c:"--script" >nul && if not exist "%APPDATA%\Godot\app_userdata\LEDGER" mkdir "%APPDATA%\Godot\app_userdata\LEDGER"',
        "echo $($ok -replace '>', '^>')",
        'exit /b 0')) },
    @{ name = "above baseline passes"; reason = $null
       godot = (New-FakeRun "good_more" @("RESULT: $($baseline + 5) passed, 0 failed -> OK") 0) }
)

$oldGodot = $env:GODOT
$oldAppData = $env:APPDATA
$oldSkip = $env:LEDGER_SKIP_RUNNER_SELFCHECK
try {
    $env:APPDATA = Join-Path $scratch "appdata"
    $env:LEDGER_SKIP_RUNNER_SELFCHECK = "1" # the runner calls this script; don't recurse
    foreach ($case in $cases) {
        $env:GODOT = $case.godot
        $out = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $runner 2>&1 | ForEach-Object { "$_" })
        $code = $LASTEXITCODE
        $fails = @($out | Where-Object { $_ -match '^RUNNER FAIL: ' })
        if ($null -eq $case.reason) {
            $good = ($code -eq 0) -and ($fails.Count -eq 0)
            $want = "exit 0, no RUNNER FAIL line"
        } else {
            $good = ($null -ne $code) -and ($code -ne 0) -and (@($fails | Where-Object { $_ -match $case.reason }).Count -gt 0)
            $want = "non-zero exit and RUNNER FAIL matching '$($case.reason)'"
        }
        if ($good) {
            Write-Host "PASS  runner self-check: $($case.name) -> exit $code"
        } else {
            $wrong++
            Write-Host "FAIL  runner self-check: $($case.name) -> exit $code (expected $want)"
            $out | Select-Object -Last 3 | ForEach-Object { Write-Host "      $_" }
        }
    }
} finally {
    $env:GODOT = $oldGodot
    $env:APPDATA = $oldAppData
    $env:LEDGER_SKIP_RUNNER_SELFCHECK = $oldSkip
    Remove-Item -LiteralPath $scratch -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host "runner self-check: $wrong problem(s) across $($cases.Count) cases"
exit $(if ($wrong -eq 0) { 0 } else { 1 })
