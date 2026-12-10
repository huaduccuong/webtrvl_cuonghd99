@echo off
rem ==========================================================================
rem  XUAT TOAN BO DATABASE (cau truc + du lieu) RA FILE DE CHUYEN SANG SERVER KHAC
rem
rem  Cach dung:  double-click, hoac:  xuat-db.bat [thu_muc_xuat]
rem  Mac dinh xuat vao thu muc "sql-backup" nam canh thu muc du an
rem  (KHONG nam trong repo, khong bi day len GitHub).
rem
rem  Tao ra 2 file:
rem    TravelSite_<ngay_gio>.bacpac  -> nhap duoc vao SQL Server 2019, 2022, Azure SQL
rem    TravelSite_<ngay_gio>.bak     -> nhanh, giong het 100%, nhung chi khoi phuc
rem                                     duoc tren SQL Server CUNG phien ban hoac MOI HON
rem
rem  Bien moi truong (tuy chon):
rem    SQL_SERVER  (mac dinh localhost)      DB_NAME (mac dinh TravelSite)
rem    SQL_USER / SQL_PASS  -> dung tai khoan SQL; bo trong = dang nhap Windows
rem ==========================================================================
setlocal EnableExtensions
if "%SQL_SERVER%"=="" set "SQL_SERVER=localhost"
if "%DB_NAME%"=="" set "DB_NAME=TravelSite"

set "OUT_DIR=%~1"
if "%OUT_DIR%"=="" set "OUT_DIR=%~dp0..\..\..\..\sql-backup"
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"
for %%I in ("%OUT_DIR%") do set "OUT_DIR=%%~fI"

for /f %%t in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmm"') do set "TS=%%t"
set "BASE=%OUT_DIR%\%DB_NAME%_%TS%"

if "%SQL_USER%"=="" (
  set "SQLCMD_AUTH=-E"
  set "CS_AUTH=Integrated Security=True"
) else (
  set "SQLCMD_AUTH=-U "%SQL_USER%" -P "%SQL_PASS%""
  set "CS_AUTH=User ID=%SQL_USER%;Password=%SQL_PASS%"
)
set "CONN=Server=%SQL_SERVER%;Database=%DB_NAME%;%CS_AUTH%;TrustServerCertificate=True"
set "PATH=%PATH%;%USERPROFILE%\.dotnet\tools;C:\Program Files\dotnet"

echo ==================================================
echo  Xuat database [%DB_NAME%] tren server [%SQL_SERVER%]
echo  Thu muc: %OUT_DIR%
echo ==================================================

rem ---------- 1. File .bacpac (dung SqlPackage) ----------
echo.
echo [1/2] Xuat file .bacpac ...
where sqlpackage >nul 2>nul
if errorlevel 1 (
  echo     Chua co SqlPackage, dang cai bang dotnet tool...
  dotnet tool install -g microsoft.sqlpackage
)
sqlpackage /Action:Export /SourceConnectionString:"%CONN%" /TargetFile:"%BASE%.bacpac"
if errorlevel 1 (
  echo [LOI] Xuat .bacpac that bai.
  set "FAILED=1"
) else (
  echo     OK: %BASE%.bacpac
)

rem ---------- 2. File .bak (BACKUP DATABASE) ----------
echo.
echo [2/2] Xuat file .bak ...
rem SQL Server ghi file bang tai khoan dich vu cua no, nen cap quyen ghi vao thu muc.
for /f "usebackq delims=" %%a in (`sqlcmd -S "%SQL_SERVER%" %SQLCMD_AUTH% -C -h -1 -W -Q "SET NOCOUNT ON; SELECT TOP 1 service_account FROM sys.dm_server_services WHERE servicename LIKE 'SQL Server (%%'"`) do set "SVC=%%a"
if not "%SVC%"=="" icacls "%OUT_DIR%" /grant "%SVC%:(OI)(CI)M" >nul 2>nul
sqlcmd -S "%SQL_SERVER%" %SQLCMD_AUTH% -C -b -Q "BACKUP DATABASE [%DB_NAME%] TO DISK = N'%BASE%.bak' WITH COPY_ONLY, INIT, CHECKSUM, STATS = 25"
if errorlevel 1 (
  echo [LOI] Xuat .bak that bai. Neu SQL Server o may khac, bo qua buoc nay va dung file .bacpac.
  set "FAILED=1"
) else (
  echo     OK: %BASE%.bak
)

echo.
if "%FAILED%"=="1" (
  echo ===== XONG, NHUNG CO BUOC BI LOI - xem thong bao o tren =====
) else (
  echo ===== XUAT XONG =====
)
dir /b "%BASE%.*" 2>nul
echo.
echo Mang file .bacpac sang server moi roi chay:  nhap-db.bat "duong_dan_file"
if "%~1"=="" pause
endlocal
