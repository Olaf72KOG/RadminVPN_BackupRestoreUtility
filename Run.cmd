@echo off
setlocal

::
:: Copyright (C) 2024 Marc Lecha Blesa
::
:: Это бесплатная программа: вы можете распространять и/или изменять её
:: на условиях GNU General Public License, опубликованной Free Software Foundation.
::

title Утилита резервного копирования RadminVPN
chcp 65001 >nul
set "SCRIPT_DIR=%~dp0"
set "PSEXEC_PATH=%SCRIPT_DIR%tools\PsExec64.exe"
set "SCRIPT_PATH=%SCRIPT_DIR%tools\backup_radminvpn.ps1"
set "SCRIPT_DOWNLOAD=%SCRIPT_DIR%tools\download_psexec.bat"
set "ACTION="

:Menu
cls
echo ========================================
echo  Резервное копирование RadminVPN
echo ========================================
echo.
echo 1. Создать новую резервную копию
echo 2. Восстановить существующую
echo 0. Выйти
echo.
choice /c:120 /n /m "Выберите действие: "
if errorlevel 3 goto Exit
if errorlevel 2 set "ACTION=restore" && goto Prepare
if errorlevel 1 set "ACTION=backup" && goto Prepare

:Prepare
if not exist "%PSEXEC_PATH%" (
    call :DownloadPsExec
    if not exist "%PSEXEC_PATH%" goto Exit
)

net session >nul 2>&1
if errorlevel 1 (
    call :RequestAdmin
    goto Exit
)

call :RunPsExec
if errorlevel 1 (
    echo.
    echo Ошибка: не удалось выполнить PsExec.
    pause
)
goto Menu

:DownloadPsExec
echo.
echo Не найден файл PsExec64.exe: %PSEXEC_PATH%
echo.
choice /c:12 /n /m "Скачать PsExec сейчас? 1 - Да, 2 - Нет"
if errorlevel 2 (
    echo PsExec недоступен. Действие отменено.
    pause
    exit /b 1
)

echo Загрузка PsExec...
set "CALL_INDICATOR=1"
call "%SCRIPT_DOWNLOAD%"
set "CALL_INDICATOR="

if not exist "%PSEXEC_PATH%" (
    echo Ошибка: не удалось скачать или установить PsExec64.exe.
    pause
    exit /b 1
)
exit /b 0

:RunPsExec
"%PSEXEC_PATH%" -i -s powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_PATH%" -Mode %ACTION%
exit /b

:RequestAdmin
cls
echo Для работы с реестром требуются права администратора.
choice /c:12 /n /m "Запустить программу от имени администратора? 1 - Да, 2 - Нет"
if errorlevel 2 (
    echo.
    echo Действие отменено.
    pause
    exit /b 1
)

echo Set admin = CreateObject("Shell.Application") > "%temp%\admin.vbs"
echo admin.ShellExecute "cmd.exe", "/c ""%~s0""", "", "runas", 1 >> "%temp%\admin.vbs"
"%temp%\admin.vbs"
del /Q "%temp%\admin.vbs"
exit /b 0

:Exit
echo До свидания.
