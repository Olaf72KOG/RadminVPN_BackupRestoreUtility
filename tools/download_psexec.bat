@echo off
setlocal

::
:: Copyright (C) 2024 Marc Lecha Blesa
::
:: Это бесплатная программа: вы можете распространять и/или изменять её
:: на условиях GNU General Public License, опубликованной Free Software Foundation.
::

set "PSEXEC_URL=https://download.sysinternals.com/files/PSTools.zip"
set "ZIP_NAME=PSTools.zip"
set "PS_EXEC_FILE=PsExec64.exe"
set "TOOLS_PATH=%~dp0"
set "DOWNLOADER_PATH=%TOOLS_PATH%downloader"
set "DOWNLOADER_PATH_PSEXEC=%DOWNLOADER_PATH%\%PS_EXEC_FILE%"
set "PSEXEC_PATH=%TOOLS_PATH%%PS_EXEC_FILE%"
set "ZIP_PATH=%DOWNLOADER_PATH%\%ZIP_NAME%"

if not exist "%DOWNLOADER_PATH%" (
    mkdir "%DOWNLOADER_PATH%"
)

if exist "%ZIP_PATH%" (
    echo Архив PSTools.zip уже существует в %DOWNLOADER_PATH%. Повторная загрузка не требуется.
) else (
    echo Загрузка PsExec...
    powershell.exe -NoProfile -Command "(New-Object System.Net.WebClient).DownloadFile('%PSEXEC_URL%', '%ZIP_PATH%')"
    if errorlevel 1 (
        echo Ошибка: не удалось скачать PSTools.zip.
        exit /b 1
    )
)

echo Распаковка архива...
powershell.exe -NoProfile -Command "Expand-Archive -LiteralPath '%ZIP_PATH%' -DestinationPath '%DOWNLOADER_PATH%' -Force"
if errorlevel 1 (
    echo Архив повреждён или неполный. Повторная загрузка...
    del /Q "%ZIP_PATH%" >nul 2>&1
    powershell.exe -NoProfile -Command "(New-Object System.Net.WebClient).DownloadFile('%PSEXEC_URL%', '%ZIP_PATH%')"
    if errorlevel 1 (
        echo Ошибка: не удалось повторно скачать PSTools.zip.
        exit /b 1
    )
    powershell.exe -NoProfile -Command "Expand-Archive -LiteralPath '%ZIP_PATH%' -DestinationPath '%DOWNLOADER_PATH%' -Force"
    if errorlevel 1 (
        echo Ошибка: не удалось распаковать загруженный архив.
        exit /b 1
    )
)

if not exist "%DOWNLOADER_PATH_PSEXEC%" (
    echo Ошибка: в распакованном архиве не найден PsExec64.exe.
    exit /b 1
)

move /Y "%DOWNLOADER_PATH_PSEXEC%" "%PSEXEC_PATH%" >nul 2>&1
if not exist "%PSEXEC_PATH%" (
    echo Ошибка: не удалось установить PsExec64.exe.
    exit /b 1
)
echo PsExec64.exe установлен в %PSEXEC_PATH%

choice /c:12 /n /m "Удалить скачанный архив ZIP? 1 - Да, 2 - Нет"
if errorlevel 2 (
    echo Архив ZIP сохранён.
) else (
    del /Q "%ZIP_PATH%" >nul 2>&1
)

echo Загрузка PsExec завершена.

if defined CALL_INDICATOR (
    exit /b 0
)
pause
