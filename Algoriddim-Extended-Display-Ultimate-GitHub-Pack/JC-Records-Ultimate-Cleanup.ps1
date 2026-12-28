# JC Records Ultimate Clean Up Tool
# PowerShell script with GUI to clean junk files, caches, logs, histories, and manage startup/services.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$script:LogBox = $null
$script:ProgressBar = $null

function Write-Log {
    param([string]$Message)
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    if ($script:LogBox) {
        $script:LogBox.AppendText("[$timestamp] $Message`r`n")
        $script:LogBox.SelectionStart = $script:LogBox.TextLength
        $script:LogBox.ScrollToCaret()
    }
}

function Test-IsAdmin {
    $currentIdentity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentIdentity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Remove-ItemSafe {
    param(
        [string]$Path,
        [string]$Label
    )
    if ([string]::IsNullOrWhiteSpace($Path)) {
        return
    }
    if (Test-Path $Path) {
        try {
            Remove-Item -Path $Path -Recurse -Force -ErrorAction Stop
            Write-Log "Removed ${Label}: $Path"
        } catch {
            Write-Log "Failed to remove ${Label}: $Path ($($_.Exception.Message))"
        }
    } else {
        Write-Log "Skipped ${Label} (not found): $Path"
    }
}

function Clear-TempFiles {
    Write-Log "Cleaning temp files..."
    Remove-ItemSafe -Path "$env:TEMP\*" -Label "User temp"
    Remove-ItemSafe -Path "$env:WINDIR\Temp\*" -Label "Windows temp"
    Remove-ItemSafe -Path "$env:LOCALAPPDATA\Temp\*" -Label "LocalAppData temp"
}

function Clear-LogFiles {
    Write-Log "Cleaning old log files..."
    $logPaths = @(
        "$env:WINDIR\Logs\*",
        "$env:WINDIR\System32\LogFiles\*",
        "$env:WINDIR\SoftwareDistribution\ReportingEvents.log"
    )
    foreach ($path in $logPaths) {
        Remove-ItemSafe -Path $path -Label "Log files"
    }
}

function Clear-UpdateCache {
    Write-Log "Cleaning Windows Update cache..."
    if (-not (Test-IsAdmin)) {
        Write-Log "Administrator rights required for Windows Update cache cleanup. Skipping."
        return
    }
    $services = "wuauserv", "bits", "cryptsvc"
    foreach ($service in $services) {
        try {
            Stop-Service -Name $service -Force -ErrorAction Stop
            Write-Log "Stopped service: $service"
        } catch {
            Write-Log "Failed to stop service: $service ($($_.Exception.Message))"
        }
    }
    Remove-ItemSafe -Path "$env:WINDIR\SoftwareDistribution\Download\*" -Label "Windows Update downloads"
    Remove-ItemSafe -Path "$env:WINDIR\System32\catroot2\*" -Label "Catroot2"
    foreach ($service in $services) {
        try {
            Start-Service -Name $service -ErrorAction Stop
            Write-Log "Started service: $service"
        } catch {
            Write-Log "Failed to start service: $service ($($_.Exception.Message))"
        }
    }
}

function Clear-EventLogs {
    Write-Log "Clearing event logs..."
    if (-not (Test-IsAdmin)) {
        Write-Log "Administrator rights required for event log cleanup. Skipping."
        return
    }
    try {
        $logs = wevtutil el
        foreach ($log in $logs) {
            wevtutil cl "$log" | Out-Null
        }
        Write-Log "Event logs cleared."
    } catch {
        Write-Log "Failed to clear event logs ($($_.Exception.Message))."
    }
}

function Clear-RecentHistory {
    Write-Log "Clearing Windows recent items and history..."
    Remove-ItemSafe -Path "$env:APPDATA\Microsoft\Windows\Recent\*" -Label "Recent items"
    Remove-ItemSafe -Path "$env:APPDATA\Microsoft\Windows\Recent\AutomaticDestinations\*" -Label "Recent destinations"
    Remove-ItemSafe -Path "$env:APPDATA\Microsoft\Windows\Recent\CustomDestinations\*" -Label "Custom destinations"
}

function Clear-BrowserCaches {
    Write-Log "Cleaning browser caches..."
    $chromePath = "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"
    $edgePath = "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache"
    $firefoxPath = "$env:APPDATA\Mozilla\Firefox\Profiles"

    Remove-ItemSafe -Path "$chromePath\*" -Label "Chrome cache"
    Remove-ItemSafe -Path "$edgePath\*" -Label "Edge cache"

    if (Test-Path $firefoxPath) {
        Get-ChildItem -Path $firefoxPath -Directory | ForEach-Object {
            Remove-ItemSafe -Path "$($_.FullName)\cache2\*" -Label "Firefox cache"
        }
    } else {
        Write-Log "Skipped Firefox cache (profiles not found)."
    }
}

function Clear-OfficeCaches {
    Write-Log "Cleaning Office caches..."
    $officePaths = @(
        "$env:LOCALAPPDATA\Microsoft\Office\16.0\OfficeFileCache\*",
        "$env:LOCALAPPDATA\Microsoft\Office\15.0\OfficeFileCache\*",
        "$env:LOCALAPPDATA\Microsoft\Office\16.0\OfficeFileCache\0\*"
    )
    foreach ($path in $officePaths) {
        Remove-ItemSafe -Path $path -Label "Office cache"
    }
}

function Clear-AppCaches {
    Write-Log "Cleaning app caches..."
    Remove-ItemSafe -Path "$env:LOCALAPPDATA\Microsoft\Windows\INetCache\*" -Label "INetCache"
    Remove-ItemSafe -Path "$env:LOCALAPPDATA\Packages\*\LocalCache\*" -Label "UWP LocalCache"
    Remove-ItemSafe -Path "$env:LOCALAPPDATA\Packages\*\TempState\*" -Label "UWP TempState"
}

function Clear-RecycleBin {
    Write-Log "Emptying recycle bin..."
    try {
        Clear-RecycleBin -Force -ErrorAction Stop
        Write-Log "Recycle bin emptied."
    } catch {
        Write-Log "Failed to empty recycle bin ($($_.Exception.Message))."
    }
}

function Run-DiskCleanup {
    Write-Log "Running Disk Cleanup..."
    try {
        Start-Process -FilePath "cleanmgr.exe" -ArgumentList "/verylowdisk" -Wait
        Write-Log "Disk Cleanup finished."
    } catch {
        Write-Log "Failed to run Disk Cleanup ($($_.Exception.Message))."
    }
}

function Run-Defrag {
    Write-Log "Running drive optimization..."
    if (-not (Test-IsAdmin)) {
        Write-Log "Administrator rights required for defrag. Skipping."
        return
    }
    try {
        Optimize-Volume -DriveLetter C -Defrag -Verbose | Out-Null
        Write-Log "Drive optimization completed."
    } catch {
        Write-Log "Failed to optimize drive ($($_.Exception.Message))."
    }
}

function Disable-NonMicrosoftStartup {
    Write-Log "Disabling non-Microsoft startup items..."
    $backupRoot = "HKCU:\Software\JCRecordsCleanup\DisabledStartup"
    if (-not (Test-Path $backupRoot)) {
        New-Item -Path $backupRoot -Force | Out-Null
    }

    $runKeys = @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"
    )

    foreach ($runKey in $runKeys) {
        if (Test-Path $runKey) {
            $entries = Get-ItemProperty -Path $runKey
            foreach ($property in $entries.PSObject.Properties) {
                if ($property.Name -in "PSPath", "PSParentPath", "PSChildName", "PSDrive", "PSProvider") {
                    continue
                }
                $value = $property.Value
                if ($value -and $value -notmatch "Microsoft" -and $value -notmatch "\\Windows\\") {
                    try {
                        New-ItemProperty -Path $backupRoot -Name $property.Name -Value $value -PropertyType String -Force | Out-Null
                        Remove-ItemProperty -Path $runKey -Name $property.Name -ErrorAction Stop
                        Write-Log "Disabled startup item: $($property.Name)"
                    } catch {
                        Write-Log "Failed to disable startup item: $($property.Name) ($($_.Exception.Message))"
                    }
                }
            }
        }
    }

    $startupFolder = [Environment]::GetFolderPath("Startup")
    $startupBackup = "$env:APPDATA\JCRecordsCleanup\StartupBackup"
    if (-not (Test-Path $startupBackup)) {
        New-Item -Path $startupBackup -ItemType Directory -Force | Out-Null
    }

    if (Test-Path $startupFolder) {
        Get-ChildItem -Path $startupFolder | ForEach-Object {
            try {
                Move-Item -Path $_.FullName -Destination $startupBackup -Force
                Write-Log "Moved startup shortcut: $($_.Name)"
            } catch {
                Write-Log "Failed to move startup shortcut: $($_.Name) ($($_.Exception.Message))"
            }
        }
    }
}

