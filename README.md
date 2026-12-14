# File Server Delete Audit Toolkit

> **New to this?** Read the [step-by-step PDF guide](File-Server-Deletion-Auditing-Guide.pdf). It is written for beginners and shows each Windows screen.

Find out **which user deleted a file** on a Windows file server (tested for Windows Server 2025) or on a user PC. Windows writes every delete to the Security log as **Event ID 4663** once auditing is switched on.

## What is inside
| Path | Purpose |
| :--- | :--- |
| `File-Server-Deletion-Auditing-Guide.pdf` | Beginner guide with drawn screens for every step |
| `Enable-DeleteAudit.ps1` | Turns on File System auditing, adds the delete audit rule to folders, sets the log size |
| `Get-DeletedFiles.ps1` | Lists who deleted which file (time, user, file path, process) |

## Safe by design
- Auditing only writes a log. It does **not** change who can open, edit or delete files.
- The audit entry uses `Everyone` to mean "log anyone who does this". It grants no access.
- Nothing is sent anywhere. The scripts read and write only the local audit settings and Security log.

> **Remember:** auditing records deletes made **after** it is switched on. It cannot show who deleted a file yesterday.

## Quick start
Run in an elevated PowerShell on the file server:

```powershell
.\Enable-DeleteAudit.ps1 -Paths "D:\Shares\Data" -LogSizeGB 2
```

Later, when a user says a file is gone:

```powershell
.\Get-DeletedFiles.ps1 -Days 3 -Name "invoice" | Format-Table -AutoSize
.\Get-DeletedFiles.ps1 -Days 30 | Export-Csv C:\deleted-files.csv -NoTypeInformation
```

## Steps in the guide

**Part A: set up auditing**
1. Open Local Security Policy (`secpol.msc`) and go to Advanced Audit Policy > Object Access.
2. Turn on **Audit File System** (Success and Failure).
3. Open the folder's **Properties > Security > Advanced > Auditing** tab and click Add.
4. Add the entry: principal `Everyone`, type **Success**, applies to **This folder, subfolders and files**, permissions **Delete** and **Delete subfolders and files**.
5. Click Apply, then OK. If a subfolder has inheritance turned off, tick *Replace all child object auditing entries* on the **Auditing** tab. Never tick the matching box on the Permissions tab.
6. Make the Security log bigger (Event Viewer > Security > Properties, for example 2 GB).

**Part B: find who deleted a file**

7. Test by creating and deleting `test-delete.txt` from another PC.
8. In Event Viewer > Security, filter Event ID **4663** and use Find for the file name.
9. Open the event. **Account Name** is who deleted it, **Object Name** is the file, **Accesses: DELETE** confirms it. Event 4660 has no file name, so use 4663.
10. Or run `Get-DeletedFiles.ps1`. A move or rename can also appear as DELETE.

**Part C: user PCs and many PCs**

11. A file on a user PC (C: or D:) is logged on that PC, so enable auditing there first:
    ```powershell
    .\Enable-DeleteAudit.ps1 -Paths "D:\","C:\Users" -LogSizeGB 1
    ```
    Do not audit all of `C:\`. System file activity would fill the log.
12. For all PCs in a domain use one GPO: Audit File System (Success), the File System audit entry on the same folders, and a bigger Security log. Then run `gpupdate /force` and check with `auditpol /get /subcategory:"File System"`.
13. If a file is already gone, check the Recycle Bin, **Previous Versions** (needs Shadow Copies), File History, OneDrive or your backup.

## Requirements
- Windows Server 2016 or later (written for Windows Server 2025), or Windows 10/11 for user PCs.
- An Administrator account. Run PowerShell as Administrator.

## License
MIT
