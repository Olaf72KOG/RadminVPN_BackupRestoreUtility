<#
Copyright (C) 2024 Marc Lecha Blesa

Это бесплатная программа: вы можете распространять и/или изменять её
на условиях GNU General Public License, опубликованной
Free Software Foundation, либо версии 3 Лицензии, либо (по вашему выбору)
любой более поздней версии.

Эта программа распространяется в надежде, что она будет полезной,
но БЕЗ КАКИХ-ЛИБО ГАРАНТИЙ.
#>

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("backup", "restore")]
    [string]$Mode
)

$configPath = Join-Path -Path $PSScriptRoot -ChildPath "..\config.psd1"

if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    Write-Error "Не найден файл конфигурации '$configPath'."
    Read-Host "Нажмите Enter для выхода"
    exit 1
}

$config = Import-PowerShellDataFile -LiteralPath $configPath
$registryPath = $config.registryPath
$backupPath = [System.IO.Path]::GetFullPath(
    (Join-Path -Path $PSScriptRoot -ChildPath $config.backupPath)
)

function Get-NumericChoice {
    param([string]$Prompt)

    while ($true) {
        $choice = Read-Host $Prompt
        if ($choice -eq "1") { return $true }
        if ($choice -eq "2") { return $false }
        Write-Host "Введите 1 для подтверждения или 2 для отмены."
    }
}

function Use-TemporaryOwnership {
    param(
        [string]$KeyPath,
        [scriptblock]$Action
    )

    if (-not (Test-Path "Registry::$KeyPath")) {
        return & $Action
    }

    $acl = Get-Acl "Registry::$KeyPath"
    $originalOwner = $acl.GetOwner([System.Security.Principal.SecurityIdentifier])

    try {
        $administratorsSid = New-Object System.Security.Principal.SecurityIdentifier(
            "S-1-5-32-544"
        )
        $acl.SetOwner($administratorsSid)
        Set-Acl -Path "Registry::$KeyPath" -AclObject $acl
        return & $Action
    }
    finally {
        if (Test-Path "Registry::$KeyPath") {
            $acl = Get-Acl "Registry::$KeyPath"
            $acl.SetOwner($originalOwner)
            Set-Acl -Path "Registry::$KeyPath" -AclObject $acl
            Write-Host "Исходные права владельца восстановлены."
        }
    }
}

if (-not (Test-Path -LiteralPath $backupPath -PathType Container)) {
    New-Item -ItemType Directory -Path $backupPath | Out-Null
}

if ($Mode -eq "backup") {
    if (-not (Test-Path "Registry::$registryPath")) {
        Write-Error "Ключ реестра не найден: $registryPath"
        Read-Host "Нажмите Enter для выхода"
        exit 1
    }

    $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $backupFilePath = Join-Path -Path $backupPath -ChildPath "RadminVPN_Backup_$timestamp.reg"

    Write-Host "Создание резервной копии..."
    $exportSucceeded = Use-TemporaryOwnership -KeyPath $registryPath -Action {
        $null = & reg.exe export $registryPath $backupFilePath /y
        return ($LASTEXITCODE -eq 0)
    }

    if (-not $exportSucceeded -or -not (Test-Path -LiteralPath $backupFilePath -PathType Leaf)) {
        Write-Error "Не удалось создать резервную копию."
        Read-Host "Нажмите Enter для выхода"
        exit 1
    }

    Write-Host "Резервная копия создана:"
    Write-Host $backupFilePath
    Read-Host "Нажмите Enter для выхода"
    exit 0
}

$backupFiles = Get-ChildItem -LiteralPath $backupPath -Filter "*.reg" -File |
    Sort-Object LastWriteTime -Descending

if ($backupFiles.Count -eq 0) {
    Write-Host "В папке резервных копий не найдено файлов .reg:"
    Write-Host $backupPath
    Read-Host "Нажмите Enter для выхода"
    exit 1
}

Write-Host ""
Write-Host "Доступные резервные копии:"
for ($i = 0; $i -lt $backupFiles.Count; $i++) {
    $number = $i + 1
    Write-Host "$number. $($backupFiles[$i].Name)"
}

$selectedIndex = $null
while ($null -eq $selectedIndex) {
    $selection = Read-Host "Введите номер резервной копии"
    $selectionNumber = 0L
    if ([Int64]::TryParse($selection, [ref]$selectionNumber)) {
        $candidate = $selectionNumber - 1
        if ($candidate -ge 0 -and $candidate -lt $backupFiles.Count) {
            $selectedIndex = [int]$candidate
        }
    }

    if ($null -eq $selectedIndex) {
        Write-Host "Укажите номер из списка."
    }
}

$restoreFile = $backupFiles[$selectedIndex].FullName
Write-Host ""
Write-Host "Будет восстановлен файл:"
Write-Host $restoreFile

if (-not (Get-NumericChoice "Восстановить эту резервную копию? 1 - Да, 2 - Нет")) {
    Write-Host "Восстановление отменено."
    Read-Host "Нажмите Enter для выхода"
    exit 0
}

Write-Host "Восстановление из резервной копии..."
$restoreSucceeded = Use-TemporaryOwnership -KeyPath $registryPath -Action {
    $null = & reg.exe import $restoreFile
    return ($LASTEXITCODE -eq 0)
}

if (-not $restoreSucceeded) {
    Write-Error "Не удалось восстановить резервную копию."
    Read-Host "Нажмите Enter для выхода"
    exit 1
}

Write-Host "Резервная копия успешно восстановлена."
Read-Host "Нажмите Enter для выхода"