function Disable-NonMicrosoftServices {
    Write-Log "Disabling non-Microsoft auto-start services..."
    if (-not (Test-IsAdmin)) {
        Write-Log "Administrator rights required for service changes. Skipping."
        return
    }
    $services = Get-CimInstance Win32_Service | Where-Object { $_.StartMode -eq "Auto" }
    foreach ($service in $services) {
        $path = $service.PathName
        $exePath = $null
        if ($path) {
            $exePath = $path.Trim('"') -split "\s+" | Select-Object -First 1
        }
        $company = $null
        if ($exePath -and (Test-Path $exePath)) {
            try {
                $company = (Get-Item $exePath).VersionInfo.CompanyName
            } catch {
                $company = $null
            }
        }
        if ($company -and $company -match "Microsoft") {
            continue
        }
        if ($path -and $path -match "\\Windows\\") {
            continue
        }
        try {
            Stop-Service -Name $service.Name -Force -ErrorAction Stop
            Set-Service -Name $service.Name -StartupType Disabled -ErrorAction Stop
            Write-Log "Disabled service: $($service.DisplayName)"
        } catch {
            Write-Log "Failed to disable service: $($service.DisplayName) ($($_.Exception.Message))"
        }
    }
}

function Run-SelectedTasks {
    param([System.Collections.Generic.List[System.Windows.Forms.CheckBox]]$Tasks)

    $selected = $Tasks | Where-Object { $_.Checked }
    if (-not $selected) {
        Write-Log "No tasks selected."
        return
    }

    $total = $selected.Count
    $current = 0
    foreach ($task in $selected) {
        $current++
        $script:ProgressBar.Value = [Math]::Floor(($current / $total) * 100)
        Write-Log "Starting: $($task.Text)"
        switch ($task.Tag) {
            "Temp" { Clear-TempFiles }
            "Logs" { Clear-LogFiles }
            "UpdateCache" { Clear-UpdateCache }
            "EventLogs" { Clear-EventLogs }
            "History" { Clear-RecentHistory }
            "Browsers" { Clear-BrowserCaches }
            "Office" { Clear-OfficeCaches }
            "AppCaches" { Clear-AppCaches }
            "RecycleBin" { Clear-RecycleBin }
            "DiskCleanup" { Run-DiskCleanup }
            "Defrag" { Run-Defrag }
            "Startup" { Disable-NonMicrosoftStartup }
            "Services" { Disable-NonMicrosoftServices }
        }
        Write-Log "Finished: $($task.Text)"
    }
    $script:ProgressBar.Value = 100
    Write-Log "All selected tasks completed."
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "JC Records Ultimate Clean Up Tool"
$form.Size = New-Object System.Drawing.Size(960, 720)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false

$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Text = "JC Records Ultimate Clean Up Tool"
$titleLabel.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$titleLabel.AutoSize = $true
$titleLabel.Location = New-Object System.Drawing.Point(20, 20)
$form.Controls.Add($titleLabel)

$taskGroup = New-Object System.Windows.Forms.GroupBox
$taskGroup.Text = "Cleanup Options"
$taskGroup.Size = New-Object System.Drawing.Size(420, 520)
$taskGroup.Location = New-Object System.Drawing.Point(20, 70)
$form.Controls.Add($taskGroup)

$tasks = New-Object System.Collections.Generic.List[System.Windows.Forms.CheckBox]
$taskDefinitions = @(
    @{ Text = "Clear temp files"; Tag = "Temp" },
    @{ Text = "Clear old log files"; Tag = "Logs" },
    @{ Text = "Clear Windows Update cache"; Tag = "UpdateCache" },
    @{ Text = "Clear Windows Event Logs"; Tag = "EventLogs" },
    @{ Text = "Clear recent history"; Tag = "History" },
    @{ Text = "Clear browser caches"; Tag = "Browsers" },
    @{ Text = "Clear Office caches"; Tag = "Office" },
    @{ Text = "Clear app caches"; Tag = "AppCaches" },
    @{ Text = "Empty recycle bin"; Tag = "RecycleBin" },
    @{ Text = "Run Disk Cleanup"; Tag = "DiskCleanup" },
    @{ Text = "Defrag/Optimize drive"; Tag = "Defrag" },
    @{ Text = "Disable non-Microsoft startup items"; Tag = "Startup" },
    @{ Text = "Disable non-Microsoft services"; Tag = "Services" }
)

$y = 30
foreach ($definition in $taskDefinitions) {
    $checkbox = New-Object System.Windows.Forms.CheckBox
    $checkbox.Text = $definition.Text
    $checkbox.Tag = $definition.Tag
    $checkbox.AutoSize = $true
    $checkbox.Location = New-Object System.Drawing.Point(20, $y)
    $taskGroup.Controls.Add($checkbox)
    $tasks.Add($checkbox)
    $y += 35
}

$logGroup = New-Object System.Windows.Forms.GroupBox
$logGroup.Text = "Activity Log"
$logGroup.Size = New-Object System.Drawing.Size(470, 520)
$logGroup.Location = New-Object System.Drawing.Point(460, 70)
$form.Controls.Add($logGroup)

$logBox = New-Object System.Windows.Forms.TextBox
$logBox.Multiline = $true
$logBox.ScrollBars = "Vertical"
$logBox.ReadOnly = $true
$logBox.Size = New-Object System.Drawing.Size(440, 440)
$logBox.Location = New-Object System.Drawing.Point(15, 25)
$logGroup.Controls.Add($logBox)

$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Size = New-Object System.Drawing.Size(440, 20)
$progressBar.Location = New-Object System.Drawing.Point(15, 475)
$progressBar.Minimum = 0
$progressBar.Maximum = 100
$logGroup.Controls.Add($progressBar)

$script:LogBox = $logBox
$script:ProgressBar = $progressBar

$runButton = New-Object System.Windows.Forms.Button
$runButton.Text = "Run Selected"
$runButton.Size = New-Object System.Drawing.Size(130, 35)
$runButton.Location = New-Object System.Drawing.Point(20, 610)
$runButton.Add_Click({
    $runButton.Enabled = $false
    $selectAllButton.Enabled = $false
    $clearAllButton.Enabled = $false
    Run-SelectedTasks -Tasks $tasks
    $runButton.Enabled = $true
    $selectAllButton.Enabled = $true
    $clearAllButton.Enabled = $true
})
$form.Controls.Add($runButton)

$selectAllButton = New-Object System.Windows.Forms.Button
$selectAllButton.Text = "Select All"
$selectAllButton.Size = New-Object System.Drawing.Size(130, 35)
$selectAllButton.Location = New-Object System.Drawing.Point(170, 610)
$selectAllButton.Add_Click({
    foreach ($task in $tasks) {
        $task.Checked = $true
    }
})
$form.Controls.Add($selectAllButton)

$clearAllButton = New-Object System.Windows.Forms.Button
$clearAllButton.Text = "Clear All"
$clearAllButton.Size = New-Object System.Drawing.Size(130, 35)
$clearAllButton.Location = New-Object System.Drawing.Point(320, 610)
$clearAllButton.Add_Click({
    foreach ($task in $tasks) {
        $task.Checked = $false
    }
})
$form.Controls.Add($clearAllButton)

$exitButton = New-Object System.Windows.Forms.Button
$exitButton.Text = "Exit"
$exitButton.Size = New-Object System.Drawing.Size(130, 35)
$exitButton.Location = New-Object System.Drawing.Point(800, 610)
$exitButton.Add_Click({
    $form.Close()
})
$form.Controls.Add($exitButton)

Write-Log "Select cleanup tasks and click 'Run Selected'."
if (-not (Test-IsAdmin)) {
    Write-Log "Tip: Run PowerShell as Administrator for full cleanup capabilities."
}

[void]$form.ShowDialog()
