# PrintServer Uninstallation Script
# Run as Administrator

Write-Host "==================================" -ForegroundColor Cyan
Write-Host "PrintServer Uninstallation" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

# Check for admin privileges
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERROR: Please run this script as Administrator!" -ForegroundColor Red
    Pause
    Exit
}

Write-Host "This will remove PrintServer from your system." -ForegroundColor Yellow
Write-Host ""
$confirm = Read-Host "Continue? (y/n)"
if ($confirm -ne "y") {
    Write-Host "Uninstallation cancelled." -ForegroundColor Yellow
    Exit
}

# Stop PrintServer process
Write-Host ""
Write-Host "[1/5] Stopping PrintServer..." -ForegroundColor Yellow
$process = Get-Process -Name "PrintServer" -ErrorAction SilentlyContinue
if ($process) {
    Stop-Process -Name "PrintServer" -Force
    Write-Host "PrintServer stopped." -ForegroundColor Green
} else {
    Write-Host "PrintServer was not running." -ForegroundColor Gray
}

# Remove scheduled task
Write-Host "[2/5] Removing scheduled task..." -ForegroundColor Yellow
$task = Get-ScheduledTask -TaskName "PrintServer" -ErrorAction SilentlyContinue
if ($task) {
    Unregister-ScheduledTask -TaskName "PrintServer" -Confirm:$false
    Write-Host "Scheduled task removed." -ForegroundColor Green
} else {
    Write-Host "No scheduled task found." -ForegroundColor Gray
}

# Remove firewall rule
Write-Host "[3/5] Removing firewall rule..." -ForegroundColor Yellow
$rule = Get-NetFirewallRule -DisplayName "PrintServer-Port5000" -ErrorAction SilentlyContinue
if ($rule) {
    Remove-NetFirewallRule -DisplayName "PrintServer-Port5000"
    Write-Host "Firewall rule removed." -ForegroundColor Green
} else {
    Write-Host "No firewall rule found." -ForegroundColor Gray
}

# Remove Cloudflare Tunnel service (if exists)
Write-Host "[4/5] Checking for Cloudflare Tunnel service..." -ForegroundColor Yellow
$service = Get-Service -Name "cloudflared" -ErrorAction SilentlyContinue
if ($service) {
    Stop-Service -Name "cloudflared" -Force -ErrorAction SilentlyContinue
    & "C:\Program Files\PrintServer\.cloudflared\cloudflared.exe" service uninstall
    Write-Host "Cloudflare Tunnel service removed." -ForegroundColor Green
} else {
    Write-Host "No Cloudflare Tunnel service found." -ForegroundColor Gray
}

# Remove files
Write-Host "[5/5] Removing files..." -ForegroundColor Yellow
$installPath = "C:\Program Files\PrintServer"
$logPath = "C:\ProgramData\PrintServer"

if (Test-Path $installPath) {
    Remove-Item -Path $installPath -Recurse -Force
    Write-Host "Installation files removed." -ForegroundColor Green
}

if (Test-Path $logPath) {
    Remove-Item -Path $logPath -Recurse -Force
    Write-Host "Log files removed." -ForegroundColor Green
}

# Ask about PDF folder
Write-Host ""
$removePdfs = Read-Host "Remove PDF folder (C:\manuales)? (y/n)"
if ($removePdfs -eq "y") {
    if (Test-Path "C:\manuales") {
        Remove-Item -Path "C:\manuales" -Recurse -Force
        Write-Host "PDF folder removed." -ForegroundColor Green
    }
} else {
    Write-Host "PDF folder kept at C:\manuales" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "==================================" -ForegroundColor Cyan
Write-Host "Uninstallation Complete!" -ForegroundColor Green
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
