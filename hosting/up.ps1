#!/usr/bin/env pwsh
<#
.SYNOPSIS
Brings the online game server up with one command: creates its cloud resources
if they aren't there yet, starts it if it's stopped, and deploys the game from
this checkout to it.

.DESCRIPTION
Signs in to Azure in the browser first if needed. Needs Godot, at the path in
GODOT_BIN, and ssh and scp on the PATH. Take the server down again with
teardown.ps1.

.PARAMETER SubscriptionId
The Azure subscription to use. Defaults to CLAW_AZURE_SUBSCRIPTION, then to the
subscription already selected in the Azure sign-in.
#>
param([string]$SubscriptionId = $env:CLAW_AZURE_SUBSCRIPTION)

. (Join-Path $PSScriptRoot 'common.ps1')
Connect-Claw -SubscriptionId $SubscriptionId

if (-not (Get-ClawVm)) {
    & (Join-Path $PSScriptRoot 'provision.ps1') -SubscriptionId $SubscriptionId
}
& (Join-Path $PSScriptRoot 'deploy.ps1') -SubscriptionId $SubscriptionId
