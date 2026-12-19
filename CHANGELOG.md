# Değişiklik günlüğü

Bu dosyadaki her `## [sürüm]` bölümü, aynı sürümün GitHub sürüm notları olarak kullanılır.

## [2.0.2] - 2026-12-19

### Eklendi
- **Uygulama içi güncelleme denetimi.** İlk kareden sonra (ve günde en fazla bir kez) herkese
  açık `releases/latest` ucu okunur; sürüm numaraları sayısal olarak karşılaştırılır, böylece
  `2.0.10` sürümü `2.0.9`'dan yeni sayılır. Yeni sürüm varsa Türkçe, kapatılabilir bir kart
  çıkar: platforma uygun paketin doğrudan indirme bağlantısı (macOS arm64/x64 DMG, Windows
  kurulum, Linux AppImage; paket yoksa sürüm sayfası), sürüm notları ve **Bu sürümü atla**
  düğmesi. Atlanan sürüm bir daha önerilmez; yeni bir sürüm çıkınca yeniden gösterilir.
  Denetim *Ayarlar → Güncellemeleri denetle* ile kapatılabilir (varsayılan açık). Çevrimdışıyken
  hiçbir şey görünmez: ağ ve HTTP hataları sessizce yutulur, kullanıcıya hata gösterilmez.
  İletişim yalnızca herkese açık sürüm ucuna yapılır; hesap, jeton ya da kullanıcıya dair veri
  gönderilmez.

### Düzeltildi
- **Windows'ta libmpv yüklenemediğinde Linux kurulum komutları görünüyordu.** `installHintFor`
  işletim sistemini yalnızca `/etc/os-release` içeriğinden çıkarıyordu; Windows'ta bu dosya
  olmadığı için ipucu Linux dalına düşüp `sudo apt install libmpv2` gibi komutlar gösteriyordu.
  Artık platform açıkça geçiliyor: Windows ve macOS'ta kurulum komutu yerine paketin libmpv'yi
  kendi içinde getirdiğini söyleyen onarım iletisi çıkar, Linux ipuçları yalnızca Linux'ta görünür.

### Eklendi — paket duman testleri
- Windows paketi artık CI'da gerçekten çalıştırılıyor: `smoke` iş akışı `windows-latest`
  üzerinde `frek-tv.exe`'yi iki senaryoda başlatıp açılış izlerini doğruluyor — libmpv
  yüklenebildiğinde (oynatıcı + video çıkışı) ve yüklenemediğinde (Türkçe ileti, oynatıcı yok).
  Linux koşumları `ubuntu:24.04` konteynerinde `xvfb` altında aynı iki senaryoyu kapsıyor.

### Bilinen sınır
- Windows'ta `libmpv-2.dll` paketten **tamamen** silinmişse süreç, Dart tarafı hiç başlamadan
  `0xC0000135` (eksik DLL) ile kapanır; bu durumda uygulama içi ileti gösterilemez, paketin
  yeniden kurulması gerekir. Duman testleri bu senaryoyu bilerek kapsamaz: dosya yerinde durup
  yüklenemediğinde ileti sorunsuz çıkar.

## [2.0.1] - 2026-12-13

### Düzeltildi
- **Linux AppImage temiz sistemlerde açılmıyordu.** Paket, derlendiği Ubuntu 22.04'e uygun
  olarak `libmpv.so.1`'e sabit bağlıydı; libmpv kurulu olmayan sistemlerde ve yalnızca
  `libmpv.so.2` bulunduran Ubuntu 24.04+'ta süreç `libmpv.so.1: cannot open shared object file`
  hatasıyla, Dart tarafı hiç başlamadan ölüyordu. Linux plugin'i artık libmpv'ye sabit bağlı
  değil; kütüphane çalışma anında şu sırayla aranıyor:
  `FREK_TV_LIBMPV` → `libmpv.so.2` → `libmpv.so.1` → `libmpv.so`.
