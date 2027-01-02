# Copyright (C) 2026 Fungusfriend
# SPDX-License-Identifier: GPL-3.0-or-later

<#
.SYNOPSIS
  Writes the item dump (which markings every item type takes) with a dedicated server instead of the game.

.DESCRIPTION
  Starts a dedicated server in debug mode, without Steam, in its own dev profile (PZ-Dev-Dump-NoSteam under the dev
  root), waits until the IPersServerDump mod has written the dump, and stops it. That's while the server loads its
  world, before it opens its ports. The result is <profile>\mod_storage\itempersonalization\items-<date>-<Name>.csv,
  with the date as yyyy-MM-dd. If that file exists, the script stops before it starts the server, unless -Force is given.

  It also prints how the mod's list of parts (PartList.lua) differs from what the game's OnBreak functions give, and
  which items come apart that the list leaves out.

  It dumps with the mods deployed to that profile, and doesn't deploy any itself. Deploy them with pz-tools:
    .\scripts\Deploy-PzMods.ps1 ItemPersonalization -NoSteam -CacheDir C:\Development\PZ-Dev-Dump-NoSteam

  Needs pz-tools, and the dedicated server installed from Steam.

.EXAMPLE
  .\tests\Dump-Items.ps1 -Setup         # once: create the profile, or update IPersServerDump in it
  .\tests\Dump-Items.ps1 before         # writes items-<date>-before.csv, such as items-2027-01-01-before.csv
#>
[CmdletBinding(DefaultParameterSetName = 'Dump')]
param(
    # Name of the dump: letters, digits, - and _. The date goes in front of it by itself.
    [Parameter(Mandatory, Position = 0, ParameterSetName = 'Dump')]
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$Name,

    # Overwrite today's dump of the same name.
    [Parameter(ParameterSetName = 'Dump')]
    [switch]$Force,

    # Create the profile with its server settings, and copy tests\IPersServerDump into it.
    [Parameter(Mandatory, ParameterSetName = 'Setup')]
    [switch]$Setup,

    # Folder holding the dev profiles. Default: $env:PZ_DEV_ROOT, else C:\Development (pz-tools' PzPaths.ps1).
    [string]$DevRoot,

    # pz-tools folder. Default: next to this repo, or next to the main checkout when this is a git worktree.
    [string]$PzTools,

    # Dedicated server folder. Default: looked up in the Steam libraries.
    [string]$ServerDir,

    # Give up after this long.
    [int]$TimeoutSeconds = 300
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
if (-not $PzTools) {
    $gitDir = git -C $repo rev-parse --path-format=absolute --git-common-dir
    if ($LASTEXITCODE -ne 0) { throw "Can't find the repo's git folder. Pass -PzTools <path>." }
    $PzTools = Join-Path (Split-Path -Parent (Split-Path -Parent $gitDir)) 'pz-tools'
}
foreach ($f in 'PzPaths.ps1', 'PzServerIni.ps1') {
    $p = Join-Path $PzTools "scripts\$f"
    if (-not (Test-Path -LiteralPath $p)) { throw "$p not found. Pass -PzTools <path>." }
    . $p
}

$triggerId = 'IPersServerDump'
$serverName = 'servertest'
$cacheDir = Get-PzDevPath (Get-PzDevRoot $DevRoot) NoSteamDump
$ini = Join-Path $cacheDir "Server\$serverName.ini"
$triggerDir = Join-Path $cacheDir "mods\$triggerId"

if (Test-PzServerRunning $cacheDir) { throw "A server is already running in $cacheDir. Stop it first." }

if ($Setup) {
    if (Test-PzReparsePoint $triggerDir) { throw "$triggerDir is a link. Remove it first." }
    if (-not (Test-Path -LiteralPath $ini)) {
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $ini))
        # The server fills in every other setting. UPnP is on by default, and the server would ask the router to forward
        # its ports before it gets to the dump. The ports differ from the other dev servers', in case it's run as one.
        $settings = 'Mods=', 'WorkshopItems=', 'UPnP=false', 'Public=false', 'Open=false',
                    'PublicName=Item dump', 'DefaultPort=16271', 'UDPPort=16272'
        [IO.File]::WriteAllText($ini, (($settings -join "`r`n") + "`r`n"))
        Write-Host "Created $ini"
    }
    robocopy (Join-Path $PSScriptRoot $triggerId) $triggerDir /MIR /NJH /NJS /NP /NDL /NFL
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed (exit $LASTEXITCODE)." }
    Write-Host "Copied $triggerId to $triggerDir"
    Update-PzModsLine $cacheDir $serverName @($triggerId) $true "[$triggerId]" $false
    Write-Host ("Deploy the mod next, in pz-tools: .\scripts\Deploy-PzMods.ps1 ItemPersonalization -NoSteam " +
                "-CacheDir $cacheDir")
    exit 0
}

