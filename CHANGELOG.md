# Değişiklik günlüğü

Bu dosyadaki her `## [sürüm]` bölümü, aynı sürümün GitHub sürüm notları olarak kullanılır.

## [Yayınlanmadı]

### Düzeltildi
- **Linux paketi libmpv olmadan da açılıyor.** `media_kit_video` plugin'i libmpv'ye derleme
  anında bağlıydı ve Ubuntu 22.04'te derlendiği için `libmpv.so.1` istiyordu; libmpv kurulu
  olmayan sistemde süreç hiç başlamıyor, Ubuntu 24.04'te ise yalnızca `libmpv.so.2` olduğundan
  `libmpv2` paketi kurulu olsa bile açılmıyordu. Semboller artık çalışma anında çözülüyor.
- libmpv bulunamazsa oynatıcı başlatılmıyor; dağıtıma uygun kurulum komutunu ve
  `FREK_TV_LIBMPV` kaçış yolunu gösteren Türkçe bir ileti çıkıyor, kütüphane kullanılmaya
  devam ediyor.

### Eklendi
- `smoke-linux` iş akışı: derlenmiş Linux paketi temiz bir `ubuntu:24.04` imajında, libmpv
  kuruluyken ve kurulu değilken `xvfb` altında başlatılıp açılış izleri doğrulanıyor.
- Linux paketinin libmpv'ye sabit bağlı olmadığını doğrulayan kontrol ve `linux/smoke.sh`.

## [2.0.0] - geliştirmede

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