- libmpv bulunamadığında uygulama çökmüyor: oynatıcı hiç başlatılmaz, `/etc/os-release`
  okunarak seçilen dağıtım komutunu (`sudo apt install libmpv2` ya da Ubuntu 22.04 ve
  öncesinde `libmpv1`, Fedora'da `mpv-libs`, Arch'ta `mpv`, openSUSE'de `libmpv2`) ve
  `FREK_TV_LIBMPV` kaçış yolunu gösteren Türkçe bir ileti çıkar. Kanal listesi, arama,
  favoriler ve ayarlar çalışmaya devam eder.
- Depo 2026-12-13'te `frek-tv` olarak yeniden adlandırıldı; macOS ürün paketi artık
  `frek-tv.app` (uygulamanın görünen adı "Frek TV" olarak kalıyor). 2.0.0 paketleri hâlâ
  `Frek TV.app` adıyla gelir.

### Eklendi
- **PR dumanı testleri:** derlenmiş Linux paketi temiz bir `ubuntu:24.04` konteynerinde,
  libmpv kuruluyken ve kurulu değilken `xvfb-run` altında başlatılıp açılış izleri doğrulanıyor
  (`smoke-linux` iş akışı); paketin libmpv'ye sabit bağlı olmadığı da `readelf` ile kontrol
  ediliyor (`linux/smoke.sh`).

## [2.0.0] - 2026-12-13

### Yeniden markalama
- Uygulamanın adı **Frek TV** oldu (depo 2026-12-13'te `frek-tv` olarak yeniden
  adlandırıldı, eski bağlantılar GitHub üzerinden yönlendiriliyor). Pencere başlığı,
  macOS/Windows/Linux paket adları, `.desktop` dosyası ve tüm Türkçe metinler güncellendi;
  pazarlama kimliği `frek.org`, ters-DNS kimliği `org.frek.tv`.
- Yeni uygulama ikonu: mor meyve + yeşil sap; macOS `AppIcon.appiconset`, Windows `.ico` ve
  Linux hicolor PNG'leri bu master dosyadan üretiliyor. Varsayılan vurgu rengi marka moru.

### Değişti — Electron + hls.js yerine native Flutter
- Uygulama sıfırdan **Flutter 3.38 / Dart 3.10** ile yazıldı; arayüz tamamen yeni
  ("2027 nesil" koyu sinematik tema, cam yüzeyler, aurora ışıkları).
- Oynatma artık **media_kit (libmpv)**: HLS ve doğrudan MP4/WebM, kanal bazlı `User-Agent`,
  ayarlanabilir canlı tampon (6–60 sn), ağ/medya hatalarında otomatik yeniden deneme ve
  açılmayan kanalda isteğe bağlı otomatik geçiş (art arda en fazla 3 kanal).
- macOS, Windows ve Linux kabukları (`macos/`, `windows/`, `linux/`) repoya eklendi.
- Resim içinde resim yerine `window_manager` ile **her zaman üstte mini pencere** kullanılıyor;
  uygulama içi sürüklenebilir mini oynatıcı korunuyor.
- 11.000+ kanallık liste disk önbelleğiyle çevrimdışı da açılıyor; önbellek yalnızca aynı
  adresten indirildiyse kullanılıyor.

### Eklendi
- Türkçe alfabe sırasına uygun sıralama (ç, ğ, ı, ö, ş, ü doğru yerde).
- Kalıcı ayarlar `shared_preferences` ile (`frek-tv:settings:v2`), eski Electron sürümünün
  `localStorage` verisi taşınmaz.
- `flutter analyze` + `flutter test` tabanlı test iş akışı ve macOS/Windows/Linux paketleyen
  yeni sürüm iş akışı.
- `test/goldens/` altında arayüzün golden render'ları (ana sayfa, kütüphane, oynatıcı, ayarlar).

### Kaldırıldı
- Electron ana süreci, renderer betikleri, `hls.js`, `electron-builder` yapılandırması ve
  ilgili Node betikleri (geçmiş git tarihinde duruyor).

## [1.1.2] - 2026-10-08

### Düzeltildi
- Tam ekrandayken *Küçült* butonu mini oynatıcıyı tam ekranda bırakıyordu; artık önce tam ekrandan çıkıyor.
- Tam ekrandayken *Kapat* oynatıcıyı kapatıyor ama pencere tam ekranda takılı kalıyordu.
- Mini oynatıcıdayken `F` tuşu küçük kutuyu tam ekrana taşıyordu; artık sinema görünümüne geçip tam ekran açılıyor.
- Tam ekran düğmesinin ikonu ve ipucu yalnızca videonun tam ekran durumunu gösteriyor
  (menüden pencere tam ekran yapılınca yanlışlıkla “çık” ikonu görünüyordu; ipucu hiç değişmiyordu).
- hls.js'in arka plan işçisi güvenlik politikası yüzünden engelleniyordu; yayın çözümleme artık ana iş parçacığını yormuyor.

## [1.1.1] - 2026-10-08

### Düzeltildi
- macOS'ta (özellikle Apple Silicon) uygulama açılırken çıkan “tvio hasarlı ve açılamıyor” uyarısı:
  paket artık ad-hoc imzalı. İlk açılışta sağ tıklayıp *Aç* demek yeterli.

## [1.1.0] - 2026-10-08

### Düzeltildi
- Yayını kapalı (404) bir kanal açılınca oynatıcı sürekli “yükleniyor”da kalıyordu; artık iki denemeden
  sonra hata kartı gösteriliyor ve ayar açıksa sıradaki kanala geçiliyor.
- “Sonraki kanala geç” otomatik geçişi art arda en fazla 3 kanalla sınırlandı (sınır daha önce hiç devreye girmiyordu).
- Yayın başlamadan durum çubuğunda “Oynatılıyor” yazması düzeltildi.
- “Fox 5, New York” gibi virgül içeren kanal adları artık bölünmüyor.
- Özel liste adresine ulaşılamadığında başka bir listenin önbelleği yeni listeymiş gibi gösterilmiyor.
- Kategoriye tıklayınca yan raydaki etkin kategori vurgusu güncelleniyor.
- “Sesi hatırla” açıkken sessiz durumu yeniden açılışta korunuyor.

### Eklendi
- 22 birim testi (`npm run test:unit`) ve her PR'da çalışan GitHub Actions test iş akışı.
- macOS, Windows ve Linux paketlerini derleyip GitHub sürümü yayınlayan iş akışı.
- Baştan yazılmış README: indirme, geliştirme, test ve sürüm yayınlama rehberi.

## [1.0.0] - 2026-10-07

- İlk sürüm.
