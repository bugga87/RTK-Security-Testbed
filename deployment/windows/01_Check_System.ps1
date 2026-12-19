<# Проверка хоста без изменения настроек Windows, VirtualBox и существующих ВМ. #>
[CmdletBinding()]
param([string]$IsoPath,[string]$ReportDirectory,[switch]$SkipIsoHash)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-RtkConfig
$reports = New-RtkReportDirectory -Config $config -ReportDirectory $ReportDirectory
$stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
$log = Join-Path $reports ("01_Check_System_${stamp}.log")
Start-Transcript -LiteralPath $log | Out-Null
$report = [ordered]@{ schema_version=1; checked_at_utc=(Get-Date).ToUniversalTime().ToString('o'); warnings=@(); errors=@() }
try {
    $vbox = Get-VBoxPath
    $report.virtualbox = [ordered]@{ path=$vbox; version=(@(Invoke-VBox -Arguments @('--version')) -join '') }
    $report.existing_vms = @(Invoke-VBox -Arguments @('list','vms'))
    $report.hostinfo = @(Invoke-VBox -Arguments @('list','hostinfo'))
    try {
        $machine = Get-CimInstance Win32_ComputerSystem
        $cpu = @(Get-CimInstance Win32_Processor)
        $os = Get-CimInstance Win32_OperatingSystem
        $report.hardware = [ordered]@{
            manufacturer=$machine.Manufacturer; model=$machine.Model
            physical_memory_bytes=[int64]$machine.TotalPhysicalMemory
            logical_processors=[int]$machine.NumberOfLogicalProcessors
            processors=@($cpu | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,VirtualizationFirmwareEnabled)
            windows=$os.Caption; windows_version=$os.Version; free_memory_mb=[int64]($os.FreePhysicalMemory / 1024)
            hypervisor_present=[bool]$machine.HypervisorPresent
        }
        if ($machine.TotalPhysicalMemory -lt 15GB) { $report.errors += 'Физической ОЗУ меньше 15 ГиБ: заданная ВМ может быть непригодна для запуска.' }
        if ($machine.NumberOfLogicalProcessors -lt $config.CPUs) { $report.errors += 'Логических процессоров меньше заданного числа vCPU.' }
        if (@($cpu | Where-Object { -not $_.VirtualizationFirmwareEnabled }).Count -gt 0 -and -not $machine.HypervisorPresent) {
            $report.errors += 'Аппаратная виртуализация не подтверждена; проверьте UEFI/BIOS. Скрипт настройки безопасности не меняет.'
        }
        if ($report.hardware.free_memory_mb -lt ($config.MemoryMB + $config.StartMemoryReserveMB)) { $report.warnings += 'Доступной ОЗУ недостаточно для безопасного старта 8-ГиБ ВМ. Создать выключенную ВМ можно.' }
    } catch { $report.errors += "CIM недоступен: $($_.Exception.Message)" }
    $drive = Get-PSDrive -Name ([IO.Path]::GetPathRoot($config.BaseFolder).TrimEnd('\').TrimEnd(':'))
    $report.disk = [ordered]@{ drive=$drive.Name; free_bytes=[int64]$drive.Free; required_gib=$config.MinimumFreeDiskGB }
    if ($drive.Free -lt ($config.MinimumFreeDiskGB * 1GB)) { $report.errors += "Недостаточно места: необходимо $($config.MinimumFreeDiskGB) ГиБ с резервом." }
    $iso = Find-RtkIso -Config $config -IsoPath $IsoPath
    $report.iso = [ordered]@{ path=$iso; size_bytes=(Get-Item -LiteralPath $iso).Length; sha256=$null; verified=$false }
    if (-not $SkipIsoHash) { $report.iso.sha256 = Assert-RtkIso -Config $config -Path $iso; $report.iso.verified=$true }
    else { $report.warnings += 'SHA-256 ISO пропущена; это не является проверкой целостности.' }
    # detect не устанавливает ОС. В 7.2.24 наблюдались E_NOTIMPL вместе с IsInstallSupported=on.
    $oldPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $detected = @(& $vbox unattended detect "--iso=$iso" --machine-readable 2>&1 | ForEach-Object { "$_" })
        $detectCode = $LASTEXITCODE
    } finally { $ErrorActionPreference = $oldPreference }
    $report.unattended_detection = [ordered]@{ exit_code=$detectCode; output=$detected }
    if ($detectCode -ne 0 -or @($detected | Where-Object { $_ -match 'error:|E_NOTIMPL' }).Count -gt 0) { $report.warnings += 'Unattended detect дал ошибку/смешанный результат; автоматическая установка требует отдельной проверки.' }
    $report.can_create = ($report.errors.Count -eq 0)
    $report.can_start = ($report.can_create -and $report.Contains('hardware') -and ($report.hardware.free_memory_mb -ge ($config.MemoryMB + $config.StartMemoryReserveMB)))
} catch { $report.errors += $_.Exception.Message; $report.can_create=$false; $report.can_start=$false }
finally {
    $target = Join-Path $reports ("system_${stamp}.json")
    $report | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $target -Encoding UTF8
    $report | ConvertTo-Json -Depth 10 | Write-Host
    Write-Host "Отчёт: $target"
    Stop-Transcript | Out-Null
}
if (-not $report.can_create) { throw 'Проверка системы выявила блокирующие ошибки. См. JSON и журнал.' }