# --- Check the profile ------------------------------------------------------------
if (-not (Test-Path -LiteralPath $ini) -or -not (Test-Path -LiteralPath $triggerDir)) {
    throw "$cacheDir isn't set up. Run .\tests\Dump-Items.ps1 -Setup first."
}
$iniText = [IO.File]::ReadAllText($ini)
if ($iniText -notmatch '(?m)^UPnP=false\s*$') { throw "Set UPnP=false in $ini, so the server leaves the router alone." }
$mods = @([regex]::Match($iniText, '(?m)^Mods=([^\r\n]*)').Groups[1].Value -split ';' |
    ForEach-Object { $_.Trim().TrimStart('\') } | Where-Object { $_ })
foreach ($id in 'ItemPersonalization', $triggerId) {
    if ($mods -cnotcontains $id) { throw "$id isn't in Mods= in $ini. See Get-Help .\tests\Dump-Items.ps1." }
}

$storage = Join-Path $cacheDir 'mod_storage\itempersonalization'
$out = Join-Path $storage ("items-{0:yyyy-MM-dd}-{1}.csv" -f (Get-Date), $Name)
if (-not $Force -and (Test-Path -LiteralPath $out)) {
    throw "$out already exists. Use another name, or pass -Force to overwrite it."
}

if (-not $ServerDir) {
    $ServerDir = Get-PzSteamLibraries | ForEach-Object { Join-Path $_ 'steamapps\common\Project Zomboid Dedicated Server' } |
        Where-Object { Test-Path -LiteralPath (Join-Path $_ 'jre64\bin\java.exe') } | Select-Object -First 1
    if (-not $ServerDir) { throw "Dedicated server not found in the Steam libraries. Pass -ServerDir <path>." }
}

# --- Run the server until the dump is written --------------------------------------
$written = Join-Path $storage 'items-server.csv'
if (Test-Path -LiteralPath $written) { Remove-Item -LiteralPath $written }   # never mistake an old dump for this one
$log = Join-Path $cacheDir 'dump-output.txt'
$errors = Join-Path $cacheDir 'dump-errors.txt'
# The server asks for an admin password on its first start. Nobody can log in: it's stopped before it opens its ports.
$javaArgs = '-Ddebug', '-Dzomboid.steam=0', '-Xmx3g', '-Djava.awt.headless=true', '-Djava.library.path=natives/',
            '-cp', 'java/;java/projectzomboid.jar', 'zombie.network.GameServer', "-cachedir=$cacheDir",
            '-servername', $serverName, '-adminpassword', [guid]::NewGuid().ToString('N')
Write-Host "Mods: $($mods -join ', ')"
Write-Host 'Starting the server...'
$started = Get-Date
$server = Start-Process -FilePath (Join-Path $ServerDir 'jre64\bin\java.exe') -ArgumentList $javaArgs `
    -WorkingDirectory $ServerDir -WindowStyle Hidden -PassThru -RedirectStandardOutput $log -RedirectStandardError $errors
$result = $null
try {
    while (-not $result) {
        $exited = $server.HasExited   # read before the log, so its last lines aren't missed
        $line = Select-String -LiteralPath $log -Pattern '\[IPersServerDump\] (.*)$' | Select-Object -First 1
        if ($line) { $result = $line.Matches[0].Groups[1].Value.Trim() }
        elseif ($exited) { throw "The server stopped before it wrote the dump. See $log and $errors." }
        elseif (((Get-Date) - $started).TotalSeconds -gt $TimeoutSeconds) {
            throw "No dump after $TimeoutSeconds s. See $log."
        }
        else { Start-Sleep -Milliseconds 200 }
    }
}
finally {
    if (-not $server.HasExited) { $server.Kill(); [void]$server.WaitForExit(10000) }
}
if ($result -notlike 'written*') { throw "The dump failed ($result). See $log." }

Move-Item -LiteralPath $written -Destination $out -Force
Select-String -LiteralPath $log -Pattern 'item dump: (\d+ item types, \d+ unreadable)' | Select-Object -First 1 |
    ForEach-Object { Write-Host $_.Matches[0].Groups[1].Value }
Select-String -LiteralPath $log -Pattern '\[IPersBreakCheck\] (.*)$' |
    ForEach-Object { Write-Host "Parts: $($_.Matches[0].Groups[1].Value.Trim())" }
Write-Host ("Written in {0:n0} s: {1}" -f ((Get-Date) - $started).TotalSeconds, $out)
exit 0
