param(
    [switch]$TrustServerCertificate
)

$ErrorActionPreference = 'Stop'
$apiProject = Join-Path $PSScriptRoot 'src/TravelSite.Api/TravelSite.Api.csproj'
$dotnet = (Get-Command dotnet.exe -ErrorAction SilentlyContinue).Source
if (-not $dotnet) {
    $dotnet = Join-Path $env:ProgramFiles 'dotnet/dotnet.exe'
}
$password = Read-Host 'Mat khau SQL cua ferhdbok_dclocal' -AsSecureString
if ($password.Length -eq 0) {
    throw 'Can nhap mat khau SQL.'
}

$connection = [System.Data.Common.DbConnectionStringBuilder]::new()
$connection['Server'] = 'tcp:vt-plesk-winhosting-03.vinahost.org,32019'
$connection['Database'] = 'ferhdbok_dauchan'
$connection['User ID'] = 'ferhdbok_dclocal'
$connection['Password'] = [System.Net.NetworkCredential]::new('', $password).Password
$connection['Encrypt'] = 'Mandatory'
$connection['TrustServerCertificate'] = $TrustServerCertificate.IsPresent.ToString()
$connection['Connect Timeout'] = '10'

$configuration = @{
    'ConnectionStrings:Default' = $connection.ConnectionString
    'Database:AutoMigrate' = 'false'
    'Database:CreateIfMissing' = 'false'
}
$configuration | ConvertTo-Json -Compress | & $dotnet user-secrets set --project $apiProject
if ($LASTEXITCODE -ne 0) {
    throw 'Khong luu duoc cau hinh .NET User Secrets.'
}
