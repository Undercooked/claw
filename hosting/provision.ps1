#!/usr/bin/env pwsh
<#
.SYNOPSIS
Creates the online game server's cloud resources in Azure, or brings them up
to date and starts the server if they already exist.

.DESCRIPTION
up.ps1 runs this when the server doesn't exist yet, so there's usually no need
to run it directly. Safe to run any number of times. Signs in to Azure in the
browser first if needed. Afterwards, deploy.ps1 puts the game on the server.

.PARAMETER SubscriptionId
The Azure subscription to use. Defaults to CLAW_AZURE_SUBSCRIPTION, then to the
subscription already selected in the Azure sign-in.
#>
param([string]$SubscriptionId = $env:CLAW_AZURE_SUBSCRIPTION)

. (Join-Path $PSScriptRoot 'common.ps1')
Connect-Claw -SubscriptionId $SubscriptionId

$existed = [bool](Get-ClawVm)
if (-not $existed) {
    # A new server has a new SSH host key.
    Remove-Item (Get-ClawKnownHostsPath) -ErrorAction SilentlyContinue
}

$null = New-AzResourceGroup -Name $Claw.ResourceGroup -Location $Claw.Location -Force
Write-Host "Creating or updating the server in $($Claw.Location). This takes a few minutes the first time."
$deployment = New-AzResourceGroupDeployment `
    -ResourceGroupName $Claw.ResourceGroup `
    -Name 'claw-server' `
    -TemplateFile (Join-Path $PSScriptRoot 'azure' 'server.json') `
    -TemplateParameterObject @{
        serverName     = $Claw.ServerName
        dnsLabel       = $Claw.DnsLabel
        vmSize         = $Claw.VmSize
        imageSku       = $Claw.ImageSku
        adminUsername  = $Claw.AdminUsername
        sshPublicKey   = Get-ClawSshPublicKey
        sshAllowedFrom = "$(Get-MyPublicAddress)/32"
        gamePort       = $Claw.GamePort
    }
if ($deployment.ProvisioningState -ne 'Succeeded') {
    throw "Provisioning finished as $($deployment.ProvisioningState)."
}

# A spot server that was evicted, or stopped by teardown.ps1, is deallocated.
Start-ClawVm
Write-Host "The server is running at $($deployment.Outputs.address.Value)."
