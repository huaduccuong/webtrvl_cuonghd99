@echo off
rem ==========================================================================
rem  NHAP DATABASE TU FILE .bacpac HOAC .bak VAO MOT SQL SERVER (server moi)
rem
rem  Cach dung:
rem    nhap-db.bat "D:\sql-backup\TravelSite_20261210_0830.bacpac"
rem    nhap-db.bat "file.bacpac" ten_server ten_database
rem  Hoac keo-tha file .bacpac/.bak vao file nhap-db.bat nay.
rem
rem  Dang nhap: mac dinh tai khoan Windows. Muon dung tai khoan SQL (vd Azure):
rem    set SQL_USER=ten_dang_nhap
rem    set SQL_PASS=mat_khau
rem    nhap-db.bat "file.bacpac" tenserver.database.windows.net TravelSite
rem
rem  Database dich phai CHUA TON TAI (script khong ghi de du lieu dang co).
rem ==========================================================================
setlocal EnableExtensions
set "SRC=%~f1"
set "SQL_SERVER=%~2"
set "DB_NAME=%~3"

if "%SRC%"=="" set /p "SRC=Duong dan file .bacpac hoac .bak: "
for %%I in ("%SRC%") do (set "SRC=%%~fI" & set "EXT=%%~xI")
if not exist "%SRC%" ( echo [LOI] Khong thay file: %SRC% & goto :end )
if "%SQL_SERVER%"=="" set /p "SQL_SERVER=Ten server [Enter = localhost]: "
if "%SQL_SERVER%"=="" set "SQL_SERVER=localhost"
if "%DB_NAME%"=="" set /p "DB_NAME=Ten database moi [Enter = TravelSite]: "
if "%DB_NAME%"=="" set "DB_NAME=TravelSite"

if "%SQL_USER%"=="" (
  set "SQLCMD_AUTH=-E"
  set "CS_AUTH=Integrated Security=True"
) else (
  set "SQLCMD_AUTH=-U "%SQL_USER%" -P "%SQL_PASS%""
  set "CS_AUTH=User ID=%SQL_USER%;Password=%SQL_PASS%"
)
set "PATH=%PATH%;%USERPROFILE%\.dotnet\tools;C:\Program Files\dotnet"

echo ==================================================
echo  Nhap %SRC%
echo  vao database [%DB_NAME%] tren server [%SQL_SERVER%]
echo ==================================================

if /i "%EXT%"==".bacpac" goto :bacpac
if /i "%EXT%"==".bak" goto :bak
echo [LOI] Chi ho tro file .bacpac hoac .bak
goto :end

:bacpac
where sqlpackage >nul 2>nul
if errorlevel 1 (
  echo Chua co SqlPackage, dang cai bang dotnet tool...
  dotnet tool install -g microsoft.sqlpackage
  if errorlevel 1 (
    echo [LOI] Khong cai duoc SqlPackage. Cai .NET SDK, hoac tai SqlPackage tai https://aka.ms/sqlpackage-windows
    goto :end
  )
)
sqlpackage /Action:Import /SourceFile:"%SRC%" /TargetConnectionString:"Server=%SQL_SERVER%;Database=%DB_NAME%;%CS_AUTH%;TrustServerCertificate=True"
if errorlevel 1 ( echo [LOI] Nhap that bai. & goto :end )
goto :ok

:bak
rem SQL Server doc file bang tai khoan dich vu cua no -> cap quyen doc thu muc chua file.
for %%I in ("%SRC%") do set "SRC_DIR=%%~dpI"
for /f "usebackq delims=" %%a in (`sqlcmd -S "%SQL_SERVER%" %SQLCMD_AUTH% -C -h -1 -W -Q "SET NOCOUNT ON; SELECT TOP 1 service_account FROM sys.dm_server_services WHERE servicename LIKE 'SQL Server (%%'"`) do set "SVC=%%a"
if not "%SVC%"=="" icacls "%SRC_DIR:~0,-1%" /grant "%SVC%:(OI)(CI)RX" >nul 2>nul
sqlcmd -S "%SQL_SERVER%" %SQLCMD_AUTH% -C -b -v SRC="%SRC%" DB="%DB_NAME%" -Q "SET NOCOUNT ON; IF DB_ID(N'$(DB)') IS NOT NULL THROW 50000, N'Database $(DB) da ton tai, hay chon ten khac.', 1; DECLARE @files TABLE (LogicalName nvarchar(128), PhysicalName nvarchar(260), [Type] char(1), FileGroupName nvarchar(128), Size numeric(20,0), MaxSize numeric(20,0), FileId bigint, CreateLSN numeric(25,0), DropLSN numeric(25,0), UniqueId uniqueidentifier, ReadOnlyLSN numeric(25,0), ReadWriteLSN numeric(25,0), BackupSizeInBytes bigint, SourceBlockSize int, FileGroupId int, LogGroupGUID uniqueidentifier, DifferentialBaseLSN numeric(25,0), DifferentialBaseGUID uniqueidentifier, IsReadOnly bit, IsPresent bit, TDEThumbprint varbinary(32), SnapshotUrl nvarchar(360)); INSERT @files EXEC (N'RESTORE FILELISTONLY FROM DISK = N''$(SRC)'''); DECLARE @data nvarchar(400) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS nvarchar(400)), @log nvarchar(400) = CAST(SERVERPROPERTY('InstanceDefaultLogPath') AS nvarchar(400)), @sql nvarchar(max) = N'RESTORE DATABASE [$(DB)] FROM DISK = N''$(SRC)'' WITH CHECKSUM, STATS = 25'; SELECT @sql += N', MOVE N''' + LogicalName + N''' TO N''' + CASE WHEN [Type] = 'L' THEN @log ELSE @data END + N'$(DB)' + CASE WHEN [Type] = 'L' THEN N'_log.ldf' WHEN FileId = 1 THEN N'.mdf' ELSE N'_' + CAST(FileId AS nvarchar(10)) + N'.ndf' END + N'''' FROM @files; EXEC (@sql);"
if errorlevel 1 (
  echo [LOI] Khoi phuc .bak that bai. Luu y: file .bak tu SQL 2022 KHONG khoi phuc duoc vao SQL 2019 - hay dung file .bacpac.
  goto :end
)
goto :ok

:ok
echo.
echo ===== NHAP XONG: database [%DB_NAME%] tren [%SQL_SERVER%] =====
echo Nho sua chuoi ket noi cua backend tro toi server nay.

:end
echo.
pause
endlocal
