# Общие функции. Совместимость: Windows PowerShell 5.1 и PowerShell 7.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RtkConfig {
    $path = Join-Path (Split-Path -Parent $PSScriptRoot) 'config\vm.json'
    Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Get-VBoxPath {
    $candidate = Join-Path $env:ProgramFiles 'Oracle\VirtualBox\VBoxManage.exe'
    if (Test-Path -LiteralPath $candidate) { return $candidate }
    $command = Get-Command VBoxManage.exe -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    throw 'VBoxManage.exe не найден. Установите VirtualBox; компоненты автоматически не переустанавливаются.'
}

function Invoke-VBox {
    param([Parameter(Mandatory=$true)][string[]]$Arguments, [switch]$SuppressErrorDetails,
          [switch]$AllowEmptySnapshotList)
    $oldPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = @(& (Get-VBoxPath) @Arguments 2>&1 | ForEach-Object { "$_" })
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $oldPreference }
    if ($code -ne 0) {
        # VirtualBox 7.2 возвращает код 1 для корректного пустого списка снимков.
        # Исключение ограничено точной командой и единственным известным ответом.
        if ($AllowEmptySnapshotList -and $code -eq 1 -and $Arguments.Count -eq 4 -and
            $Arguments[0] -ceq 'snapshot' -and $Arguments[2] -ceq 'list' -and
            $Arguments[3] -ceq '--machinereadable' -and
            ($output -join "`n").Trim() -ceq 'This machine does not have any snapshots') { return @() }
        if ($SuppressErrorDetails) { throw "VBoxManage завершился с кодом $code. Вывод скрыт, поскольку операция связана с учётными данными." }
        throw "VBoxManage ($($Arguments[0])) завершился с кодом ${code}: $($output -join [Environment]::NewLine)"
    }
    return $output
}

function ConvertFrom-VBoxInfo {
    param([string[]]$Lines)
    $result = @{}
    foreach ($line in $Lines) {
        if ($line -match '^([^=]+)="(.*)"$') { $result[$Matches[1].Trim('"')] = $Matches[2] -replace '\\"','"' -replace '\\\\','\' }
        elseif ($line -match '^([^=]+)=(.*)$') { $result[$Matches[1].Trim('"')] = $Matches[2] }
    }
    return $result
}

function Get-VmInfo {
    param([string]$Name)
    ConvertFrom-VBoxInfo -Lines @(Invoke-VBox -Arguments @('showvminfo', $Name, '--machinereadable'))
}

function Test-VmExists {
    param([string]$Name)
    $pattern = '^"' + [regex]::Escape($Name) + '"\s+\{[a-fA-F0-9-]+\}$'
    $lines = @(Invoke-VBox -Arguments @('list','vms'))
    return [bool](@($lines | Where-Object { $_ -match $pattern }).Count)
}

function Assert-ManagedVm {
    param($Config)
    $info = Get-VmInfo -Name $Config.Name
    $expectedPath = Join-Path (Join-Path $Config.BaseFolder $Config.Name) ($Config.Name + '.vbox')
    if (-not [string]::Equals([IO.Path]::GetFullPath($info['CfgFile']), [IO.Path]::GetFullPath($expectedPath), [StringComparison]::OrdinalIgnoreCase)) {
        throw "Имя $($Config.Name) занято ВМ в другом каталоге. Существующая ВМ не изменена."
    }
    $marker = @(Invoke-VBox -Arguments @('getextradata',$Config.Name,'RTK/ManagedBy')) -join "`n"
    if ($marker -ne "Value: $($Config.ManagedMarker)") { throw 'ВМ не имеет метки владельца комплекта развёртывания. Автоматическое изменение запрещено.' }
    return $info
}

function Find-RtkIso {
    param($Config,[string]$IsoPath)
    if ($IsoPath) {
        $file = Get-Item -LiteralPath $IsoPath -ErrorAction Stop
        if ($file.PSIsContainer -or $file.Name -ne $Config.IsoFileName) { throw "Ожидается файл $($Config.IsoFileName)." }
        return $file.FullName
    }
    # Только известные каталоги. Полное сканирование дисков и сетевых ресурсов не выполняется.
    $directories = @((Join-Path $env:USERPROFILE 'Downloads'), (Join-Path $env:USERPROFILE 'Desktop'),
        (Join-Path $Config.LabRoot 'ISO'), $PSScriptRoot, (Split-Path -Parent $PSScriptRoot))
    $shellKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
    try {
        $downloads = (Get-ItemProperty -LiteralPath $shellKey -Name '{374DE290-123F-4565-9164-39C4925E467B}').'{374DE290-123F-4565-9164-39C4925E467B}'
        if ($downloads) { $directories += [Environment]::ExpandEnvironmentVariables($downloads) }
    } catch { Write-Verbose 'Перенаправленный каталог Downloads не найден в реестре.' }
    $found = @($directories | Select-Object -Unique | ForEach-Object {
        $candidate = Join-Path $_ $Config.IsoFileName
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { (Get-Item -LiteralPath $candidate).FullName }
    } | Select-Object -Unique)
    if ($found.Count -eq 0) { throw "ISO не найден в Downloads/Desktop/C:\RTK_LAB\ISO. Укажите -IsoPath полный_путь." }
    if ($found.Count -gt 1) { throw "Найдено несколько ISO. Укажите -IsoPath: $($found -join ', ')" }
    return $found[0]
}

function Assert-RtkIso {
    param($Config,[string]$Path)
    Write-Host 'Проверка SHA-256 ISO; чтение около 4,5 ГиБ.'
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $Config.IsoSHA256) { throw "Контрольная сумма ISO не совпала. Получено $actual. Установка не начата." }
    return $actual
}

