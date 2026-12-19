# Frek TV — Windows paketi dumanı testi.
#
# Derlenmiş Windows paketini gerçek bir masaüstü oturumunda başlatır, açılış
# izlerini okur ve sürecin ayakta kaldığını doğrular. Linux dumanının
# (linux/smoke.sh) Windows karşılığıdır.
#
#   .\windows\smoke.ps1 -Bundle build\windows\x64\runner\Release -Expect ready
#   .\windows\smoke.ps1 -Bundle <paket> -Expect missing   # libmpv yüklenemiyor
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

# Windows'ta libmpv, media_kit_video eklentisinin içe aktardığı bir bağımlılık
# (libmpv.dll.a): dll hiç yoksa süreç Dart kodu çalışmadan STATUS_DLL_NOT_FOUND
# (0xC0000135) ile kapanır. Bu yüzden "libmpv yok" senaryosu, kullanıcının
# gerçekten karşılaşabileceği yol olan "dll yerinde ama yüklenemiyor" durumunu
# FREK_TV_LIBMPV ile kurar; dll'in tamamen yokluğu ayrıca aşağıda doğrulanır.
$MpvDlls = @(Get-ChildItem -Path $ExeDir -Filter '*mpv*.dll' -ErrorAction SilentlyContinue)
if ($MpvDlls.Count -eq 0) { Fail "pakette mpv dll yok; oynatıcı kurulamaz" }
Write-Host "ok: pakette mpv dll var ($($MpvDlls.Name -join ', '))"
if ($Expect -eq 'missing') {
  $env:FREK_TV_LIBMPV = Join-Path $ExeDir 'libmpv-yok.dll'
  Write-Host "ok: FREK_TV_LIBMPV geçersiz yola ayarlandı ($env:FREK_TV_LIBMPV)"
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
  if ($Log -notmatch '\[frek-tv\] boot platform=windows libmpv=missing attempts=') { Fail "libmpv eksikliği algılanmadı" }
  if ($Log -notmatch '\[frek-tv\] player engine=none reason=libmpv-missing') { Fail "oynatıcı kapatılmadı" }
  if ($Log -notmatch '\[frek-tv\] libmpv dialog=shown') { Fail "libmpv iletisi gösterilmedi" }
  # Windows'ta libmpv paketle gelir: komut yerine onarım metni gösterilmeli.
  if ($Log -notmatch 'dialog=shown platform=windows distro="Windows"') { Fail "Windows'a uygun ipucu kaynağı yok" }
  if ($Log -notmatch 'message="libmpv uygulamayla birlikte gelir') { Fail "Windows onarım metni gösterilmedi" }
  if ($Log -match 'sudo apt install|sudo dnf install|sudo pacman') { Fail "Windows'ta Linux kurulum komutu gösterildi" }
  if ($Log -match '\[frek-tv\] player open=') { Fail "libmpv yokken oynatıcı açılmaya çalışıldı" }
  Write-Host "ok: libmpv yokken ileti gösterildi, oynatıcı hiç kurulmadı, uygulama ayakta"
} else {
  if ($Log -notmatch '\[frek-tv\] boot platform=windows libmpv=libmpv-2\.dll') { Fail "libmpv yüklenmedi" }
  if ($Log -notmatch '\[frek-tv\] player engine=media_kit') { Fail "media_kit oynatıcısı başlatılmadı" }
  if ($Log -match 'dialog=shown') { Fail "libmpv varken eksiklik iletisi gösterildi" }
  if ($Log -notmatch '\[frek-tv\] player open=') { Fail "video çıkışı kurulamadı (libmpv render bağlamı açılmadı)" }
  Write-Host "ok: libmpv ile oynatıcı ve video çıkışı kuruldu, kütüphane yüklendi"
}

if ($Expect -eq 'missing') {
  # Belgelenmiş sınır: dll tamamen yokken uygulama hiç açılmaz. Davranış
  # sessizce değişmesin diye burada açıkça doğrulanır.
  $AbsentOut = Join-Path $RawLog 'app-absent.out.log'
  $AbsentErr = Join-Path $RawLog 'app-absent.err.log'
  $AbsentDiag = Join-Path $RawLog 'app-absent.diag.log'
  $MpvDll = $MpvDlls[0].FullName
  Rename-Item -Path $MpvDll -NewName "$(Split-Path -Leaf $MpvDll).bak"
  $env:FREK_TV_LOG_FILE = $AbsentDiag
  Remove-Item Env:\FREK_TV_LIBMPV -ErrorAction SilentlyContinue
  try {
    $Absent = Start-Process -FilePath $Exe -WorkingDirectory $ExeDir -PassThru `
      -RedirectStandardOutput $AbsentOut -RedirectStandardError $AbsentErr
    $Exited = $Absent.WaitForExit(15000)
    if (-not $Exited) {
      Stop-Process -Id $Absent.Id -Force -ErrorAction SilentlyContinue
      Write-Host "::warning::libmpv-2.dll yokken süreç ayakta kaldı; eklenti artık dll'i yükleme anında içe aktarmıyor olabilir — betik güncellenmeli"
    } elseif ($Absent.ExitCode -eq -1073741515) {
      Write-Host "ok: libmpv-2.dll yokken süreç beklendiği gibi başlamadı (STATUS_DLL_NOT_FOUND)"
    } else {
      Write-Host "::warning::libmpv-2.dll yokken beklenmeyen çıkış kodu: $($Absent.ExitCode)"
    }
  } finally {
    Rename-Item -Path "$MpvDll.bak" -NewName (Split-Path -Leaf $MpvDll) -ErrorAction SilentlyContinue
  }
}

Write-Host "PASS: $Expect"
