# Builds the manual and copies it, the bridge and the watch app to the public
# Google Drive folder. Build the APK first (see android/README.md).
param([string]$Destino = 'G:\Meu Drive\XC to GARMIN')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
if (-not (Test-Path $Destino)) { throw "Pasta não encontrada: $Destino" }

$work = Join-Path $env:TEMP 'xcnopulso-drive'
New-Item -ItemType Directory -Force $work | Out-Null

$apk = Join-Path $env:USERPROFILE 'Android\build\xcnopulso\app\outputs\apk\debug\app-debug.apk'
$bin = (Get-ChildItem "$env:APPDATA\Garmin\ConnectIQ\Sdks" -Directory |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName + '\bin'
if (-not $env:JAVA_HOME) {
    $env:JAVA_HOME = (Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory -Filter 'jdk-17*' |
        Select-Object -First 1).FullName
}
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
[xml]$manifest = Get-Content (Join-Path $root 'garmin\manifest.xml')
$modelos = $manifest.manifest.application.products.product.id
Push-Location (Join-Path $root 'garmin')
foreach ($modelo in $modelos) {
    & "$bin\monkeyc.bat" -f monkey.jungle -d $modelo -r -y "$env:LOCALAPPDATA\XCFlight\Keys\developer_key.der" `
        -o "$work\XCnoPulso-$modelo.prg"
    if ($LASTEXITCODE -ne 0) { Pop-Location; throw "O app do relógio não compilou para $modelo." }
}
Pop-Location

python (Join-Path $PSScriptRoot 'gerar_manual.py') "$work\manual.html"
if ($LASTEXITCODE -ne 0) { throw 'O manual não foi gerado.' }
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$pdf = "$work\Manual-XC-no-pulso.pdf"
Remove-Item $pdf -ErrorAction SilentlyContinue
$url = ([Uri]"$work\manual.html").AbsoluteUri
Start-Process $edge -Wait -ArgumentList '--headless', '--disable-gpu', '--no-pdf-header-footer',
    "--user-data-dir=`"$work\edge`"", "--print-to-pdf=`"$pdf`"", $url
for ($i = 0; $i -lt 30 -and -not (Test-Path $pdf); $i++) { Start-Sleep 1 }
if (-not (Test-Path $pdf)) { throw 'O PDF não foi gerado.' }

$relogios = Join-Path $Destino 'relogios'
New-Item -ItemType Directory -Force $relogios | Out-Null
Copy-Item $pdf $Destino -Force
Copy-Item ($modelos | ForEach-Object { "$work\XCnoPulso-$_.prg" }) $relogios -Force
# Older runs left the watch files at the top of the folder.
Remove-Item (Join-Path $Destino 'XCnoPulso-*.prg') -ErrorAction SilentlyContinue
Copy-Item $apk (Join-Path $Destino 'xcnopulso-ponte.apk') -Force
Copy-Item (Join-Path $root 'LICENSE') (Join-Path $Destino 'LICENSE.txt') -Force
Get-ChildItem $Destino | Where-Object Name -ne 'desktop.ini' | Select-Object Name, Length, LastWriteTime
