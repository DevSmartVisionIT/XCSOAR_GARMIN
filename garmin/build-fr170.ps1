param([switch]$RunSimulator)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$ciq = Join-Path $env:APPDATA 'Garmin\ConnectIQ\Sdks'
$key = Join-Path $env:LOCALAPPDATA 'XCFlight\Keys\developer_key.der'

if (!(Test-Path -LiteralPath $ciq)) { throw 'Connect IQ SDK nao encontrado no perfil Windows.' }
if (!(Test-Path -LiteralPath $key)) { throw 'Chave existente nao encontrada em AppData\Local\XCFlight\Keys.' }

$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
if (!(Get-Command java -ErrorAction SilentlyContinue)) {
    $jdkDir = 'C:\Program Files\Eclipse Adoptium'
    $jdk = Get-ChildItem -LiteralPath $jdkDir -Directory -Filter 'jdk-17*' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($null -eq $jdk) { throw 'Java 17 nao localizado. Abra o PowerShell com Java instalado.' }
    $env:JAVA_HOME = $jdk.FullName
    $env:Path = (Join-Path $jdk.FullName 'bin') + ';' + $env:Path
}
$sdk = Get-ChildItem -LiteralPath $ciq -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($null -eq $sdk) { throw 'SDK Garmin nao encontrado.' }
$bin = Join-Path $sdk.FullName 'bin'
$monkeyc = Join-Path $bin 'monkeyc.bat'
$monkeydo = Join-Path $bin 'monkeydo.bat'
if (!(Test-Path -LiteralPath $monkeyc)) { throw 'monkeyc.bat nao encontrado.' }

$outdir = Join-Path $root 'bin'
New-Item -ItemType Directory -Path $outdir -Force | Out-Null
$output = Join-Path $outdir ('XCFlight-v04-fr170-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.prg')
Push-Location -LiteralPath $root
try {
    Write-Host '=== COMPILANDO V0.4 FR170 ===' -ForegroundColor Cyan
    & $monkeyc -f '.\monkey.jungle' -d 'fr170' -y $key -o $output -w
    if ($LASTEXITCODE -ne 0) { throw 'Monkey C retornou erro de compilacao; copie as linhas ERROR.' }
    if (!(Test-Path -LiteralPath $output)) { throw 'A compilacao nao produziu o executavel.' }
    Write-Host '=== BUILD SUCCESSFUL ===' -ForegroundColor Green
    Write-Host "Arquivo: $output"

    if ($RunSimulator) {
        $sim = Join-Path $bin 'simulator.exe'
        if (!(Get-Process -Name 'simulator' -ErrorAction SilentlyContinue)) {
            Start-Process -FilePath $sim -WorkingDirectory $bin
            Start-Sleep -Seconds 8
        }
        & $monkeydo $output 'fr170'
        if ($LASTEXITCODE -ne 0) { throw 'Falha ao abrir no simulador; copie a mensagem acima.' }
    }
} finally {
    Pop-Location
}
