# Локальная загрузка точного SDK; дистрибутив и образ с ним не публикуются.
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-RtkConfig
$installerDirectory = Join-Path $config.LabRoot 'installers'
$filename = 'KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166_ru.deb'
$downloadUrl = 'https://products.s.kaspersky-labs.com/special/KasperskyOSCommunityEdition/1.3.0.166/multilanguage-1.3.0.166/3936373932307c44454c7c31/KasperskyOS-Community-Edition-RaspberryPi4b-1.3.0.166_ru.deb'
$expectedHash = '5278c35f4085f21e10c9386341d1d8a23795f2ae965a8257e1a4b224ad3dec94'
New-Item -ItemType Directory -Path $installerDirectory -Force | Out-Null
$targetFile = Join-Path $installerDirectory $filename
if (Test-Path -LiteralPath $targetFile) {
    if ((Get-FileHash -LiteralPath $targetFile -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expectedHash) {
        throw 'Существующий SDK имеет другую контрольную сумму. Файл сохранён без изменений.'
    }
    Write-Output 'SDK уже скачан; официальная контрольная сумма совпала.'
    return
}
$temporaryFile = Join-Path $installerDirectory ($filename + '.' + [Guid]::NewGuid().ToString('N') + '.partial')
Write-Output 'Загрузка SDK 1.3.0.166 из официального публичного архива Kaspersky, без отправки форм и регистрации.'
Invoke-WebRequest -UseBasicParsing -Uri $downloadUrl -OutFile $temporaryFile -TimeoutSec 1200
$actualHash = (Get-FileHash -LiteralPath $temporaryFile -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actualHash -ne $expectedHash) { throw 'SHA-256 не совпала. Пакет не допущен к установке; частичный файл оставлен для диагностики.' }
Move-Item -LiteralPath $temporaryFile -Destination $targetFile
$metadata = [ordered]@{
    downloaded_at_utc = (Get-Date).ToUniversalTime().ToString('o')
    filename = $filename
    source_url = $downloadUrl
    bytes = (Get-Item -LiteralPath $targetFile).Length
    sha256 = $actualHash
    official_sha256_matches = $true
    installed_by_this_script = $false
}
$metadata | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $installerDirectory 'sdk-metadata.json') -Encoding UTF8
$metadata | ConvertTo-Json | Write-Output

