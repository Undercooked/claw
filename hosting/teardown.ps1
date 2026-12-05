#!/usr/bin/env pwsh
<#
.SYNOPSIS
Takes the online game server down.

.DESCRIPTION
By default, deletes every cloud resource the server uses, so nothing is charged
at all. up.ps1 creates it all again from scratch, with the same host name.

With -Deallocate, only stops and deallocates the server instead. Nothing is
charged for its processor and memory while it's deallocated, but its disk and
public address still cost a little. up.ps1 starts it again, quicker than
creating it from scratch.

.PARAMETER Deallocate
Only stop and deallocate the server, instead of deleting its cloud resources.

.PARAMETER SubscriptionId
The Azure subscription to use. Defaults to CLAW_AZURE_SUBSCRIPTION, then to the
subscription already selected in the Azure sign-in.
#>
param(
    [switch]$Deallocate,
    [string]$SubscriptionId = $env:CLAW_AZURE_SUBSCRIPTION
)

. (Join-Path $PSScriptRoot 'common.ps1')
Connect-Claw -SubscriptionId $SubscriptionId

if ($Deallocate) {
    $state = Get-ClawVmPowerState
    if (-not $state) {
        Write-Host "There's no server to stop."
    }
    elseif ($state -eq 'deallocated') {
        Write-Host 'The server is already stopped and deallocated.'
    }
    else {
        Write-Host 'Stopping and deallocating the server.'
        $null = Stop-AzVM -ResourceGroupName $Claw.ResourceGroup -Name $Claw.ServerName -Force
        Write-Host 'Stopped and deallocated.'
    }
    return
}

if (-not (Get-AzResourceGroup -Name $Claw.ResourceGroup -ErrorAction SilentlyContinue)) {
    Write-Host "There's nothing to delete."
    return
}
Write-Host "Deleting resource group $($Claw.ResourceGroup) and everything in it. This takes a few minutes."
$null = Remove-AzResourceGroup -Name $Claw.ResourceGroup -Force
Remove-Item (Get-ClawKnownHostsPath) -ErrorAction SilentlyContinue
Write-Host 'Deleted.'
