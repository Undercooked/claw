#!/usr/bin/env pwsh
<#
.SYNOPSIS
Builds the game server from this checkout and puts it on the online server,
replacing whatever version was there.

.DESCRIPTION
up.ps1 runs this after making sure the server exists. Starts the server if
it's stopped. Needs Godot, at the path in GODOT_BIN, to build the game, and
ssh, scp and tar on the PATH.

Only the game itself is uploaded from this machine, compressed, and only when
it has changed since the last deploy. The server downloads Godot itself.

.PARAMETER SubscriptionId
The Azure subscription to use. Defaults to CLAW_AZURE_SUBSCRIPTION, then to the
subscription already selected in the Azure sign-in.
#>
param([string]$SubscriptionId = $env:CLAW_AZURE_SUBSCRIPTION)

. (Join-Path $PSScriptRoot 'common.ps1')

if (-not $env:GODOT_BIN -or -not (Test-Path $env:GODOT_BIN)) {
    throw 'Set GODOT_BIN to the path of the Godot executable.'
}

# Build first, so a broken build doesn't touch the running server.
$build = Join-Path $RepoRoot 'publish' 'server'
$null = New-Item -ItemType Directory -Force $build
$pack = Join-Path $build 'claw.pck'
Remove-Item $pack -ErrorAction SilentlyContinue
Write-Host 'Building the game server.'
& $env:GODOT_BIN --headless --path $RepoRoot --export-pack 'Linux Server' $pack | Out-Null
if (-not (Test-Path $pack)) { throw 'Building the game server failed.' }
$packHash = (Get-FileHash $pack -Algorithm SHA256).Hash.ToLowerInvariant()

Connect-Claw -SubscriptionId $SubscriptionId
if (-not (Get-ClawVm)) { throw 'There is no server yet. Run up.ps1 instead.' }
Start-ClawVm
Set-ClawSshSource

$address = Get-ClawAddress
$target = "$($Claw.AdminUsername)@$address"
$ssh = Get-ClawSshArgs

# The server may still be booting. Every ssh runs with -n, because Windows' ssh
# can otherwise wait for a key press after the remote command has finished.
Write-Host "Connecting to $address."
for ($attempt = 1; ; $attempt++) {
    & ssh -n @ssh $target true 2>$null
    if ($LASTEXITCODE -eq 0) { break }
    if ($attempt -ge 20) { throw "Couldn't connect to the server over SSH." }
    Start-Sleep -Seconds 6
}

# Everything goes up in one compressed bundle. The game is left out of it when
# the server already has this exact build.
$bundleDir = Join-Path $build 'bundle'
Remove-Item $bundleDir -Recurse -Force -ErrorAction SilentlyContinue
$null = New-Item -ItemType Directory $bundleDir
Copy-Item (Join-Path $PSScriptRoot 'server' '*') $bundleDir
$deployedHash = & ssh -n @ssh $target 'cat /opt/claw/claw.pck.sha256 2>/dev/null'
if ($deployedHash -eq $packHash) {
    Write-Host 'The server already has this build of the game. Only refreshing its setup.'
}
else {
    Copy-Item $pack $bundleDir
}
$bundle = Join-Path $build 'bundle.tar.gz'
& tar -czf $bundle -C $bundleDir .
if ($LASTEXITCODE) { throw 'Compressing the bundle failed.' }
Write-Host ('Uploading {0:N0} KB.' -f ((Get-Item $bundle).Length / 1KB))
& scp @ssh $bundle "${target}:/tmp/claw-bundle.tar.gz"
if ($LASTEXITCODE) { throw 'Uploading to the server failed.' }

Write-Host 'Installing and restarting the game server.'
$install = 'rm -rf /tmp/claw-bundle && mkdir /tmp/claw-bundle && tar -xzf /tmp/claw-bundle.tar.gz -C /tmp/claw-bundle && rm /tmp/claw-bundle.tar.gz && ' +
    "sudo bash /tmp/claw-bundle/setup.sh $($Claw.GodotVersion) $($Claw.GamePort)"
& ssh -n @ssh $target $install
if ($LASTEXITCODE) { throw 'Installing the game server failed.' }

Write-Host "The game server is running at $address, port $($Claw.GamePort) (UDP)."
