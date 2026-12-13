# Copyright (C) 2026 Fungusfriend
# SPDX-License-Identifier: GPL-3.0-or-later

<#
.SYNOPSIS
  Runs the offline Lua tests (every tests\test_*.lua) with LuaJIT. They stub the game API, so they check logic
  only: in-game behaviour still needs TESTING.md.
#>
[CmdletBinding()]
param(
    [string]$LuaJit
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
    & $LuaJit $test.FullName $luaRoot
    if ($LASTEXITCODE -ne 0) { $failed++ }
}
if ($failed) { Write-Host "$failed test file(s) failed" }
exit $failed
