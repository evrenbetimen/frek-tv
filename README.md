<div align="center">

# Frek TV

**Modern, hızlı ve tamamen Türkçe masaüstü IPTV oynatıcı**

[![test](https://github.com/evrenbetimen/frek-tv/actions/workflows/test.yml/badge.svg)](https://github.com/evrenbetimen/frek-tv/actions/workflows/test.yml)
[![release](https://img.shields.io/github/v/release/evrenbetimen/frek-tv?label=s%C3%BCr%C3%BCm)](https://github.com/evrenbetimen/frek-tv/releases/latest)
![platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows%20%7C%20Linux-0b1224)
![flutter](https://img.shields.io/badge/Flutter-3.38-54c5f8)
![lisans](https://img.shields.io/badge/lisans-MIT-bb4df5)

[frek.org](https://frek.org) · [İndir](#i̇ndir) · [Özellikler](#özellikler) · [Kaynaktan çalıştır](#kaynaktan-çalıştır) · [Geliştirme](#geliştirme) · [Sürüm yayınlama](#sürüm-yayınlama)

</div>

---

Frek TV, [iptv-org](https://github.com/iptv-org/iptv) açık yayın listesini (11.000+ kanal, 100+ ülke)
ya da kendi M3U listenizi sinematik bir arayüzle izlemenizi sağlar. 2.0 sürümüyle birlikte
uygulama Electron'dan **native Flutter**'a taşındı: arayüz Flutter, oynatma `media_kit` (libmpv)
üzerinde çalışır. HLS (`m3u8`) ve doğrudan MP4/WebM yayınlar desteklenir; harici bir tarayıcı
bileşeni gerekmez, oynatma motoru macOS ve Windows paketleriyle birlikte gelir (Linux'ta
sistemdeki libmpv kullanılır, bkz. [Linux'ta libmpv](#linuxta-libmpv)).

## İndir

**Yayındaki sürüm v2.0.2'dir.** Paketleri **[Releases](https://github.com/evrenbetimen/frek-tv/releases/latest)**
sayfasından indirin (dosya adları `v2.0.2` etiketiyle yayınlanır; etiket yayınlanana kadar
sayfada v2.0.1 paketleri görünür):

| Platform | Dosya | Not |
| --- | --- | --- |
| macOS (Apple Silicon) | `Frek-TV-2.0.2-arm64.dmg` | M1/M2/M3/M4 |
| macOS (Intel) | `Frek-TV-2.0.2-x64.dmg` | x64 |
| Windows 10/11 | `Frek-TV-setup-2.0.2.exe` | Kurulum sihirbazı, Türkçe kısayollar |
| Linux | `Frek-TV-2.0.2-x86_64.AppImage` | `chmod +x` ile çalıştırın; libmpv'yi çalışma anında arar (aşağıya bakın) |

> **İmza hakkında:** Paketler Apple/Microsoft geliştirici sertifikasıyla imzalı değildir.
> **macOS**'ta ilk açılışta uygulamaya sağ tıklayıp *Aç* deyin ya da
> *Sistem Ayarları → Gizlilik ve Güvenlik → Yine de Aç* ile izin verin.
> “Hasarlı” uyarısı görürseniz Terminal'de `xattr -cr "/Applications/frek-tv.app"` çalıştırın.
> **Windows**'ta SmartScreen uyarısında *Ek bilgi → Yine de çalıştır* seçeneğini kullanın.

## Özellikler

**Kütüphane ve keşif**
- Açılışta iptv-org listesi otomatik yüklenir; liste diske önbelleğe alınır, bağlantı yoksa son indirilen liste kullanılır.
- Kategori (Haber, Spor, Film, Dizi, Çocuk, Müzik, Belgesel…), ülke ve kalite (4K / 1080p / HD / SD) filtreleri.
- A–Z, Z–A, kategori ve ülkeye göre Türkçe alfabe sırasıyla sıralama; sonsuz kaydırma.
- Türkçe karakter duyarsız arama: “cagri”, “Çağrı”yı bulur (`⌘K` / `Ctrl+K`).
- Favoriler ve Son İzlenenler kalıcıdır; açılışta kaldığınız kanaldan devam edebilirsiniz.

**Oynatıcı**
- HLS (`m3u8`) ve doğrudan MP4/WebM oynatma; canlı tampon göstergesi, 6–60 sn ayarlanabilir tampon.
- Sinema (theater) görünümü, sürüklenebilir mini oynatıcı, tam ekran, her zaman üstte mini pencere.
- Yan panelde kanal bilgisi ve aynı kategoriden kanal listesi.
- Akıllı hata yönetimi: ağ ve medya hatalarında otomatik yeniden deneme. İsterseniz açılmayan kanalda
  sıradakine geçer (art arda en fazla 3 kanal).
- Kanala özel User-Agent desteği (`http-user-agent` özniteliği ve `#EXTVLCOPT:http-user-agent`).

**Kişiselleştirme**
- Özel M3U adresi veya yerel `.m3u` / `.m3u8` dosyası.
- 5 vurgu rengi (mor, camgöbeği, limon, kehribar, gül — varsayılan marka moru), cam (blur) efekti,
  animasyonları kapatma.
- Ses seviyesi ve sessiz durumunu hatırlama; tüm ayarlar kalıcı.
- Sürüm güncellemeleri günde en fazla bir kez denetlenir; yeni sürüm çıkınca platformunuza uygun
  paket bağlantısını gösteren Türkçe, kapatılabilir bir kart çıkar ve *Bu sürümü atla* ile o sürüm
  susturulabilir. Denetim *Ayarlar → Güncellemeleri denetle* ile tümüyle kapatılabilir; yalnızca
  herkese açık GitHub sürüm ucunu okur, kullanıcıya dair hiçbir veri göndermez.

### Klavye kısayolları

| Tuş | İşlev |
| --- | --- |
| `Space` | Oynat / Duraklat (kanal yoksa rastgele kanal açar) |
| `F` | Tam ekran |
| `M` | Sesi kapat / aç |
| `↑` / `↓` | Önceki / Sonraki kanal |
| `←` / `→` | Ses seviyesi |
| `R` | Yayını yeniden yükle |
| `Esc` | Oynatıcıyı küçült (mini pencereyi kapatır) |
| `⌘K` / `Ctrl+K` | Aramaya odaklan |

## Kaynaktan çalıştır

Gereksinim: **Flutter 3.38+ (Dart 3.10+)** ve platforma özgü derleme araçları
(macOS'ta Xcode, Windows'ta Visual Studio 2022 "Desktop development with C++", Linux'ta
`clang cmake ninja-build pkg-config libgtk-3-dev`).

```bash
git clone https://github.com/evrenbetimen/frek-tv.git
cd frek-tv
flutter pub get
flutter run -d macos      # ya da: -d windows / -d linux
```

Linux'ta ayrıca libmpv geliştirme başlıkları gerekebilir:

```bash
sudo apt install libmpv-dev mpv
```

## Geliştirme

### Komutlar

| Komut | Açıklama |
| --- | --- |
| `flutter run -d <platform>` | Uygulamayı geliştirme modunda başlatır |
| `flutter analyze` | Statik analiz (uyarı/info bırakmadan temiz olmalı) |
| `flutter test --exclude-tags golden` | Birim testleri: M3U ayrıştırma, filtreler, önbellek, ayarlar, durum yönetimi |
| `flutter test test/golden_test.dart --update-goldens` | Golden render'ları yeniden üretir (`test/goldens/`) |
| `dart run flutter_launcher_icons` | macOS/Windows uygulama ikonlarını `assets/icon/icon-1024.png`'den üretir |
| `flutter build macos --release` | macOS paketi (`.app`) |

Golden testleri sistem yazı tipi ve çizim farklarına duyarlı olduğu için CI'da
`--exclude-tags golden` ile atlanır; yerelde macOS'ta üretilip commit edilir.

### Mimari

```
lib/
├── main.dart              # giriş: media_kit, pencere, bağımlılıklar
├── app.dart               # tema + durum sağlayıcı
├── core/                  # arayüzden bağımsız, test edilebilir mantık
│   ├── models.dart        # Channel / M3uEntry
│   ├── m3u_parser.dart    # #EXTINF, #EXTVLCOPT, User-Agent
│   ├── channels.dart      # ham kayıt → zenginleştirilmiş kanal
│   ├── clean_name.dart    # "(1080p)" / "[Not 24/7]" ayrıştırma, ülke kodu
│   ├── catalog.dart       # kategori ve ülke sözlükleri (Türkçe)
│   ├── library_query.dart # filtre, arama, Türkçe sıralama
│   ├── playlist_repository.dart # indirme + disk önbelleği
│   ├── settings.dart      # ayarlar, vurgu renkleri
│   └── text.dart          # Türkçe normalizasyon, bayrak, biçimlendirme
├── data/persistence.dart  # shared_preferences sarmalayıcı
├── platform/window_service.dart # pencere, mini pencere, tam ekran
├── state/
│   ├── app_state.dart     # liste, filtreler, favoriler, akışlar
│   └── playback_controller.dart # media_kit sarmalayıcı, hata kurtarma
└── ui/                    # kabuk, görünümler, bileşenler, tema
```

Veriler kullanıcı destek klasöründe tutulur:

- Liste önbelleği: `<Uygulama Desteği>/Frek TV/cache/playlist.m3u` ve `playlist.meta.json`
- Ayarlar, favoriler, son izlenenler: `shared_preferences`
  (`frek-tv:settings:v2`, `frek-tv:favorites:v2`, `frek-tv:recent:v2`)

Ayarlar ekranından önbellek temizlenebilir.

## Sürüm yayınlama

Sürümler GitHub Actions ile otomatik paketlenir ([`release.yml`](.github/workflows/release.yml)):

1. `pubspec.yaml` içindeki `version` alanını artırın ve [`CHANGELOG.md`](CHANGELOG.md)'ye aynı sürüm
   için bir başlık ekleyin (`## [2.1.0] - YYYY-AA-GG`).
2. Değişikliği `main`'e birleştirin.
3. `v2.1.0` etiketi gönderin (ya da *Actions → release → Run workflow*).

İş akışı macOS (arm64 + x64), Windows ve Linux paketlerini ayrı makinelerde derler,
`v<sürüm>` etiketiyle bir GitHub sürümü oluşturur ve sürüm notlarını CHANGELOG'dan alır.
İmzalı dağıtım için macOS'ta `codesign`/`notarytool`, Windows'ta bir kod imzalama sertifikası
eklemeniz gerekir.

## Linux'ta libmpv

Linux paketi libmpv'yi **paketlemez**; sistemdeki kütüphaneyi kullanır. Sebep lisans:
mpv varsayılan olarak GPLv2+ ile derlenir ve GPL bir libmpv'yi MIT lisanslı Frek TV'ye
gömmek dağıtımı GPL'e sokar. Yalnızca `--enable-lgpl` ile derlenmiş bir libmpv gömülebilir;
böyle bir yapıyı sıfırdan derlemek (LGPL ffmpeg, libass ve bağımlılık zinciri) bu sürümün
kapsamı dışında bırakıldı.

Bunun yerine uygulama libmpv'yi **çalışma anında** arar; Linux plugin'i kütüphaneye sabit
bağlı değildir, bu yüzden libmpv'nin sürümü ya da kurulu olmaması uygulamanın açılmasını
engellemez. Arama sırası:

1. `FREK_TV_LIBMPV` ortam değişkeni (libmpv dosyasının tam yolu)
2. `libmpv.so.2` — Ubuntu 24.04+ / Debian 13, openSUSE
3. `libmpv.so.1` — Ubuntu 22.04 ve öncesi
4. `libmpv.so` — dağıtımın sağladığı jenerik ad

libmpv bulunamazsa çökmez: oynatıcıyı hiç başlatmaz, dağıtımınıza uygun kurulum komutunu
gösteren Türkçe bir ileti çıkarır ve kanal listesi, arama, favoriler ile ayarlar çalışmaya
devam eder. İletideki komut `/etc/os-release` okunarak seçilir: Ubuntu/Debian'da
`sudo apt install libmpv2` (22.04 ve öncesinde `libmpv1`), Fedora'da `sudo dnf install mpv-libs`,
Arch Linux'ta `sudo pacman -S mpv`, openSUSE'de `sudo zypper install libmpv2`.

Paket adı dağıtımdan dağıtıma değişir (`libmpv2`, `libmpv1`, `mpv-libs`, `mpv`); tek bir paket
adı şart değil, sıradaki adlardan hangisi varsa o kullanılır. Windows ve macOS paketleri libmpv'yi
kendi içinde getirir; buralarda ileti yalnızca kütüphane yüklenemediğinde (bozuk kurulum) çıkar ve
kurulum komutu yerine onarım önerir.

- Kütüphane alışılmadık bir yerdeyse (örneğin kendi derlediğiniz LGPL libmpv):
  `FREK_TV_LIBMPV=/yol/libmpv.so.2 ./Frek-TV-2.0.2-x86_64.AppImage`
- Liste adresini geçici olarak değiştirmek için: `FREK_TV_PLAYLIST_URL=https://ornek/liste.m3u`

Her PR'da `smoke` iş akışı derlenmiş paketi çalıştırır: Linux'ta temiz bir `ubuntu:24.04`
konteynerinde (`xvfb`), Windows'ta barındırılan bir Windows masaüstünde. İki platformda da
libmpv kuruluyken (oynatıcı + video çıkışı) ve kurulu değilken (Türkçe ileti, oynatıcı yok)
açılış izleri doğrulanır, sürecin ayakta kaldığı kontrol edilir. Windows koşumları
`windows/smoke.ps1` betiğini kullanır; düşen bir koşumun çıktısı artefakt olarak yüklenir.

## Sorun giderme

| Belirti | Çözüm |
| --- | --- |
| “Yayın listesi alınamadı” | İnternet bağlantınızı kontrol edin. Aynı adres daha önce indirildiyse önbellekten açılır. |
| Kanal açılmıyor | Pek çok açık yayın coğrafi olarak kısıtlıdır veya geçici olarak kapalıdır. `R` ile yeniden deneyin ya da `↓` ile sıradaki kanala geçin. |
| macOS “hasarlı” uyarısı | `xattr -cr "/Applications/frek-tv.app"` çalıştırın, ardından sağ tıklayıp *Aç* deyin. v2.0.0 paketlerinde uygulama `Frek TV.app` adındadır. |
| Linux'ta “libmpv bulunamadı” iletisi | Uygulama açılır, oynatıcı kapalı kalır; iletide dağıtımınıza uygun komut yazar (`sudo apt install libmpv2`; 22.04 ve öncesinde `libmpv1`, Fedora'da `mpv-libs`, Arch'ta `mpv`, openSUSE'de `libmpv2`). Kütüphane başka bir yerdeyse `FREK_TV_LIBMPV` ile yolunu verin. |
| Mini pencere açılmıyor | Mini pencere `window_manager` kullanır; Wayland oturumlarında pencere konumu kısıtlı olabilir. |
| macOS derlemesi `lipo -verify_arch` hatası | Xcode 26/27, Flutter 3.38'in evrensel (arm64 + x86_64) paketlemesiyle uyumsuz. Tek mimari derleyin: `FLUTTER_XCODE_ARCHS=arm64 flutter build macos --release`. |

## Güvenlik ve gizlilik

- Uygulama telemetri göndermez; yalnızca seçtiğiniz M3U adresi, yayın sunucuları ve günde en
  fazla bir kez olmak üzere herkese açık GitHub sürüm ucuyla konuşur (güncelleme denetimi
  kapatıldığında bu istek de yapılmaz).
- Kanal listesinden gelen tüm metinler doğrudan Flutter bileşenlerine verilir; HTML yorumlanmaz.
- Harici bağlantılar sistem tarayıcısında açılır.

## Lisans ve veri

Kod [MIT](LICENSE) lisanslıdır — Copyright (c) 2026 Frek — [frek.org](https://frek.org). Kanal listesi [iptv-org/iptv](https://github.com/iptv-org/iptv)
projesinden alınır (CC0). Frek TV herhangi bir yayın barındırmaz; yayın hakları ilgili yayıncılara aittir.
