param(
    [string[]]$ComputerName
)

# If no computer name was passed, ask the user to type one or more
if ($null -eq $ComputerName -or $ComputerName.Count -eq 0) {
    $input = Read-Host "Enter computer name(s) separated by commas"
    $ComputerName = $input -split ',' | ForEach-Object { $_.Trim() }
}

# Set the output file name
$OutputFile = ".\Hildebrand-Spr2026.txt"

# Delete old report if it exists
if (Test-Path $OutputFile) { Remove-Item $OutputFile }

# Loop through each computer
foreach ($Computer in $ComputerName) {

    # Run all commands on the remote computer
    Invoke-Command -ComputerName $Computer -ScriptBlock {

        # 1. OS Info
        "=== 1. Operating System ==="
        Get-CimInstance Win32_OperatingSystem |
            Format-Table Caption, BuildNumber, Version -AutoSize | Out-String

        # 2. Processor Info
        "=== 2. Processor ==="
        Get-CimInstance Win32_Processor |
            Format-Table DeviceID, Name, MaxClockSpeed -AutoSize | Out-String

        # 3. IP Address Config (only adapters that have an IP)
        "=== 3. IP Address Configuration ==="
        Get-CimInstance Win32_NetworkAdapterConfiguration |
            Where-Object { $_.IPAddress -ne $null } |
            Format-Table IPAddress, IPSubnet, DefaultIPGateway, DHCPEnabled -AutoSize | Out-String

        # 4. DNS Server Address
        "=== 4. DNS Client Server Address ==="
        Get-DnsClientServerAddress |
            Format-Table ServerAddresses -AutoSize | Out-String

        # 5. System Memory in GB (divide bytes by 1GB)
        "=== 5. System Memory ==="
        Get-CimInstance Win32_PhysicalMemory |
            Format-Table @{Name='CapacityGB'; Expression={$_.Capacity / 1GB}} -AutoSize | Out-String

        # 6. Free Space on C: in GB
        "=== 6. C: Drive Free Space ==="
        Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'" |
            Format-Table @{Name='FreeSpaceGB'; Expression={[math]::Round($_.FreeSpace / 1GB, 2)}} -AutoSize | Out-String

        # 7. Last Boot Time
        "=== 7. Last Boot Time ==="
        Get-CimInstance Win32_OperatingSystem |
            Format-Table CSName, LastBootUpTime -AutoSize | Out-String

        # 8. Last User Login
        "=== 8. Last User Login ==="
        Get-LocalUser |
            Format-Table Name, LastLogon -AutoSize | Out-String

        # 9. All User Accounts
        "=== 9. User Accounts ==="
        Get-LocalUser |
            Format-Table Name -AutoSize | Out-String

        # 10. Installed Applications
        "=== 10. Installed Applications ==="
        Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*,
                         HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* |
            Where-Object { $_.DisplayName } |
            Sort-Object DisplayName |
            Format-Table DisplayName, Publisher, DisplayVersion -AutoSize | Out-String

    } | Tee-Object -FilePath $OutputFile -Append
}

Write-Host "Report saved to: $OutputFile" -ForegroundColor Green