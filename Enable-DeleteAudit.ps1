<#
.SYNOPSIS
  Enables file-delete auditing on a Windows file server or PC.
.EXAMPLE
  .\Enable-DeleteAudit.ps1 -Paths "D:\Shares\Data" -LogSizeGB 2
  .\Enable-DeleteAudit.ps1 -Paths "D:\","C:\Users" -LogSizeGB 1     # user PC
#>
#Requires -RunAsAdministrator
param(
    [Parameter(Mandatory)][string[]]$Paths,
    [int]$LogSizeGB = 2
)

auditpol /set /subcategory:"File System" /success:enable /failure:enable | Out-Null

foreach ($p in $Paths) {
    $acl  = Get-Acl $p -Audit
    $rule = New-Object System.Security.AccessControl.FileSystemAuditRule(
        "Everyone", "Delete,DeleteSubdirectoriesAndFiles",
        "ContainerInherit,ObjectInherit", "None", "Success")
    $acl.AddAuditRule($rule)
    Set-Acl $p $acl
    Write-Host "Audit rule set on $p"
}

wevtutil sl Security /ms:($LogSizeGB * 1GB)
Write-Host "Security log size set to $LogSizeGB GB"
auditpol /get /subcategory:"File System"
