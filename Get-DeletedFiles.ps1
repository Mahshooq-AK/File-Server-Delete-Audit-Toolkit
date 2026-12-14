<#
.SYNOPSIS
  Lists who deleted files (Security log, Event ID 4663, DELETE access).
.EXAMPLE
  .\Get-DeletedFiles.ps1 -Days 3 -Name "invoice" | Format-Table -AutoSize
  .\Get-DeletedFiles.ps1 -Days 30 | Export-Csv C:\deleted-files.csv -NoTypeInformation
#>
#Requires -RunAsAdministrator
param([int]$Days = 7, [string]$Name = "*")

Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4663; StartTime=(Get-Date).AddDays(-$Days)} |
ForEach-Object {
    $x = [xml]$_.ToXml(); $d = @{}
    $x.Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
    if ($d.AccessMask -eq '0x10000' -and $d.ObjectName -like "*$Name*") {
        [pscustomobject]@{
            Time    = $_.TimeCreated
            User    = "$($d.SubjectDomainName)\$($d.SubjectUserName)"
            File    = $d.ObjectName
            Process = $d.ProcessName
        }
    }
} | Sort-Object Time -Descending
