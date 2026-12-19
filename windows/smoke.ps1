# Frek TV — Windows paketi dumanı testi.
#
# Derlenmiş Windows paketini gerçek bir masaüstü oturumunda başlatır, açılış
# izlerini okur ve sürecin ayakta kaldığını doğrular. Linux dumanının
# (linux/smoke.sh) Windows karşılığıdır.
#
#   .\windows\smoke.ps1 -Bundle build\windows\x64\runner\Release -Expect ready
#   .\windows\smoke.ps1 -Bundle <paket> -Expect missing   # libmpv-2.dll yok
#
# Çıkış kodu 0 ise paket bu ortamda gerçekten çalışıyor demektir.
param(
  [Parameter(Mandatory = $true)][string]$Bundle,
  [ValidateSet('ready', 'missing')][string]$Expect = 'ready',
  [int]$Port = 8123,
  [int]$RunSeconds = 30
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
$SampleDir = Join-Path $RepoRoot 'smoke'
$RawLog = Join-Path $RepoRoot 'smoke-out'
New-Item -ItemType Directory -Force -Path $RawLog | Out-Null
$OutFile = Join-Path $RawLog "app-$Expect.out.log"
$ErrFile = Join-Path $RawLog "app-$Expect.err.log"
$DiagFile = Join-Path $RawLog "app-$Expect.diag.log"
Remove-Item -Force -ErrorAction SilentlyContinue $OutFile, $ErrFile, $DiagFile

$ServerProcess = $null
$AppProcess = $null

function Write-Logs {
  foreach ($file in @($OutFile, $ErrFile, $DiagFile)) {
    if (Test-Path $file) {
      Write-Host "----- $file -----"
      Get-Content $file | ForEach-Object { Write-Host $_ }
    }
  }
}

function Fail([string]$Message) {
  Write-Host "::error::$Message"
  Write-Logs
  exit 1
}

function Stop-Processes {
  if ($null -ne $AppProcess -and -not $AppProcess.HasExited) {
    Stop-Process -Id $AppProcess.Id -Force -ErrorAction SilentlyContinue
  }
  if ($null -ne $ServerProcess -and -not $ServerProcess.HasExited) {
    Stop-Process -Id $ServerProcess.Id -Force -ErrorAction SilentlyContinue
  }
}

# Artefakt indirmesi paketi bir alt klasöre açabilir: iki seviyeye kadar in.
$Exe = Join-Path $Bundle 'frek-tv.exe'
if (-not (Test-Path $Exe)) { $Exe = Join-Path $Bundle 'Release\frek-tv.exe' }
if (-not (Test-Path $Exe)) { $Exe = Join-Path $Bundle 'bundle\frek-tv.exe' }
if (-not (Test-Path $Exe)) { Fail "$Bundle içinde frek-tv.exe bulunamadı" }
$ExeDir = Split-Path -Parent $Exe
Write-Host "paket: $Exe"

# libmpv yok senaryosu: paketle gelen dll'i yerinden al; uygulama çökmemeli,
# Türkçe iletiyi göstermeli ve oynatıcıyı hiç kurmamalı.
$MpvDlls = @(Get-ChildItem -Path $ExeDir -Filter '*mpv*.dll' -ErrorAction SilentlyContinue)
if ($Expect -eq 'missing') {
  if ($MpvDlls.Count -eq 0) { Fail "pakette mpv dll yok; 'eksik libmpv' senaryosu doğrulanamaz" }
  foreach ($dll in $MpvDlls) { Rename-Item -Path $dll.FullName -NewName "$($dll.Name).bak" }
  $Left = @(Get-ChildItem -Path $ExeDir -Filter '*mpv*.dll' -ErrorAction SilentlyContinue)
  if ($Left.Count -ne 0) { Fail "mpv dll kaldırılamadı: $($Left.Name -join ', ')" }
  Write-Host "ok: mpv dll paketten çıkarıldı ($($MpvDlls.Count) dosya)"
} else {
  if ($MpvDlls.Count -eq 0) { Fail "pakette mpv dll yok; oynatıcı kurulamaz" }
  Write-Host "ok: pakette mpv dll var ($($MpvDlls.Name -join ', '))"
}

# Örnek listeyi sun: uygulama gerçek bir M3U dosyasını indirip ayrıştırsın.
$Python = (Get-Command python -ErrorAction SilentlyContinue)
if ($null -eq $Python) { Fail "python bulunamadı; örnek liste sunucusu açılamıyor" }
$ServerProcess = Start-Process -FilePath $Python.Source `
  -ArgumentList @('-m', 'http.server', "$Port", '--bind', '127.0.0.1', '--directory', "$SampleDir") `
  -PassThru -WindowStyle Hidden

$Playlist = "http://127.0.0.1:$Port/sample.m3u"
$Served = $false
foreach ($attempt in 1..40) {
  try {
    $response = Invoke-WebRequest -Uri $Playlist -UseBasicParsing -TimeoutSec 2
    if ($response.StatusCode -eq 200) { $Served = $true; break }
  } catch {
    Start-Sleep -Milliseconds 250
  }
}
if (-not $Served) { Fail "örnek liste sunucusu açılmadı ($Playlist)" }

# Son izlenen kanalı tohumla: açılışta o açılır, böylece video çıkışının
# (libmpv render bağlamı) gerçekten kurulduğu da doğrulanır.
$PrefsDir = Join-Path $env:APPDATA 'frek.org\Frek TV'
New-Item -ItemType Directory -Force -Path $PrefsDir | Out-Null
$RecentJson = '["TRT 1||http://127.0.0.1:' + $Port + '/streams/trt1.m3u8"]'
$Prefs = [ordered]@{
  'flutter.frek-tv:recent:v2' = $RecentJson
  'frek-tv:recent:v2'         = $RecentJson
}
$PrefsJson = $Prefs | ConvertTo-Json
# BOM olmadan yaz: Flutter tarafı JSON'u doğrudan ayrıştırıyor.
[System.IO.File]::WriteAllText(
  (Join-Path $PrefsDir 'shared_preferences.json'),
  $PrefsJson,
  [System.Text.UTF8Encoding]::new($false)
)
Write-Host "tercihler: $PrefsDir"

$env:FREK_TV_PLAYLIST_URL = $Playlist
$env:FREK_TV_LOG_FILE = $DiagFile

try {
  Write-Host "koşum: $Exe (beklenti: $Expect, ${RunSeconds}s)"
  $AppProcess = Start-Process -FilePath $Exe -WorkingDirectory $ExeDir -PassThru `
    -RedirectStandardOutput $OutFile -RedirectStandardError $ErrFile

  Start-Sleep -Seconds $RunSeconds

  if ($AppProcess.HasExited) {
    Fail "uygulama erken kapandı (çıkış kodu $($AppProcess.ExitCode))"
  }
} finally {
  Stop-Processes
}

Write-Logs

# İzler package:diagnostics'ten gelir; Windows'ta stdout boş kalabildiği için
# önce günlük dosyası, sonra yönlendirilen çıktı okunur.
$Log = ''
foreach ($file in @($DiagFile, $OutFile)) {
  if (Test-Path $file) { $Log += (Get-Content -Raw $file) }
}
if ([string]::IsNullOrWhiteSpace($Log)) { Fail "uygulama çıktısı boş: açılış izleri yok" }

if ($Log -notmatch '\[frek-tv\] boot platform=windows') { Fail "açılış izi yok" }
if ($Log -notmatch '\[frek-tv\] window ready') { Fail "pencere kurulamadı" }
if ($Log -notmatch '\[frek-tv\] library channels=[1-9]') { Fail "kanal kütüphanesi yüklenmedi" }
if ($Log -match 'error while loading shared libraries|Segmentation fault|Unhandled exception|Lost connection to device') {
  Fail "çıktıda çökme izi var"
}

if ($Expect -eq 'missing') {
  if ($Log -notmatch '\[frek-tv\] boot platform=windows libmpv=missing') { Fail "libmpv eksikliği algılanmadı" }
  if ($Log -notmatch '\[frek-tv\] player engine=none reason=libmpv-missing') { Fail "oynatıcı kapatılmadı" }
  if ($Log -notmatch '\[frek-tv\] libmpv dialog=shown') { Fail "libmpv iletisi gösterilmedi" }
  if ($Log -match '\[frek-tv\] player open=') { Fail "libmpv yokken oynatıcı açılmaya çalışıldı" }
  Write-Host "ok: libmpv yokken ileti gösterildi, oynatıcı hiç kurulmadı, uygulama ayakta"
} else {
  if ($Log -notmatch '\[frek-tv\] boot platform=windows libmpv=libmpv-2\.dll') { Fail "libmpv yüklenmedi" }
  if ($Log -notmatch '\[frek-tv\] player engine=media_kit') { Fail "media_kit oynatıcısı başlatılmadı" }
  if ($Log -match 'dialog=shown') { Fail "libmpv varken eksiklik iletisi gösterildi" }
  if ($Log -notmatch '\[frek-tv\] player open=') { Fail "video çıkışı kurulamadı (libmpv render bağlamı açılmadı)" }
  Write-Host "ok: libmpv ile oynatıcı ve video çıkışı kuruldu, kütüphane yüklendi"
}

Write-Host "PASS: $Expect"
