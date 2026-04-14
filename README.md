# Backup Verification Script

A PowerShell script that verifies backup freshness across one or more backup
folders. Flags any folder where the newest backup exceeds a defined age
threshold, logs all results, and sends an email alert on failure.

---

## ⚙️ What It Does

| Step | Action |
|---|---|
| 1 | Scans one or more backup folders |
| 2 | Finds the most recent file in each folder |
| 3 | Checks if it is older than the defined threshold |
| 4 | Logs results to a log file |
| 5 | Sends an email alert if any folder fails the check |

---

## 🚀 Usage

```powershell
.\Verify-Backups.ps1 -BackupRoots "D:\Backups\DC01","D:\Backups\FS01"

.\Verify-Backups.ps1 `
    -BackupRoots "D:\Backups\DC01","D:\Backups\FS01" `
    -MaxAgeHours 25 `
    -SMTPServer "smtp.domain.com" `
    -AlertFrom "backups@domain.com" `
    -AlertTo "admin@domain.com" `
    -LogPath "C:\Logs\backup-verify.log"
```

## ⚙️ Requirements

- Windows PowerShell 5.1+ or PowerShell 7+
- Run as Administrator
- SMTP server access for email alerts

---

## 📋 Log Output

All results are logged to `.\BackupVerify.log` by default. Pass `-LogPath` to
override the location.

---

## ⚠️ Notes

- Script checks the most recently modified file in each folder
- Subfolders are included in the search
- Email alert is only sent if one or more folders fail the check
- Tested on Windows Server 2019 and 2022