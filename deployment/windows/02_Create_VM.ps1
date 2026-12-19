<# Создаёт только собственную VM1. Установку ОС не объявляет завершённой. #>
[CmdletBinding()]
param(
    [string]$IsoPath,
    [switch]$Start,
    [ValidateSet('headless','gui')][string]$Frontend='gui',
    [switch]$Unattended,
    [ValidatePattern('^[a-z][a-z0-9_-]{0,30}$')][string]$GuestUser='rtk',
    [Security.SecureString]$GuestPassword,
    [string]$ReportDirectory
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-RtkConfig
$reports = New-RtkReportDirectory -Config $config -ReportDirectory $ReportDirectory
$stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
Start-Transcript -LiteralPath (Join-Path $reports ("02_Create_VM_${stamp}.log")) | Out-Null
$result = [ordered]@{ schema_version=1; checked_at_utc=(Get-Date).ToUniversalTime().ToString('o'); vm_name=$config.Name; created=$false; ubuntu_installed_verified=$false; started=$false; success=$false }
try {
    $iso = Find-RtkIso -Config $config -IsoPath $IsoPath
    $result.iso_sha256 = Assert-RtkIso -Config $config -Path $iso
    $version = @(Invoke-VBox -Arguments @('--version')) -join ''
    if ($version -notmatch '^7\.2\.') { throw "Ожидается VirtualBox 7.2.x; обнаружен $version. Синтаксис Unattended других версий не проверен." }
    $result.virtualbox_version = $version
    $vmFolder = Join-Path $config.BaseFolder $config.Name
    $diskPath = Join-Path $vmFolder ($config.Name + '.vdi')
    $createdNow = $false
    if (Test-VmExists -Name $config.Name) {
        $info = Assert-ManagedVm -Config $config
        $complete = @(Invoke-VBox -Arguments @('getextradata',$config.Name,'RTK/Configured')) -join "`n"
        if ($complete -eq 'Value: 1') {
            Assert-RtkConfiguration -Config $config -Info $info
            Write-Host 'Управляемая ВМ уже создана. Настройки и диски не меняются.'
        } elseif ($info['VMState'] -ne 'poweroff') { throw 'Незавершённая конфигурация обнаружена у включённой ВМ. Остановите её штатно и проведите диагностику.' }
    } else {
        if (Test-Path -LiteralPath $vmFolder) {
            if (@(Get-ChildItem -LiteralPath $vmFolder -Force).Count -gt 0) { throw "Каталог $vmFolder уже содержит файлы. Содержимое не изменено." }
        }
        $drive = Get-PSDrive -Name ([IO.Path]::GetPathRoot($config.BaseFolder).TrimEnd('\').TrimEnd(':'))
        if ($drive.Free -lt ($config.MinimumFreeDiskGB * 1GB)) { throw "Требуется не менее $($config.MinimumFreeDiskGB) ГиБ свободного места." }
        $cpu = Get-CimInstance Win32_Processor
        $machine = Get-CimInstance Win32_ComputerSystem
        if ($machine.TotalPhysicalMemory -lt 15GB -or $machine.NumberOfLogicalProcessors -lt $config.CPUs) { throw 'Параметры оборудования недостаточны для заданной ВМ.' }
        if (-not $machine.HypervisorPresent -and @($cpu | Where-Object { $_.VirtualizationFirmwareEnabled }).Count -eq 0) { throw 'Аппаратная виртуализация не подтверждена. Настройки Windows не изменены.' }
        New-Item -ItemType Directory -Path $config.BaseFolder -Force | Out-Null
        Invoke-VBox -Arguments @('createvm','--name',$config.Name,'--ostype',$config.OSType,'--basefolder',$config.BaseFolder,'--register') | Out-Host
        Invoke-VBox -Arguments @('setextradata',$config.Name,'RTK/ManagedBy',$config.ManagedMarker) | Out-Host
        $result.created=$true; $createdNow=$true
        $info = Assert-ManagedVm -Config $config
        $complete = ''
    }
    if ($complete -ne 'Value: 1') {
        Invoke-VBox -Arguments @('modifyvm',$config.Name,'--cpus',"$($config.CPUs)",'--memory',"$($config.MemoryMB)",'--vram',"$($config.VRAMMB)",
            '--graphicscontroller',$config.GraphicsController,'--firmware','bios','--ioapic','on','--nic1','nat','--cable-connected1','on',
            '--boot1','disk','--boot2','dvd','--boot3','none','--boot4','none','--accelerate-3d','off','--rtc-use-utc','on') | Out-Host
        $info = Get-VmInfo -Name $config.Name
        if (-not $info.ContainsKey('storagecontrollername0')) {
            Invoke-VBox -Arguments @('storagectl',$config.Name,'--name','SATA','--add','sata','--controller','IntelAhci','--portcount','2','--bootable','on') | Out-Host
        } elseif ($info['storagecontrollername0'] -ne 'SATA') { throw 'Неожиданный контроллер хранения; автоматическое исправление отменено.' }
        if (-not (Test-Path -LiteralPath $diskPath)) {
            Invoke-VBox -Arguments @('createmedium','disk','--filename',$diskPath,'--size',"$($config.DiskMB)",'--format','VDI','--variant','Standard') | Out-Host
        }
        # Файл мог остаться только от предыдущего прерванного запуска в нашем каталоге.
        $diskInfo = @(Invoke-VBox -Arguments @('showmediuminfo','disk',$diskPath)) -join "`n"
        if ($diskInfo -notmatch '(?m)^Storage format:\s+VDI\s*$' -or $diskInfo -notmatch ('(?m)^Capacity:\s+' + $config.DiskMB + '\s+MBytes\s*$')) { throw 'Параметры VDI не совпадают с конфигурацией. Диск не переоформатирован.' }
        Invoke-VBox -Arguments @('storageattach',$config.Name,'--storagectl','SATA','--port','0','--device','0','--type','hdd','--medium',$diskPath) | Out-Host
        Invoke-VBox -Arguments @('storageattach',$config.Name,'--storagectl','SATA','--port','1','--device','0','--type','dvddrive','--medium',$iso) | Out-Host
        Invoke-VBox -Arguments @('setextradata',$config.Name,'RTK/Configured','1') | Out-Host
    }
    $info = Assert-ManagedVm -Config $config
    Assert-RtkConfiguration -Config $config -Info $info
    $result.vm_uuid = $info['UUID']; $result.config_file = $info['CfgFile']; $result.disk_path=$diskPath
    if ($Unattended) {
        # Повторный запуск unattended может заново установить ОС: разрешён только при первом создании.
        if (-not $createdNow) { throw 'Unattended допускается только одновременно с первым созданием пустой ВМ. Существующая установка не перезаписывается; используйте ручной установщик или диагностируйте состояние.' }
        if (-not $GuestPassword) { $GuestPassword = Read-Host 'Введите новый локальный пароль Ubuntu (в репозиторий не записывается)' -AsSecureString }
        if ($GuestPassword.Length -lt 12) { throw 'Для автоматической установки нужен пароль не короче 12 символов.' }
        Write-Host 'Автоматическая установка использует локальные вспомогательные носители. Не публикуйте каталог ВМ и .private.'
        $private = Join-Path $vmFolder '.private'
        Set-RtkPrivateDirectory -Path $private
        $passwordFile = Join-Path $private ('password-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        $pointer = [IntPtr]::Zero
        try {
            $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($GuestPassword)
            [IO.File]::WriteAllText($passwordFile,[Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer),(New-Object Text.UTF8Encoding($false)))
            # Ubiquity выполняет vboxpostinstall вне установленной системы. MY_TARGET задаётся шаблоном VirtualBox.
            $postInstallCommand = '--post-install-command=chroot "${MY_TARGET:-/target}" /bin/sh -c ''usermod -aG sudo ' + $GuestUser + ' && passwd -l root'''
            $unattendedArgs = @('unattended','install',$config.Name,"--iso=$iso","--user=$GuestUser","--user-password-file=$passwordFile",'--full-user-name=RTK Lab',
                '--hostname=vm1-rtk-kos.local','--locale=ru_RU','--country=RU','--time-zone=UTC','--no-install-additions','--no-install-txs',
                "--auxiliary-base-path=$(Join-Path $private 'unattended-')",$postInstallCommand,'--start-vm=none')
            Invoke-VBox -Arguments $unattendedArgs -SuppressErrorDetails | Out-Null
            Invoke-VBox -Arguments @('setextradata',$config.Name,'RTK/UnattendedPrepared','1') | Out-Host
            $result.unattended_prepared=$true
        } finally {
            if ($pointer -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
            if (Test-Path -LiteralPath $passwordFile) { Remove-Item -LiteralPath $passwordFile -Force }
        }
    }
    if ($Start) {
        if ($info['VMState'] -eq 'poweroff') {
            Assert-RtkStartMemory -Config $config
            Invoke-VBox -Arguments @('startvm',$config.Name,'--type',$Frontend) | Out-Host
            $result.started=$true
        } elseif ($info['VMState'] -eq 'running') { Write-Host 'ВМ уже запущена.'; $result.started=$true }
        else { throw "Запуск из состояния $($info['VMState']) автоматически не выполняется." }
    }
    $result.final_info = Get-VmInfo -Name $config.Name
    $result.success=$true
    Write-Host 'Конфигурация VM1 подтверждена. Установленная Ubuntu и работа РТК этим скриптом не проверяются.'
} catch { $result.error=$_.Exception.Message; throw }
finally {
    $target = Join-Path $reports ("create_vm_${stamp}.json")
    $result | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $target -Encoding UTF8
    Write-Host "Отчёт: $target"
    Stop-Transcript | Out-Null
}