function Get-RtkFreeMemoryMB {
    try { return [int64]((Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).FreePhysicalMemory / 1024) }
    catch { throw 'Невозможно определить доступную ОЗУ через CIM. Запуск ВМ отменён; повторите в обычной локальной PowerShell вне ограниченной среды.' }
}

function Assert-RtkStartMemory {
    param($Config)
    $free = Get-RtkFreeMemoryMB
    $required = [int64]$Config.MemoryMB + [int64]$Config.StartMemoryReserveMB
    if ($free -lt $required) { throw "Доступно $free МиБ ОЗУ; запуск требует минимум $required МиБ (ВМ + резерв Windows). Закройте ненужные приложения и повторите запуск. ВМ оставлена выключенной." }
}

function Assert-RtkConfiguration {
    param($Config,$Info)
    $checks = @{
        memory = [string]$Config.MemoryMB; cpus = [string]$Config.CPUs; vram = [string]$Config.VRAMMB
        graphicscontroller = $Config.GraphicsController; firmware = $Config.Firmware; nic1 = $Config.Network
    }
    foreach ($key in $checks.Keys) {
        if (-not [string]::Equals([string]$Info[$key],[string]$checks[$key],[StringComparison]::OrdinalIgnoreCase)) {
            throw "Конфигурация управляемой ВМ отличается: $key=$($Info[$key]), требуется $($checks[$key]). Автоматически настройки не исправлены."
        }
    }
    [xml]$definition = Get-Content -LiteralPath $Info['CfgFile'] -Raw -Encoding UTF8
    $machine = $definition.SelectSingleNode('/*[local-name()="VirtualBox"]/*[local-name()="Machine"]')
    if (-not $machine -or $machine.GetAttribute('OSType') -ne $Config.OSType) { throw 'Тип гостевой ОС в .vbox не совпадает с Ubuntu22_LTS_64 (Ubuntu 22.04 LTS).' }
    $expectedDisk = [IO.Path]::GetFullPath((Join-Path (Join-Path $Config.BaseFolder $Config.Name) ($Config.Name + '.vdi')))
    if (-not $Info.ContainsKey('SATA-0-0')) { throw 'Основной SATA-диск не подключён.' }
    # После снимка подключён differencing VDI. Проверяется вся цепочка до нашего исходного VDI.
    $currentMedium = $Info['SATA-0-0']
    $vmPrefix = [IO.Path]::GetDirectoryName($expectedDisk).TrimEnd('\') + '\'
    $visited = New-Object 'Collections.Generic.HashSet[string]'
    $foundRoot = $false
    for ($depth=0; $depth -lt 64; $depth++) {
        $medium = @(Invoke-VBox -Arguments @('showmediuminfo','disk',$currentMedium)) -join "`n"
        if ($medium -notmatch '(?m)^Storage format:\s+VDI\s*$' -or $medium -notmatch ('(?m)^Capacity:\s+' + $Config.DiskMB + '\s+MBytes\s*$') -or $medium -notmatch '(?m)^Format variant:\s+(dynamic|differencing)\b') {
            throw 'Ожидается исходный динамический VDI и его разностные диски объёмом 102400 МиБ.'
        }
        $variant = $Matches[1]
        if ($medium -notmatch '(?m)^Location:\s+(.+?)\s*$') { throw 'Не удалось прочитать расположение VDI.' }
        $location = [IO.Path]::GetFullPath($Matches[1])
        if (-not $location.StartsWith($vmPrefix,[StringComparison]::OrdinalIgnoreCase)) { throw 'VDI находится вне собственного каталога VM1. Диски не изменены.' }
        if ($medium -notmatch '(?m)^UUID:\s+([0-9a-fA-F-]+)\s*$') { throw 'Не удалось прочитать UUID VDI.' }
        $mediumUuid = $Matches[1]
        if (-not $visited.Add($mediumUuid)) { throw 'Обнаружен цикл в цепочке дисков.' }
        if ($medium -notmatch '(?m)^Parent UUID:\s+(.+?)\s*$') { throw 'Не удалось прочитать родителя VDI.' }
        $parent = $Matches[1]
        if ([string]::Equals($location,$expectedDisk,[StringComparison]::OrdinalIgnoreCase)) {
            if ($parent -ne 'base' -or $variant -cne 'dynamic') { throw 'Ожидаемый исходный VDI не является динамическим базовым диском.' }
            $foundRoot = $true
            break
        }
        if ($variant -cne 'differencing' -or $parent -notmatch '^[0-9a-fA-F-]{36}$') { throw 'Подключённый VDI не является разностным потомком исходного диска VM1.' }
        $currentMedium = $parent
    }
    if (-not $foundRoot) { throw 'Не удалось подтвердить цепочку дисков до исходного VDI VM1.' }
}

function New-RtkReportDirectory {
    param($Config,[string]$ReportDirectory)
    if (-not $ReportDirectory) { $ReportDirectory = Join-Path $Config.LabRoot 'logs\windows' }
    New-Item -ItemType Directory -Path $ReportDirectory -Force | Out-Null
    return [IO.Path]::GetFullPath($ReportDirectory)
}

function Set-RtkPrivateDirectory {
    param([string]$Path)
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetOwner($sid)
    $acl.SetAccessRuleProtection($true, $false)
    $inherit = [Security.AccessControl.InheritanceFlags]'ContainerInherit,ObjectInherit'
    $propagation = [Security.AccessControl.PropagationFlags]::None
    $allow = [Security.AccessControl.AccessControlType]::Allow
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid,'FullControl',$inherit,$propagation,$allow)))
    $systemSid = New-Object Security.Principal.SecurityIdentifier('S-1-5-18')
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($systemSid,'FullControl',$inherit,$propagation,$allow)))
    Set-Acl -LiteralPath $Path -AclObject $acl
}
