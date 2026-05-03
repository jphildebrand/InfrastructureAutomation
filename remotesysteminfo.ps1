param(
    [string[]]$ComputerName
)

$OutputFile = ".\Hildebrand-Spr2026.txt"

if ($null -eq $ComputerName -or $ComputerName.Count -eq 0) {
    $input = Read-Host "Enter the remote computer name(s), separated by commas"
    $ComputerName = $input -split ',' | ForEach-Object { $_.Trim() }
}

# Clear the output file if it already exists
if (Test-Path $OutputFile) { Remove-Item $OutputFile }

foreach ($Computer in $ComputerName) {

    "########################################################" | Tee-Object -FilePath $OutputFile -Append
    " Connecting to: $Computer" | Tee-Object -FilePath $OutputFile -Append
    "########################################################" | Tee-Object -FilePath $OutputFile -Append

    Invoke-Command -ComputerName $Computer -ScriptBlock {

        "================================================"
        " System Information Report for $env:COMPUTERNAME"
        "================================================"

        # 1. Operating System Information
        "`n--- 1. Operating System ---"
        Get-CimInstance Win32_OperatingSystem | Format-Table Caption, BuildNumber, Version -AutoSize | Out-String

        # 2. Processor Information
        "`n--- 2. Processor ---"
        Get-CimInstance Win32_Processor | Format-Table DeviceID, Name, MaxClockSpeed -AutoSize | Out-String

        # 3. IP Address Configuration (filtering out adapters with no IP address)
        "`n--- 3. IP Address Configuration ---"
        Get-CimInstance Win32_NetworkAdapterConfiguration | Where-Object { $_.IPAddress -ne $null } | Format-Table IPAddress, IPSubnet, DefaultIPGateway, DHCPEnabled -AutoSize | Out-String

        # 4. DNS Client Server Address
        "`n--- 4. DNS Client Server Address ---"
        Get-DnsClientServerAddress | Format-Table ServerAddresses -AutoSize | Out-String

        # 5. System Memory in GB
        "`n--- 5. System Memory ---"
        Get-CimInstance Win32_PhysicalMemory | Format-Table @{Name='CapacityGB';Expression={$_.Capacity / 1GB}} -AutoSize | Out-String

        # 6. Free Space on C: Drive in GB
        "`n--- 6. C: Drive Free Space ---"
        Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'" | Format-Table @{Name='FreeSpaceGB';Expression={[math]::Round($_.FreeSpace / 1GB, 2)}} -AutoSize | Out-String

        # 7. Last Bootup Date/Time
        "`n--- 7. Last Boot Time ---"
        Get-CimInstance Win32_OperatingSystem | Format-Table CSName, LastBootUpTime -AutoSize | Out-String

        # 8. Last User Login Date & Time
        "`n--- 8. Last User Login ---"
        Get-LocalUser | Format-Table Name, LastLogon -AutoSize | Out-String

        # 9. All User Accounts
        "`n--- 9. User Accounts ---"
        Get-LocalUser | Format-Table Name -AutoSize | Out-String

        # 10. All Installed Applications
        "`n--- 10. Installed Applications ---"
        Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*,
                         HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* |
            Where-Object { $_.DisplayName } |
            Sort-Object DisplayName |
            Format-Table DisplayName, Publisher, DisplayVersion -AutoSize | Out-String

    } | Tee-Object -FilePath $OutputFile -Append
}

Write-Host "`nReport saved to: $OutputFile" -ForegroundColor Green
