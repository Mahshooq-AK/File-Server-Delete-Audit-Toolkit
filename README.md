# File Server Deletion Auditing (Windows Server 2025)

Find out **which user deleted a file** on a Windows file server or user PC.
Deletions are recorded in the Security log as **Event ID 4663** (access: `DELETE`).

> Auditing only records deletions made **after** it is enabled. It is not retroactive.

## Contents
- `Enable-DeleteAudit.ps1` – turns on auditing, sets the folder audit rule, sizes the log
- `Get-DeletedFiles.ps1` – reports who deleted which file

## Quick start (script)
Run in an elevated PowerShell on the file server:
```powershell
.\Enable-DeleteAudit.ps1 -Paths "D:\Shares\Data" -LogSizeGB 2
```

## Manual setup (GUI)

### Step 1 – Enable the audit policy
1. `Win + R` → `secpol.msc`
2. Advanced Audit Policy Configuration → System Audit Policies → Object Access
3. Double-click **Audit File System** → tick **Configure the following audit events** → **Success** and **Failure** → OK

### Step 2 – Audit the shared folder
1. Right-click the folder → Properties → Security → Advanced → **Auditing** (Continue if asked)
2. Add → Select a principal → `Everyone` → Check Names → OK
3. Type: **Success**; Applies to: **This folder, subfolders and files**
4. Show advanced permissions → clear all, tick only **Delete** and **Delete subfolders and files**
5. OK → in Advanced Security Settings click **Apply** → **OK** → OK

Notes:
- The audit entry only logs events. It does **not** grant access; existing (restricted / "Special") permissions are unchanged.
- "Inherited from: None" on permissions is fine; auditing is a separate list.
- If a subfolder has inheritance disabled, tick **Replace all child object auditing entries with inheritable auditing entries from this object** in the Auditing tab.
- Do **not** tick the equivalent "Replace all child object permission entries" box on the Permissions tab.

### Step 3 – Increase the Security log size
Event Viewer → Windows Logs → Security → Properties → Maximum log size `2097152` KB (2 GB).
Or: `wevtutil sl Security /ms:2147483648`

### Step 4 – Test
Create and delete `test-delete.txt` from a client PC. In Event Viewer → Security, filter Event ID `4663`; the event shows **Account Name**, **Object Name**, **Accesses: DELETE**.

> Event 4660 says "object deleted" but has **no file name**. Use 4663, or match 4660 to 4663 by **Handle ID**.

## Find who deleted a file
Event Viewer: Security → Filter Current Log → `4663` → Find (file name) → read the General tab.
Or:
```powershell
.\Get-DeletedFiles.ps1 -Days 30 -Name "filename" | Format-Table -AutoSize
```
A move or rename can also log DELETE. If the file isn't found in the log, search other folders.

## User PCs (local C: / D:)
The event is stored on the PC where the file was, so auditing must be on that PC beforehand:
```powershell
.\Enable-DeleteAudit.ps1 -Paths "D:\","C:\Users" -LogSizeGB 1
```
Do not audit all of `C:\` (system file churn fills the log).

## Deploy to many PCs / servers (Group Policy, domain only)
1. `gpmc.msc` → create and link a GPO to the OU → Edit
2. Computer Config → Policies → Windows Settings → Security Settings → Advanced Audit Policy → Object Access → **Audit File System** → Success (+ Failure on servers)
3. Security Settings → **File System** → Add File (`D:\`, `C:\Users`, or the share path) → Advanced → Auditing → Add: `Everyone`, Success, This folder/subfolders/files, **Delete** + **Delete subfolders and files** → Propagate to subfolders and files. Leave the Permissions list unchanged.
4. Security Settings → Event Log → Maximum security log size (e.g. `1048576` KB)
5. On targets: `gpupdate /force`, then `auditpol /get /subcategory:"File System"`

Workgroup PCs: run `Enable-DeleteAudit.ps1` on each (e.g. via `Invoke-Command`).

## Recovering a deleted file
Recycle Bin (not used for network deletes) → Previous Versions (needs Shadow Copies) → File History / OneDrive / backup.
