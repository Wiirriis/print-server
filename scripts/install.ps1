# PrintServer Installation Script
# Run as Administrator

param(
    [string]$InstallPath = "C:\Program Files\PrintServer",
    [string]$PdfFolder = "C:\manuales"
)

Write-Host "==================================" -ForegroundColor Cyan
Write-Host "PrintServer Installation" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

# Check for admin privileges
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "ERROR: Please run this script as Administrator!" -ForegroundColor Red
    Write-Host "Right-click on install.ps1 and select 'Run as Administrator'" -ForegroundColor Yellow
    Pause
    Exit
}

# Check if Ghostscript is installed
Write-Host "[1/7] Checking Ghostscript installation..." -ForegroundColor Yellow
$gsPath = "C:\Program Files\gs\gs10.06.0\bin\gswin64c.exe"
if (-Not (Test-Path $gsPath)) {
    Write-Host "WARNING: Ghostscript not found at $gsPath" -ForegroundColor Red
    Write-Host "Please install Ghostscript 10.06.0 from: https://ghostscript.com/releases/gsdnld.html" -ForegroundColor Yellow
    $continue = Read-Host "Continue anyway? (y/n)"
    if ($continue -ne "y") {
        Exit
    }
} else {
    Write-Host "Ghostscript found!" -ForegroundColor Green
}

# Create directories
Write-Host "[2/7] Creating directories..." -ForegroundColor Yellow
if (-Not (Test-Path $InstallPath)) {
    New-Item -ItemType Directory -Path $InstallPath -Force | Out-Null
    Write-Host "Created: $InstallPath" -ForegroundColor Green
}

if (-Not (Test-Path $PdfFolder)) {
    New-Item -ItemType Directory -Path $PdfFolder -Force | Out-Null
    Write-Host "Created: $PdfFolder" -ForegroundColor Green
}

$logFolder = "C:\ProgramData\PrintServer\logs"
if (-Not (Test-Path $logFolder)) {
    New-Item -ItemType Directory -Path $logFolder -Force | Out-Null
    Write-Host "Created: $logFolder" -ForegroundColor Green
}

# Copy files
Write-Host "[3/7] Copying files..." -ForegroundColor Yellow
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Copy-Item -Path "$scriptDir\PrintServer.exe" -Destination "$InstallPath\PrintServer.exe" -Force
Copy-Item -Path "$scriptDir\config.ini" -Destination "$InstallPath\config.ini" -Force
Write-Host "Files copied successfully!" -ForegroundColor Green

# Configure firewall
Write-Host "[4/7] Configuring Windows Firewall..." -ForegroundColor Yellow
$ruleName = "PrintServer-Port5000"
$existingRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
if ($existingRule) {
    Remove-NetFirewallRule -DisplayName $ruleName
}
New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -LocalPort 5000 -Protocol TCP -Action Allow | Out-Null
Write-Host "Firewall rule created!" -ForegroundColor Green

# Create scheduled task
Write-Host "[5/7] Creating scheduled task for auto-start..." -ForegroundColor Yellow
$taskName = "PrintServer"
$existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($existingTask) {
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
}

$action = New-ScheduledTaskAction -Execute "$InstallPath\PrintServer.exe" -WorkingDirectory $InstallPath
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings | Out-Null
Write-Host "Scheduled task created!" -ForegroundColor Green

# Start the service
Write-Host "[6/7] Starting PrintServer..." -ForegroundColor Yellow
Start-ScheduledTask -TaskName $taskName
Start-Sleep -Seconds 3

# Verify it's running
$process = Get-Process -Name "PrintServer" -ErrorAction SilentlyContinue
if ($process) {
    Write-Host "PrintServer is running! (PID: $($process.Id))" -ForegroundColor Green
} else {
    Write-Host "WARNING: PrintServer may not have started correctly" -ForegroundColor Yellow
}

# Summary
Write-Host ""
Write-Host "==================================" -ForegroundColor Cyan
Write-Host "[7/7] Installation Complete!" -ForegroundColor Green
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "PrintServer is now running at:" -ForegroundColor White
Write-Host "  Local:  http://localhost:5000" -ForegroundColor Cyan
Write-Host "  Network: http://<this-pc-ip>:5000" -ForegroundColor Cyan
Write-Host ""
Write-Host "Installation details:" -ForegroundColor White
Write-Host "  Install path: $InstallPath" -ForegroundColor Gray
Write-Host "  PDF folder:   $PdfFolder" -ForegroundColor Gray
Write-Host "  Logs folder:  $logFolder" -ForegroundColor Gray
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Edit config.ini to set your printer name" -ForegroundColor White
Write-Host "  2. Run setup-tunnel.ps1 to configure remote access (optional)" -ForegroundColor White
Write-Host "  3. Add PDF files to $PdfFolder" -ForegroundColor White
Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
