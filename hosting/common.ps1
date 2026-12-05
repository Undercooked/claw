# Settings and helpers shared by the hosting scripts. Dot-source it; don't run it.
#
# Nothing secret is stored here or anywhere in the repository. Azure sign-in
# happens in the browser and is remembered by the Az PowerShell module in the
# user's profile, so it lasts across scripts and terminal sessions. In a
# GitHub Actions pipeline, sign in with azure/login (enable-AzPSSession: true)
# before running the scripts, and they use that sign-in instead.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Where the server lives. France Central has the best overall latency to the
# first play testers; see T-008 in spec/technical_spec.md.
$Claw = [ordered]@{
    ResourceGroup = if ($env:CLAW_RESOURCE_GROUP) { $env:CLAW_RESOURCE_GROUP } else { 'claw-server-rg' }
    Location      = if ($env:CLAW_LOCATION) { $env:CLAW_LOCATION } else { 'francecentral' }
    ServerName    = 'claw-server'
    # The server's host name is <DnsLabel>.<Location>.cloudapp.azure.com. The
    # game connects to that name, set in scenes/multiplayer/game_session.gd.
    DnsLabel      = 'claw-online'
    # The cheapest spot size in France Central. It has ARM64 processors, so it
    # needs an ARM64 image. For an x64 size, set CLAW_VM_IMAGE_SKU to 'server'.
    VmSize        = if ($env:CLAW_VM_SIZE) { $env:CLAW_VM_SIZE } else { 'Standard_B2pts_v2' }
    ImageSku      = if ($env:CLAW_VM_IMAGE_SKU) { $env:CLAW_VM_IMAGE_SKU } else { 'server-arm64' }
    AdminUsername = 'claw'
    GamePort      = 47600
    GodotVersion  = '4.7.2-stable'
    # The SSH key used to deploy. It's created on first use and kept in the
    # user's own .ssh folder, never in the repository.
    SshKeyPath    = if ($env:CLAW_SSH_KEY) { $env:CLAW_SSH_KEY } else { Join-Path $HOME '.ssh' 'claw_server_ed25519' }
}

$RepoRoot = Split-Path $PSScriptRoot -Parent

function Connect-Claw {
    <#
    .SYNOPSIS
    Makes sure there's an Azure sign-in with a subscription selected, opening
    the browser to sign in if there isn't one yet.
    #>
    param(
        [string]$SubscriptionId = $env:CLAW_AZURE_SUBSCRIPTION,
        [string]$TenantId = $env:CLAW_AZURE_TENANT
    )

    foreach ($module in 'Az.Accounts', 'Az.Resources', 'Az.Compute', 'Az.Network') {
        if (-not (Get-Module -ListAvailable $module)) {
            throw "The $module PowerShell module is missing. Install it with: Install-Module Az -Scope CurrentUser"
        }
    }
    $context = Get-AzContext
    # A remembered sign-in can expire, or have no subscription. Either way,
    # sign in again.
    $signedIn = $context -and $context.Account -and $context.Subscription
    if ($signedIn) {
        try { $null = Get-AzAccessToken -ErrorAction Stop -WarningAction SilentlyContinue }
        catch { $signedIn = $false }
    }
    if (-not $signedIn) {
        Write-Host 'Signing in to Azure. Finish signing in in the browser window that opens.'
        $options = @{}
        if ($TenantId) { $options.Tenant = $TenantId }
        if ($SubscriptionId) { $options.Subscription = $SubscriptionId }
        $null = Connect-AzAccount @options
        $context = Get-AzContext
    }
    elseif ($SubscriptionId -and $context.Subscription.Id -ne $SubscriptionId) {
        $context = Set-AzContext -Subscription $SubscriptionId
    }
    if (-not $context.Subscription) {
        throw 'The Azure sign-in has no subscription selected. Set CLAW_AZURE_SUBSCRIPTION to the subscription to use, and if it is in another directory (tenant), CLAW_AZURE_TENANT too. Then run the script again.'
    }
    Write-Host "Using Azure subscription '$($context.Subscription.Name)' as $($context.Account.Id)."
}

function Get-ClawVm {
    Get-AzVM -ResourceGroupName $Claw.ResourceGroup -Name $Claw.ServerName -Status -ErrorAction SilentlyContinue
}

function Get-ClawVmPowerState {
    $vm = Get-ClawVm
    if (-not $vm) { return $null }
    ($vm.Statuses | Where-Object Code -like 'PowerState/*').Code -replace '^PowerState/', ''
}

function Get-ClawAddress {
    (Get-AzPublicIpAddress -ResourceGroupName $Claw.ResourceGroup -Name "$($Claw.ServerName)-ip").DnsSettings.Fqdn
}

function Get-MyPublicAddress {
    # The address Azure sees this machine connecting from, for the SSH rule.
    (Invoke-RestMethod -Uri 'https://api.ipify.org').Trim()
}

function Set-ClawSshSource {
    <#
    .SYNOPSIS
    Lets only this machine's current address in over SSH. Home addresses
    change, so each script that connects updates the rule first.
    #>
    $source = "$(Get-MyPublicAddress)/32"
    $nsg = Get-AzNetworkSecurityGroup -ResourceGroupName $Claw.ResourceGroup -Name "$($Claw.ServerName)-nsg"
    $rule = $nsg.SecurityRules | Where-Object Name -eq 'ssh-from-deployer'
    if ($rule.SourceAddressPrefix -ne $source) {
        Write-Host "Allowing SSH from $source."
        $rule.SourceAddressPrefix = $source
        $null = $nsg | Set-AzNetworkSecurityGroup
    }
}

function Start-ClawVm {
    $state = Get-ClawVmPowerState
    if ($state -ne 'running') {
        Write-Host "The server is $state. Starting it."
        $null = Start-AzVM -ResourceGroupName $Claw.ResourceGroup -Name $Claw.ServerName
    }
}

function Get-ClawSshPublicKey {
    if (-not (Test-Path $Claw.SshKeyPath)) {
        Write-Host "Creating an SSH key for deploying at $($Claw.SshKeyPath)."
        $null = New-Item -ItemType Directory -Force (Split-Path $Claw.SshKeyPath)
        & ssh-keygen -q -t ed25519 -N '' -C 'claw-server-deploy' -f $Claw.SshKeyPath
        if ($LASTEXITCODE) { throw 'ssh-keygen failed.' }
    }
    (Get-Content "$($Claw.SshKeyPath).pub" -Raw).Trim()
}

function Get-ClawKnownHostsPath {
    # The server's own SSH key is remembered here the first time a script
    # connects. Deleting the server forgets it, because a new server gets a
    # new key.
    "$($Claw.SshKeyPath).known_hosts"
}

function Get-ClawSshArgs {
    @('-i', $Claw.SshKeyPath, '-o', 'StrictHostKeyChecking=accept-new', '-o', "UserKnownHostsFile=$(Get-ClawKnownHostsPath)", '-o', 'ConnectTimeout=15')
}
