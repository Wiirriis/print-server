# Cloudflare Tunnel Setup Script
# Run as Administrator

Write-Host "==================================" -ForegroundColor Cyan
Write-Host "Cloudflare Tunnel Setup" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

# Check for admin privileges
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERROR: Please run this script as Administrator!" -ForegroundColor Red
    Pause
    Exit
}

$installPath = "C:\Program Files\PrintServer"
$cloudflaredPath = "$installPath\.cloudflared"
$cloudflaredExe = "$cloudflaredPath\cloudflared.exe"

# Check if cloudflared exists
if (-Not (Test-Path $cloudflaredExe)) {
    Write-Host "ERROR: cloudflared.exe not found!" -ForegroundColor Red
    Write-Host "Please download cloudflared.exe from:" -ForegroundColor Yellow
    Write-Host "https://github.com/cloudflare/cloudflared/releases/latest" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Place it in: $cloudflaredPath" -ForegroundColor Yellow
    Pause
    Exit
}

Write-Host "This script will help you setup remote access to PrintServer" -ForegroundColor Yellow
Write-Host "using Cloudflare Tunnel (100% FREE)" -ForegroundColor Green
Write-Host ""
Write-Host "Requirements:" -ForegroundColor White
Write-Host "  - A Cloudflare account (free)" -ForegroundColor Gray
Write-Host "  - An email address" -ForegroundColor Gray
Write-Host ""
Write-Host "Press any key to continue..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

# Step 1: Login to Cloudflare
Write-Host ""
Write-Host "[Step 1/5] Logging in to Cloudflare..." -ForegroundColor Yellow
Write-Host "A browser window will open. Please login to your Cloudflare account." -ForegroundColor White
Write-Host ""
& $cloudflaredExe tunnel login
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Login failed!" -ForegroundColor Red
    Pause
    Exit
}
Write-Host "Login successful!" -ForegroundColor Green

# Step 2: Create tunnel
Write-Host ""
Write-Host "[Step 2/5] Creating tunnel..." -ForegroundColor Yellow
$tunnelName = Read-Host "Enter a name for your tunnel (e.g., printserver)"
if ([string]::IsNullOrWhiteSpace($tunnelName)) {
    $tunnelName = "printserver"
}

& $cloudflaredExe tunnel create $tunnelName
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to create tunnel!" -ForegroundColor Red
    Pause
    Exit
}

# Get tunnel ID
$tunnelList = & $cloudflaredExe tunnel list --output json | ConvertFrom-Json
$tunnel = $tunnelList | Where-Object { $_.name -eq $tunnelName } | Select-Object -First 1
$tunnelId = $tunnel.id

if ([string]::IsNullOrWhiteSpace($tunnelId)) {
    Write-Host "ERROR: Could not find tunnel ID!" -ForegroundColor Red
    Pause
    Exit
}

Write-Host "Tunnel created! ID: $tunnelId" -ForegroundColor Green

# Step 3: Create config file
Write-Host ""
Write-Host "[Step 3/5] Creating configuration file..." -ForegroundColor Yellow

$credentialsFile = Get-ChildItem -Path "$env:USERPROFILE\.cloudflared" -Filter "$tunnelId.json" | Select-Object -First 1
if (-Not $credentialsFile) {
    Write-Host "ERROR: Credentials file not found!" -ForegroundColor Red
    Pause
    Exit
}

# Copy credentials to install path
if (-Not (Test-Path $cloudflaredPath)) {
    New-Item -ItemType Directory -Path $cloudflaredPath -Force | Out-Null
}
Copy-Item -Path $credentialsFile.FullName -Destination "$cloudflaredPath\$tunnelId.json" -Force

# Create config.yml
$configContent = @"
tunnel: $tunnelId
credentials-file: $cloudflaredPath\$tunnelId.json

ingress:
  - service: http://localhost:5000
"@

Set-Content -Path "$cloudflaredPath\config.yml" -Value $configContent
Write-Host "Configuration file created!" -ForegroundColor Green

# Step 4: Get public URL
Write-Host ""
Write-Host "[Step 4/5] Getting public URL..." -ForegroundColor Yellow
Write-Host "Starting tunnel temporarily to get URL..." -ForegroundColor Gray

$job = Start-Job -ScriptBlock {
    param($exe, $configPath)
    & $exe tunnel --config $configPath run
} -ArgumentList $cloudflaredExe, "$cloudflaredPath\config.yml"

Start-Sleep -Seconds 5
$output = Receive-Job -Job $job
Stop-Job -Job $job
Remove-Job -Job $job

# Extract URL from cloudflare dashboard
Write-Host ""
Write-Host "To find your public URL:" -ForegroundColor Yellow
Write-Host "1. Go to: https://one.dash.cloudflare.com/" -ForegroundColor Cyan
Write-Host "2. Click on 'Zero Trust' -> 'Networks' -> 'Tunnels'" -ForegroundColor White
Write-Host "3. Find your tunnel: $tunnelName" -ForegroundColor White
Write-Host "4. Copy the public hostname (e.g., xxx-yyy-zzz.trycloudflare.com)" -ForegroundColor White
Write-Host ""
$publicUrl = Read-Host "Paste your public URL here"

# Step 5: Install as Windows service
Write-Host ""
Write-Host "[Step 5/5] Installing as Windows service..." -ForegroundColor Yellow
& $cloudflaredExe service install
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to install service!" -ForegroundColor Red
    Pause
    Exit
}

Start-Service -Name "cloudflared"
Write-Host "Service installed and started!" -ForegroundColor Green

# Summary
Write-Host ""
Write-Host "==================================" -ForegroundColor Cyan
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Your PrintServer is now accessible at:" -ForegroundColor White
Write-Host "  $publicUrl" -ForegroundColor Cyan
Write-Host ""
Write-Host "This URL will remain the same even after rebooting!" -ForegroundColor Green
Write-Host ""
Write-Host "The Cloudflare Tunnel service will start automatically" -ForegroundColor White
Write-Host "on system boot. No further configuration needed." -ForegroundColor White
Write-Host ""
Write-Host "Tunnel name: $tunnelName" -ForegroundColor Gray
Write-Host "Tunnel ID:   $tunnelId" -ForegroundColor Gray
Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
