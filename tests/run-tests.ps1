# Copyright (C) 2026 Fungusfriend
# SPDX-License-Identifier: GPL-3.0-or-later

<#
.SYNOPSIS
  Runs the offline Lua tests (every tests\test_*.lua) with LuaJIT. They stub the game API, so they check logic
  only: in-game behaviour still needs TESTING.md. A test file that runs into the time limit, such as in an endless
  loop, is stopped and counts as failed. Its last line of output shows the last test that finished.
#>
[CmdletBinding()]
param(
    [string]$LuaJit,

    # Stop a test file after this long. Each takes well under a second.
    [ValidateRange(1, 3600)]
    [int]$TimeoutSeconds = 20
)
$ErrorActionPreference = 'Stop'

if (-not $LuaJit) {
    $cmd = Get-Command luajit -ErrorAction SilentlyContinue
    if ($cmd) { $LuaJit = $cmd.Source }
    else { $LuaJit = Join-Path $env:LOCALAPPDATA 'Programs\LuaJIT\bin\luajit.exe' }
}
if (-not (Test-Path -LiteralPath $LuaJit)) { throw "LuaJIT not found. Pass -LuaJit <path>." }

$repo = Split-Path -Parent $PSScriptRoot
$luaRoot = (Join-Path $repo 'Contents\mods\ItemPersonalization\42\media\lua') -replace '\\', '/'
$failed = 0
foreach ($test in Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'test_*.lua' | Sort-Object Name) {
    Write-Host "== $($test.Name)"
    # Each test file runs in its own LuaJIT process, so the stubs and globals of one don't leak into the next.
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $LuaJit
    # Unbuffered, or the output from before an endless loop would be lost.
    $start.Arguments = '-e "io.stdout:setvbuf([[no]])" "{0}" "{1}"' -f $test.FullName, $luaRoot
    $start.WorkingDirectory = (Get-Location -PSProvider FileSystem).ProviderPath
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($start)
    try {
        # Read while it runs: it would wait forever on a full pipe.
        $output = $process.StandardOutput.ReadToEndAsync()
        $errors = $process.StandardError.ReadToEndAsync()
        $finished = $process.WaitForExit($TimeoutSeconds * 1000)
        if (-not $finished) { $process.Kill() }
        $process.WaitForExit()
        foreach ($text in $output.Result, $errors.Result) {
            if ($text) { $text.TrimEnd() -split '\r?\n' }
        }
        if (-not $finished) {
            Write-Host "FAIL $($test.Name): stopped after $TimeoutSeconds s, probably in an endless loop"
        }
        if (-not $finished -or $process.ExitCode -ne 0) { $failed++ }
    } finally { $process.Dispose() }
}
if ($failed) { Write-Host "$failed test file(s) failed" }
exit $failed
