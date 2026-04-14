<#
.SYNOPSIS
    Verifies backup freshness across one or more backup folders.

.DESCRIPTION
    Scans one or more backup folders and checks whether the most recent
    file in each folder is within the defined age threshold. Logs all
    results and sends an email alert if any folder fails the check.

.PARAMETER BackupRoots
    One or more folder paths to check. Example: "D:\Backups\DC01","D:\Backups\FS01"

.PARAMETER MaxAgeHours
    Maximum allowed age of the newest backup file in hours. Default is 25.

.PARAMETER SMTPServer
    SMTP server address for sending alert emails.

.PARAMETER AlertFrom
    Email address to send alerts from.

.PARAMETER AlertTo
    Email address to send alerts to.

.PARAMETER LogPath
    Path to write the log file. Defaults to .\BackupVerify.log

.EXAMPLE
    .\Verify-Backups.ps1 -BackupRoots "D:\Backups\DC01","D:\Backups\FS01"

    .\Verify-Backups.ps1 `
        -BackupRoots "D:\Backups\DC01","D:\Backups\FS01" `
        -MaxAgeHours 25 `
        -SMTPServer "smtp.domain.com" `
        -AlertFrom "backups@domain.com" `
        -AlertTo "admin@domain.com" `
        -LogPath "C:\Logs\backup-verify.log"

.NOTES
    Run as Administrator.
    Tested on Windows Server 2019 and 2022.
#>

param (
    [Parameter(Mandatory = $true)]
    [string[]]$BackupRoots,

    [int]$MaxAgeHours = 25,

    [string]$SMTPServer = "",
    [string]$AlertFrom  = "",
    [string]$AlertTo    = "",

    [string]$LogPath = ".\BackupVerify.log"
)

# --- Logging Function ---
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $entry = "[$timestamp] [$Level] $Message"
    Add-Content -Path $LogPath -Value $entry
    switch ($Level) {
        "INFO"    { Write-Host $entry -ForegroundColor Cyan }
        "SUCCESS" { Write-Host $entry -ForegroundColor Green }
        "WARNING" { Write-Host $entry -ForegroundColor Yellow }
        "ERROR"   { Write-Host $entry -ForegroundColor Red }
    }
}

# --- Run Verification ---
Write-Log "========================================"
Write-Log "Starting backup verification"
Write-Log "Max allowed age: $MaxAgeHours hours"
Write-Log "========================================"

$results  = @()
$failures = @()

foreach ($folder in $BackupRoots) {

    # Check folder exists
    if (-not (Test-Path $folder)) {
        Write-Log "Folder not found: $folder" "ERROR"
        $failures += $folder
        $results += [PSCustomObject]@{
            Folder     = $folder
            NewestFile = "N/A"
            AgeHours   = "N/A"
            Status     = "❌ FOLDER NOT FOUND"
        }
        continue
    }

    # Find newest file in folder
    $newest = Get-ChildItem -Path $folder -Recurse -File -ErrorAction SilentlyContinue |
              Sort-Object LastWriteTime -Descending |
              Select-Object -First 1

    if (-not $newest) {
        Write-Log "No files found in: $folder" "ERROR"
        $failures += $folder
        $results += [PSCustomObject]@{
            Folder     = $folder
            NewestFile = "N/A"
            AgeHours   = "N/A"
            Status     = "❌ NO FILES FOUND"
        }
        continue
    }

    $ageHours = [math]::Round((New-TimeSpan -Start $newest.LastWriteTime -End (Get-Date)).TotalHours, 1)
    $status   = if ($ageHours -gt $MaxAgeHours) { "❌ STALE" } else { "✅ OK" }

    if ($ageHours -gt $MaxAgeHours) {
        Write-Log "STALE backup in: $folder — newest file is $ageHours hours old" "ERROR"
        $failures += $folder
    } else {
        Write-Log "OK: $folder — newest file is $ageHours hours old" "SUCCESS"
    }

    $results += [PSCustomObject]@{
        Folder     = $folder
        NewestFile = $newest.Name
        AgeHours   = $ageHours
        Status     = $status
    }
}

# --- Summary ---
Write-Log "========================================"
Write-Log "Verification complete"
$results | Format-Table -AutoSize

if ($failures.Count -gt 0) {
    Write-Log "$($failures.Count) folder(s) failed verification" "ERROR"

    # --- Send Alert Email ---
    if ($SMTPServer -and $AlertFrom -and $AlertTo) {
        try {
            $body = "The following backup folders failed verification:`n`n"
            $body += $failures -join "`n"
            $body += "`n`nPlease investigate immediately."

            Send-MailMessage `
                -From       $AlertFrom `
                -To         $AlertTo `
                -Subject    "⚠️ Backup Verification Failed — $(Get-Date -Format 'yyyy-MM-dd')" `
                -Body       $body `
                -SmtpServer $SMTPServer

            Write-Log "Alert email sent to $AlertTo" "SUCCESS"
        } catch {
            Write-Log "Failed to send alert email — $($_.Exception.Message)" "ERROR"
        }
    } else {
        Write-Log "No SMTP settings provided — skipping email alert" "WARNING"
    }
} else {
    Write-Log "All folders passed verification" "SUCCESS"
}

Write-Log "Log saved to: $LogPath"
Write-Log "========================================"