<# Только после приёмки и штатного выключения Ubuntu. Снимок не заменяет резервную копию. #>
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$AcceptanceReport,[string]$ReportDirectory)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-RtkConfig
$reports = New-RtkReportDirectory -Config $config -ReportDirectory $ReportDirectory
$stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
Start-Transcript -LiteralPath (Join-Path $reports ("07_Create_Baseline_${stamp}.log")) | Out-Null
try {
    $reportFile = Get-Item -LiteralPath $AcceptanceReport
    $report = Get-Content -LiteralPath $reportFile.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($report.schema_version -ne 1 -or $report.vm_name -ne $config.Name -or $report.source_commit -ne $config.SourceCommit) { throw 'Отчёт относится к другой схеме, ВМ или версии исходного проекта.' }
    if ($report.automated_passed -cne $true -or $report.overall_passed -cne $true) { throw 'Полная приёмка не пройдена. Одного наличия контейнеров недостаточно.' }
    # PowerShell 7 может преобразовать ISO-строку JSON в DateTime автоматически.
    if ($report.checked_at_utc -is [DateTimeOffset]) { $checked = $report.checked_at_utc }
    elseif ($report.checked_at_utc -is [DateTime]) { $checked = [DateTimeOffset]$report.checked_at_utc }
    else { $checked = [DateTimeOffset]::Parse($report.checked_at_utc,[Globalization.CultureInfo]::InvariantCulture) }
    $age = [DateTimeOffset]::UtcNow - $checked.ToUniversalTime()
    if ($age.TotalHours -gt 24 -or $age.TotalMinutes -lt -5) { throw 'Отчёт должен быть не старше 24 часов и не датирован будущим временем.' }
    if (-not $report.run_id) { throw 'В отчёте отсутствует идентификатор запуска.' }
    $info = Assert-ManagedVm -Config $config
    Assert-RtkConfiguration -Config $config -Info $info
    $expectedUuid = $info['hardwareuuid']
    if (-not $expectedUuid) { $expectedUuid = $info['UUID'] }
    if ([Guid]$report.vm_uuid -ne [Guid]$expectedUuid) { throw 'UUID гостевой системы не совпадает с UUID данной ВМ.' }
    foreach ($check in @('telemetry_apm','nominal_mission','kos_security_module')) {
        $manual = $report.manual.$check
        if ($manual.passed -cne $true -or @($manual.evidence).Count -eq 0) { throw "Отсутствует подтверждение оператора: $check." }
        foreach ($item in $manual.evidence) {
            if (-not $item.path -or [IO.Path]::IsPathRooted($item.path) -or $item.path -match '(^|[\\/])\.\.([\\/]|$)') { throw 'Небезопасный путь к подтверждающему файлу.' }
            $evidencePath = [IO.Path]::GetFullPath((Join-Path $reportFile.DirectoryName $item.path))
            $base = $reportFile.DirectoryName.TrimEnd('\') + '\'
            if (-not $evidencePath.StartsWith($base,[StringComparison]::OrdinalIgnoreCase)) { throw 'Подтверждающий файл вне каталога отчёта.' }
            $evidence = Get-Item -LiteralPath $evidencePath
            if ($evidence.PSIsContainer -or $evidence.Length -eq 0 -or ($evidence.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Подтверждающий файл пуст, является каталогом или ссылкой.' }
            if ((Get-FileHash -LiteralPath $evidencePath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $item.sha256) { throw "Не совпала контрольная сумма подтверждения: $($item.path)" }
        }
    }
    $snapshots = @(Invoke-VBox -Arguments @('snapshot',$config.Name,'list','--machinereadable') -AllowEmptySnapshotList)
    if (@($snapshots | Where-Object { $_ -match '^SnapshotName[^=]*="BASELINE_RTK"$' }).Count -gt 0) { Write-Host 'BASELINE_RTK уже существует и не заменён.'; return }
    if ($info['VMState'] -ne 'poweroff') { throw 'Для согласованного снимка штатно выключите Ubuntu. Скрипт не останавливает и не сохраняет состояние включённой ВМ.' }
    $disk = Get-PSDrive -Name ([IO.Path]::GetPathRoot($config.BaseFolder).TrimEnd('\').TrimEnd(':'))
    if ($disk.Free -lt 30GB) { throw 'Для дальнейшего роста снимка нужен запас не менее 30 ГиБ.' }
    $hash = (Get-FileHash -LiteralPath $reportFile.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    $checkedUtc = $checked.UtcDateTime.ToString('o',[Globalization.CultureInfo]::InvariantCulture)
    $description = "Приёмка VM1; commit=$($config.SourceCommit); run=$($report.run_id); report_sha256=$hash; UTC=$checkedUtc"
    Invoke-VBox -Arguments @('snapshot',$config.Name,'take','BASELINE_RTK','--description',$description) | Out-Host
    $receipt = [ordered]@{schema_version=1; created_at_utc=(Get-Date).ToUniversalTime().ToString('o'); vm_uuid=$info['UUID']; snapshot='BASELINE_RTK'; acceptance_sha256=$hash; source_commit=$config.SourceCommit}
    $receipt | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $reports ("baseline_${stamp}.json")) -Encoding UTF8
    Write-Host 'Контрольный снимок BASELINE_RTK создан после проверки отчёта приёмки.'
} finally { Stop-Transcript | Out-Null }
