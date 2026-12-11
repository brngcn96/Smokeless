# Smokeless — Plan

Plan yeniden kuruldu: 2026-12-03 · Faz 10 (tasarım sistemi) eklendi: 2026-12-06 · Durum (2026-12-11): Faz 1–11 bitti (Faz 8 commit'i
`aa0295a`, Faz 9 commit'i `ec7cf8e`, Faz 10 commit'i `99398dd`, Faz 11 commit'i `89a09f1`; cihazda kamera Faz 18'e ertelendi) · 37 suite'te 230 test · yayına kadar 7 faz (12–18)

> **Bu plan koddan çıkarıldı.** Asıl plan bulunamadı: repo'da yok, Claude hafızasında
> ve eski oturumlarda yok. `.gitignore`'daki `LEARNING.md` ve `Playground/` yerelde de
> yok. Biten fazlar commit'lerden ve koddaki "Faz N" yorumlarından kuruldu. Faz
> numaraları yol boyunca değişmiş (bkz. "Numaralandırma notu"); Faz 4 ve 5'in adı
> hiçbir yerde geçmiyor.
>
> Sıradaki fazların kaynağı: bildirimler, SPM ve widget koddaki ileriye dönük notlardan;
> fotoğraf, tanıtım akışı, Analytics, zorunlu güncelleme, AdMob, paywall ve yayın
> kullanıcının isteğinden (2026-12-03). Sıralama Claude'un önerisi, gerekçeleri
> "Sıralama" bölümünde.

Hedef (koddan çıkarım): sigarayı bırakma takipçisi. Bırakmadan beri geçen süre,
sigara isteklerinin tetikleyicilerle günlüğü, direnme örüntülerinin grafikleri. Proje
SwiftUI, SwiftData ve Swift 6 eşzamanlılığını öğrenerek yazılıyor; son faz App Store'da
yayın.

## Çalışma düzeni (2026-12-03'ten itibaren)

Kullanıcının isteği: her fazın kodunu Claude'dan almak, kodu kendisi yerine koymak,
derlemek; faz sonunda konu anlatımı almak.

**2026-12-08'den itibaren (Faz 10 Parça 3 ve sonrası) değişti:** kullanıcı kopyala-yapıştırın
vakit aldığını ve sanıldığı kadar öğretici olmadığını söyledi. Artık:

- **Kodu Claude doğrudan projeye yazar** (yeni dosya, mevcut dosyada değişiklik, test).
  Kullanıcı kod yapıştırmaz; Claude derler, testleri koşar, simülatörde bakar.
- **Kullanıcı okur.** Parça sonunda Claude kısa bir okuma rotası verir: hangi dosyanın
  hangi satırına, neye dikkat ederek bakılacağı (tıklanabilir yollarla).
- **Konu anlatımı SwiftUI kavramlarını öğretir.** Her parçada yeni geçen kavramlar
  ("`@ViewBuilder` nedir, burada neden kullandık") bizim kodumuzdan alıntılarla, UIKit
  karşılığıyla ve tuzaklarıyla, ayrıntılı anlatılır. Daha önce anlatılan kavram
  tekrarlanmaz, gerekirse ona atıf yapılır.
- **İsteğe bağlı pekiştirme:** anlatımın sonunda 3 kısa soru ve 5–10 dakikalık küçük bir
  görev; kullanıcı yaparsa Claude kontrol eder.
- Aşağıdaki maddelerden "kodu kullanıcı yazar" ve "Claude proje kodunu değiştirmez"
  bu tarihten sonra geçerli değil; diğerleri (parça parça ilerleme, hesaplar kullanıcıda,
  faz sonunda commit, API'lerin SDK'dan doğrulanması) aynen sürüyor.

Önceki düzen (2026-12-03 – 2026-12-08):

- **Kodu kullanıcı yazar, Claude verir.** Claude her parçayı tam haliyle verir ve
  nereye gideceğini açıkça söyler: yeni dosyaysa yolu (`Smokeless/Features/...`),
  mevcut dosyaysa hangi tipin ya da fonksiyonun içine, neyin yerine. Kısmi parça,
  "..." ya da yer tutucu yok. **Testler hariç (2026-12-07'den itibaren):** test
  dosyalarını `SmokelessTests` hedefine Claude kendisi ekler, kullanıcıya test kodu
  verilmez; mesajda yalnızca neyin test edildiği söylenir.
- **Claude proje kodunu değiştirmez.** Yalnızca `PLAN.md`'yi günceller (faz kutuları,
  en üstteki durum satırı) ve doğrulama komutlarını koşar.
- **Parça parça ilerlenir.** Kullanıcı parçayı koyar ve derler (⌘B). Derleme
  hatasında birlikte çözülür, sonraki parçaya geçilmez. Parça bitince Claude da
  derler, testleri koşar, gerekirse simülatörde bakar. Dokunma ya da gerçek cihaz
  gerektiren akışları açıkça söyler.
- **Hesap ve yapılandırma kullanıcıda.** Firebase konsolu, AdMob, App Store Connect,
  Xcode'da paket ekleme, capability ve Info ayarları. Claude bunlar için tam tıklama
  yollarıyla kısa adımlar verir.
- **Her fazın sonunda konu anlatımı.** O fazın konuları, projeye eklenen koddan
  alıntılarla ve UIKit/GCD karşılıklarıyla anlatılır. Her fazın konu listesi
  aşağıda kendi başlığında.
- **Faz sonunda commit.** Claude açıklamalı, İngilizce bir commit mesajı önerir
  (repo'daki mesajlar İngilizce).
- API'lerin varlığı ve hangi iOS sürümünde geldiği hafızadan değil, SDK'daki
  `.swiftinterface` dosyalarından doğrulanır (makinede Xcode 27, iOS 27 SDK).

## Kararlar

| Konu | Karar | Kaynak |
|---|---|---|
| Minimum iOS | 18.0; iOS 26 davranışları `#available` ile (`TabBarChrome`, `CardSurface`) | `9e8d411`, `2742400` |
| Araçlar | Xcode 26.4 ve Swift 6.3 ile yazıldı; makinede artık Xcode 27 var | README |
| Eşzamanlılık | Swift 6 dil modu, varsayılan izolasyon `MainActor`, Approachable Concurrency; saf tipler `nonisolated` | `project.pbxproj` |
| Bağımlılık | Şimdiye kadar yalnızca Apple framework'leri. Faz 14–16'da bilinçli istisna: Firebase (Analytics, Remote Config) ve Google Mobile Ads (UMP ile birlikte), SPM ile, yalnızca uygulama hedefine | README, 2026-12-03 |
| Mimari | Ekran başına ViewModel yok. Domain mantığı SwiftUI/SwiftData içermeyen değer tiplerinde; `@Observable` store yalnızca async iş akışı, iptal ve dallanan durum olan yerde (`MotivationStore`, `AirQualityStore`) | `MotivationStore.swift:10` |
| Navigasyon | Tek `@Observable` `AppRouter`; sekme başına bir path, rotalar `Hashable` enum | `AppRouter.swift` |
| Kalıcılık | SwiftData: `QuitAttempt` 1–N `CravingLog` (cascade, açık inverse). Tercihler `@AppStorage`'da; bırakma tarihi olgu olduğu için modelde | `SettingsView.swift:10-16` |
| Ağ | `Endpoint` (ne) → `APIClient` (nasıl) → Service (domain'e çeviri); typed throws `NetworkError`; söz için dummyjson, hava kalitesi için Open-Meteo | `Endpoint.swift:20-30` |
| Yerelleştirme | String Catalog, kaynak dil `tr`; ekranda görünen metin `LocalizedStringResource`, makinenin okuduğu metin asla yerelleştirilmez | `fcce199` |
| Test | Swift Testing; her SwiftData süiti kendi in-memory container'ını kurar; saat ve takvim enjekte edilir; ağ `MockTransport` ve `URLProtocol` stub'ı ile | `SmokelessTests/` |
| Cihaz | Yalnızca iPhone | `project.pbxproj` |

## Proje yapısı

```
Smokeless/
├─ App/              SmokelessApp (ModelContainer), RootView (TabView, TabBarChrome, global sheet)
├─ Core/
│  ├─ Models/        @Model tipleri, Codable enum'lar, CravingDraft, SampleData
│  ├─ Navigation/    AppRouter, sekmeler, rotalar
│  ├─ Networking/    Client/ (Endpoint, APIClient, HTTPTransport, NetworkError),
│  │                 Quote ve AirQuality servisleri, store'lar
│  ├─ Persistence/   CravingStore (@ModelActor)
│  ├─ Preferences/   StorageKey
│  ├─ QuitCalculator.swift, CravingAggregator.swift
├─ DesignSystem/     CravingButton, CardSurface, NetworkError+Message
├─ Features/         Today, Journal, Insights, AirQuality, Settings
└─ Localizable.xcstrings
SmokelessTests/      88 test (Swift Testing)
SmokelessUITests/    Xcode şablonu, gerçek test yok
```

## Fazlar

### [x] Faz 1 — SwiftUI temelleri ve mimari
- Uygulama iskeleti, `TabView` ve `Tab(value:)`, Ayarlar ekranı `@AppStorage` ile.
- "Her ekrana ViewModel şart değil" tartışması; ayrı bir store'un hangi durumda meşru
  olduğuna dair dört ölçüt (`MotivationStore.swift:10`).

### [x] Faz 2 — SwiftData
- `QuitAttempt` ve `CravingLog`, cascade ilişki, açık inverse.
- Bırakma tarihi `@AppStorage`'dan `QuitAttempt`'e taşındı: tercih değil, geçmişi
  olan bir olgu (`SettingsView.swift:37`).

### [x] Faz 3 — Hesaplama motoru
- `QuitCalculator`: geçen süre, içilmeyen sigara, biriken para, 11 sağlık kilometre
  taşı. Girdileri kendisi sınırlar, `now` dışarıdan gelir.
- `StorageKey` bu fazda aynı tercihleri okuyacak motor için toplandı (`StorageKey.swift:10`).
- Sayaç iki `TimelineView` temposuyla: saniyede bir süre, dakikada bir para ve sigara sayısı.

### [x] Faz 4–5 — (adları bilinmiyor; içerik ilk büyük commit'te, `9e8d411`)
Faz 1–3 dışında o commit'te olanlar:
- `AppRouter`: sekme başına path, iOS 26 tab bar davranışları ve iOS 18–25 yedeği.
- Günlük: predicate ile süzülen liste, kayıt detayı, `CravingDraft` ile form (typed throws).
- İstatistik: Swift Charts (günlük yığılmış çubuk, tetikleyici sıralaması), zaman aralığı.
- `CravingStore` (`@ModelActor`): toplu ekleme ve silme, `Sendable` özet; Debug'da
  500 örnek kayıt üretme.
- Ağ temelleri: günün sözü (`Quote`, `QuoteService`), `MotivationStore` durum makinesi,
  sözün güne göre `UserDefaults` önbelleği.
- 69 test.

### [x] Faz 6 — Ağ katmanı (`8411eaa`, 2026-09-08)
- `Endpoint` / `APIClient` / `HTTPTransport` ayrımı; iki kopya hata enum'u tek
  `NetworkError`'da birleşti, `.timedOut` eklendi.
- Hava kalitesi servisi (`AirQualityService`): wire → domain çevirisi, POSIX tarih
  ayrıştırma, koordinatların yerelleştirilmeden yazılması.
- `LoggingTransport`, `MockTransport`; `URLSession` gerçekten yalnızca bir süitte koşuyor.
- `NetworkError` mesajları arayüz katmanında (`NetworkError+Message.swift`), ileride
  ayrı modüle bölünecek katman yerelleştirmeye bağlanmasın diye.

### [x] Faz 7 — Yerelleştirme, Liquid Glass, erişilebilirlik
İki commit'e yayılmış:
- **Yerelleştirme** (`fcce199`, 2026-09-03): `tr` bildirilen dil oldu, String Catalog,
  model katmanında `LocalizedStringResource`, elle yazılmış `ElapsedFormatter`
  silinip yerine `Duration.formatted(.units(...))` geldi, ilk çoğul anahtarı.
- **"phase 7"** (`2742400`, 2026-09-22):
  - Hava kalitesi ekranı uçtan uca: `AirQualityStore`, saatlik `LineMark` grafiği,
    `current(at:)` ile şimdiye en yakın geçmiş ölçüm.
  - Liquid Glass: `CardSurface` (iOS 26'da `glassEffect`, öncesinde düz zemin),
    `GlassEffectContainer`; yalnızca yüzen yüzeylerde.
  - Kilometre taşları ekranına zoom geçişi (`matchedTransitionSource`); namespace
    `TodayTab`'da, parametreyle iniyor.
  - Dynamic Type (`ViewThatFits`, ölçeklenen sayaç) ve VoiceOver (birleşik öğeler,
    sayaç dakika hassasiyetinde okunuyor, grafik özetleri).
  - 88 test.

### Numaralandırma notu
Fazlar yol boyunca yeniden numaralanmış:
- İlk commit'te (`9e8d411`) String Catalog "Faz 6", bildirim/widget/deep link "Faz 7"
  olarak geçiyordu (`AppRouter.swift:98`, `QuitCalculator.swift:15`).
- Yerelleştirme yapılırken kendine "Faz 7" dedi, sonra gelen ağ katmanı "Faz 6".
  Ayarlar'daki "Bildirimler Faz 7'de devreye girecek" notu o sırada numarasız hâle
  getirildi; yani bildirimler ileriye kaydı.
- `AirQualityService`'teki eski "Görev 6'da birleşecek" notu, ağ işinin ayrıca
  görevlere bölündüğünü gösteriyor (`NetworkError.swift:14`).
- Kodda "Faz 9: SPM'e bölme" diye geçiyor (`NetworkError+Message.swift:14`); bu planda
  SPM Faz 12 oldu. Kod yorumlarındaki faz numaraları eski plana aittir.
- 2026-12-06: tasarım sistemi Faz 10 olarak araya girdi; eski Faz 10–17 şimdi 11–18.

## Bakım (Faz 8'den önce)

Doğrulama (2026-12-03, Xcode 27.0, iPhone 17 simülatörü, `-only-testing:SmokelessTests`):
uygulama hedefi uyarısız derleniyor ve bağlanıyor; test hedefi derlenmiyor:

- [x] `SmokelessTests.swift:501`: `actor CountingQuoteService: QuoteService`, "cannot
  conform to global-actor-isolated protocol". `QuoteService` uygulama hedefinin
  varsayılan izolasyonuyla `MainActor` sayılıyor.
- [x] `NetworkingTests.swift:131`: `Endpoint.randomQuote` `MainActor`'da, test
  fonksiyonu izolasyonsuz.
- Muhtemel çözüm: sözleşmeyi ve `Endpoint` uzantılarını açıkça `nonisolated` yapmak
  (amaçları zaten her yerden çağrılabilmek). Düzeltmeden sonra 88 testin hepsi koşulmalı.
- 2026-12-05: çözüm doğrulandı (Faz 8 Parça 4). Yalnızca `QuoteService` tarafını
  düzeltmek yetmedi: aynı türden üç hata daha `Endpoint.airQuality` için çıktı
  (`NetworkingTests.swift:145,162,184`), yani `AirQualityService` ve uzantısı da
  `nonisolated` olmalı. Dört `nonisolated` ile 88 eski test geçiyor.

Diğer bulgular:
- [ ] README eskimiş: dört sekme ve Settings sekmesi diyor (Ayarlar İstatistik'ten
  açılıyor), `SigarasizApp.swift` (dosya `SmokelessApp.swift`), silinmiş
  `ElapsedFormatter` ve testleri, "35 test" (88), "yerelleştirme yok", Hava Kalitesi
  ve ağ katmanı yok, ekran görüntüleri `Screenshots/` (gitignore'da, yerelde yok).
- [x] Uygulama ikonu yok (`AppIcon.appiconset` yalnızca `Contents.json`). Faz 10'da
  maskottan çizilebilir; en geç Faz 18. → Faz 10 Parça 9'da kapandı (Light/Dark/Tinted).
- [ ] UI testleri Xcode şablonu.
- [ ] `knownRegions`'da `en` var ama İngilizce çeviri yok (121 anahtarın hepsi
  yalnızca `tr`). Karar: İngilizce çevrilecek mi, yoksa yalnızca Türkçe mi? Mağaza
  dilini de belirler (Faz 18).

## Sıralama

| Faz | Konu | Neden bu sırada |
|---|---|---|
| 8 | Bildirimler ve deep link | Hazırlığı kodda var (`AppRouter.show`, Ayarlar'daki hatırlatıcı); tanıtım akışı bildirim iznini yerinde sorabilsin diye önce |
| 9 | Bırakma günü fotoğrafı | İlk şema değişikliği: `VersionedSchema` burada kurulur; tanıtım akışı fotoğraf adımını kullanır |
| 10 | Tasarım sistemi ve görsel yenileme | Figma'daki sistem hazır (2026-12-06). Tanıtım akışı (11) maskotu, illüstrasyonları ve yeni bileşenleri kullanır; widget (13) aynı renkleri ve maskotu taşır; Analytics'ten (14) önce ekranlar son hâlini alır. Faz 9'un fotoğraf kartı burada yeni dile geçer |
| 11 | Tanıtım akışı | Tanıtılacak ve ilk açılışta kurulacak her şey (tarih, alışkanlık, fotoğraf, bildirim) hazır olunca |
| 12 | SPM'e bölme | Widget'ın ve olay modelinin paylaşacağı çekirdek modül; Firebase pakete girmesin diye ondan önce |
| 13 | Widget | Paketi kullanır; fotoğrafı ve sayacı ana ekrana taşır |
| 14 | Firebase Analytics ve olaylar | Bütün ekranlar varken olaylar tek seferde bağlanır; sonraki fazlar kendi olaylarını ekler |
| 15 | Zorunlu güncelleme (Remote Config) | Firebase kurulu; mekanizma yalnızca onu içeren sürümlerde çalıştığı için 1.0'a girmeli |
| 16 | AdMob | Rıza (UMP) ve izleme izni (ATT), Analytics'in rıza ayarına da bağlanır |
| 17 | Paywall ve uygulama içi satın alma | "Reklamsız" gibi bir premium hakkı reklamlar varken anlamlı; satın alma olayları Analytics'e gider |
| 18 | App Store'da yayın | Son faz |

Faz 12–13 (SPM, widget) yayın için şart değil; zaman daralırsa yayından sonraya
alınabilir. Faz 14–17'nin yayından önce olması gerekiyor.

## Sıradaki fazlar

### [x] Faz 8 — Bildirimler ve deep link
Kodda hazırlığı var: `AppRouter.show(_:)` deep link için yazılmış; Ayarlar'da
hatırlatıcı açılıp saati seçiliyor, ama yalnızca tercih olarak kaydediliyor
(`SettingsView.swift:138`).
- İzin akışı: hatırlatıcı açılınca sorulur; reddedilirse Ayarlar'a yönlendirme.
- Günlük hatırlatıcı: `reminderEnabled`/`reminderMinutes` → takvim tetikleyicili
  bildirim; ayar değişince ve sıfırlamada yeniden planlanır.
- Kilometre taşı bildirimleri; bırakma tarihi değişince yeniden planlanır.
- Bildirime dokununca ilgili ekran (`router.show(.allMilestones)` gibi); URL şeması
  ve `onOpenURL` (Faz 13'teki widget aynı yolu kullanır).
- "Hangi bildirim ne zaman" hesabı saf değer tipi olarak, testli.
- **Parçalar** (2026-12-05; kullanıcı Bakım'ı atlayıp Faz 8'le başladı, Bakım'ın test
  düzeltmesi Parça 4'e girdi):
  - [x] 1. `DeepLink` (adres ↔ hedef, saf) ve `AppRouter.open(_:)`. "İstek geldi"
    sayfasının durumu `RootView`'dan router'a taşınır. Adres çözümü Mac'te denendi
    (büyük harf, başka şema, bilinmeyen host, fazladan yol). 2026-12-05: kullanıcı
    yerleştirdi (dosya adı `Deeplink.swift`), kod denenen kopyayla aynı, uyarısız
    derleniyor; simülatörde "İstek geldi" sayfası router üzerinden açılıyor.
    `Localizable.xcstrings`'e Faz 7'nin toplanmamış 6 erişilebilirlik metni girdi
    (derlemede Xcode ekledi, bu parçayla ilgisiz).
  - [x] 2. URL şeması (kullanıcı, Xcode: Info › URL Types, `smokeless`) ve `RootView`'da
    `onOpenURL`. Claude'un geçici kopyadaki denemesi (iPhone 18 Pro simülatörü):
    İstatistik sekmesindeyken `smokeless://milestones` Bugün'e geçip Kilometre
    Taşları'nı açtı, `smokeless://log` sayfayı açtı. Uygulama arka plandayken sistem
    "Open in Smokeless?" diye soruyor, öndeyken sormuyor. 2026-12-05: kullanıcı
    `onOpenURL`'ü ekledi (derleniyor) ve dosyayı `DeepLink.swift` olarak yeniden
    adlandırdı. Ardından URL Types'ı ekledi: Xcode `Smokeless/Info.plist`'i oluşturdu,
    synchronized folder'da kaynak olarak kopyalanmasın diye istisnaya aldı ve
    `INFOPLIST_FILE`'ı ayarladı (yanına SDK koşulsuz `INFOPLIST_KEY_*` kopyaları da
    ekledi, zararsız). Claude'un doğrulaması: uygulama kapalıyken
    `smokeless://air-quality` soğuk açılışta doğrudan Hava Kalitesi'ni açtı.
  - [x] 3. `NotificationPlan` (saf): tercihler, bırakma zamanı ve `now`'dan planlanacak
    bildirimler (günlük hatırlatıcı, gelecekteki kilometre taşları), her birinin
    bağlantısıyla. Claude'un denemesi: geçici kopyada uyarısız derleniyor, derleyici
    üç metni kataloğa çıkarıyor (`%@ sigarasız` dahil); Mac'te 7 senaryo (hepsi açık,
    deneme yok, ikisi kapalı, taş tam şimdi, bozuk dakika 2000 ve -5, 11 yıl sonra).
    2026-12-05: kullanıcı `Core/Notifications/NotificationPlan.swift`'i yerleştirdi,
    kod denenen kopyayla aynı, üç metin katalogda, proje uyarısız derleniyor.
  - [x] 4. Testler: Bakım'daki iki derleme hatasının düzeltmesi (`QuoteService.swift`
    ve `AirQualityService.swift`'te protocol ve `Endpoint` uzantısı başına
    `nonisolated`, toplam dört kelime) ve yeni `SmokelessTests/NotificationTests.swift`
    (`DeepLink` 5 test, `NotificationPlan` 9 test). Claude'un denemesi (geçici kopya,
    iPhone 18 Pro, paralel kapalı): test hedefi uyarısız derleniyor, 21 suite'te
    102 testin hepsi geçiyor (88 eski + 14 yeni). 2026-12-05 ilk kontrol: test dosyası
    içerik olarak aynı ama adı `NotificationTests.swift.swift` olmuş; dört `nonisolated`
    diske yazılmamış (iki ağ dosyası 15 Ekim'den beri değişmemiş), test hedefi aynı
    hatalarla derlenmiyor. Kullanıcı dosyayı `git mv` ile yeniden adlandırdı; dört
    `nonisolated`'ı kullanıcının isteğiyle Claude ekledi (bu düzeltmeye özel bir
    istisna, çalışma düzeni değişmedi). Kullanıcının projesinde: 21 suite'te 102 test
    geçiyor, uyarı yok.
  - [x] 5. `NotificationScheduler`: `UNUserNotificationCenter` sarmalayıcısı (izin
    durumu, izin isteği, planı uygulama). Yeni dosya
    `Core/Notifications/NotificationScheduler.swift`: `NotificationPermission` (üç
    durum), `@Observable NotificationScheduler` (`refreshPermission`,
    `requestPermission`, `apply(_:now:)`: hepsini sil, plandakileri ekle; üst üste
    çağrılara karşı sayaç), `PlannedNotification.request(at:)` (günlük: takvim
    tetikleyicisi; taş: süre tetikleyicisi, en az 1 sn) ve `link(from:)` (`userInfo`
    → `DeepLink`). `NotificationTests.swift`'e "Bildirim isteği" suite'i (4 test).
    2026-12-05: kullanıcı yerleştirdi; testteki eksik `import UserNotifications`'ı
    (`MemberImportVisibility`) kullanıcının "testler fail oldu kontrol et" isteği
    üzerine Claude ekledi. 22 suite'te 106 test geçiyor.
  - [x] 6–8: kullanıcının isteğiyle ("bu fazın kalanını sen bitir sonraki faza geç",
    2026-12-05) Claude doğrudan projede yaptı. Bu istisna yalnızca Faz 8'in kalanı
    içindi; Faz 9'dan itibaren düzen yine "kodu kullanıcı yerleştirir".
  - [x] 6. `AppDelegate` (`@UIApplicationDelegateAdaptor`). Yeni dosya
    `App/AppDelegate.swift`: `@Observable`, `didFinishLaunching`'de bildirim merkezinin
    delegesi; öndeyken banner/liste/ses, dokununca `userInfo` → `DeepLink` →
    `pendingLink`. `SmokelessApp`'e `@UIApplicationDelegateAdaptor`; `RootView`
    `@Environment(AppDelegate.self)` ile okuyup `onChange(of:initial: true)` ile
    `router.open`'a veriyor ve `nil`'e çekiyor; önizlemeye `.environment(AppDelegate())`.
    **Doğrulamada bulunan çökme:** delege metotları önce `nonisolated async` yazılmıştı.
    Swift bunları Objective-C'nin `completionHandler`'lı sürümüne köprülüyor ve handler'ı
    `Task`'ın bittiği thread'de çağırıyor; `nonisolated` olunca bu arka plan havuzu.
    UIKit dokunma sonrası handler'da ana thread şartı arıyor
    (`_performBlockAfterCATransactionCommitSynchronizes`) ve uygulama SIGABRT ile
    kapanıyordu (çökme raporu `Smokeless-2026-12-05-233623.ips`). Düzeltme:
    `nonisolated` ve `MainActor.run` kalktı, metotlar `MainActor`'da `async`; Approachable
    Concurrency uyumu "isolated conformance" olarak çıkarıyor. Artık `Task` ana
    thread'de koşuyor, handler da orada çağrılıyor.
  - [x] 7. Ayarlar ve eşitleme. Yeni `Core/Notifications/NotificationSync.swift`
    (`ViewModifier`): tercihler (`@AppStorage`), etkin deneme (`@Query`), `scenePhase`
    ve izin durumundan bir `Trigger` (Equatable) kuruyor, `.task(id: trigger)` ile
    değiştiğinde ve uygulama öne her gelişinde `scheduler.apply(plan)`. `RootView`
    scheduler'ı environment'a koyuyor, modifier environment'ın içinde.
    `NotificationPlan` `Equatable` oldu. `StorageKey`'e
    `milestoneNotificationsEnabled` (varsayılan kapalı: izin yalnızca kullanıcı bir
    anahtarı açınca soruluyor). Ayarlar'da "Bildirimler" bölümü: günlük hatırlatıcı +
    saat, "Kilometre taşları" anahtarı; açılınca izin `notDetermined` ise soruluyor;
    izin reddedilmiş ve bir anahtar açıksa "Ayarlar'ı aç" satırı
    (`UIApplication.openNotificationSettingsURLString`) ve uyarı footer'ı. Eski
    "Bildirimler henüz devrede değil" notu kalktı; sıfırlama yeni anahtarı da
    sıfırlıyor. DEBUG geliştirici bölümüne "5 sn sonra deneme bildirimi" ve "Bekleyen
    bildirim" sayacı (`NotificationScheduler`'ın DEBUG uzantısı).
  - [x] 8. Doğrulama (iPhone 18 Pro simülatörü, kullanıcının projesinden derleme):
    anahtar açılınca izin penceresi çıkıyor; reddedilince "Ayarlar'ı aç" ve uyarı
    görünüyor; iOS Ayarları'ndan izin verip dönünce öne geliş eşitlemesi izni
    tazeliyor, uyarı kalkıyor, 10 kilometre taşı planlanıyor (16:44'ten beri geçen
    süreye göre doğru), hatırlatıcıyla 11; deneme bildirimi doğru başlık ve metinle
    geliyor ve bekleyenlerden düşüyor; `simctl push` banner'ı gösteriyor; uygulama
    öndeyken banner'a dokununca Bugün › Kilometre Taşları açılıyor (çökme
    düzeltmesinden sonra); iki anahtar kapanınca bekleyen 0. 106 test geçiyor, uyarı
    yok. Simülatör tercihleri başlangıçtaki gibi kapalıya döndürüldü (bildirim izni
    verilmiş kaldı).
    **Simülatörde denenemeyenler (gerçek cihazda bakılacak):** ana ekrandaki banner'a
    ve Bildirim Merkezi'ndeki bildirime simülatörün sentetik dokunuşu uygulamayı
    açmıyor (yalnızca kapatıyor ya da "Open" düğmesini gösteriyor); bu yüzden arka
    plandan ve soğuk açılıştan dokunma cihazda denenmeli (aynı delege metodu, soğuk
    açılışta `onChange(initial: true)`). "Ayarlar'ı aç" simülatörde Ayarlar'ın kök
    sayfasını açıyor, cihazda uygulamanın bildirim sayfasını açması beklenir. Gerçek
    saatte planlanmış bir bildirimin gelmesi de cihazda.
  - **Katalog:** Ayarlar'ın yeni metinleri ("Ayarlar'ı aç", izin uyarısı, kilometre taşı
    footer'ı, geliştirici düğmeleri) `Localizable.xcstrings`'te henüz yok; komut
    satırı derlemesi kataloğa yazmıyor. Kullanıcı Xcode'da bir kez ⌘B yapınca eklenir.
- **Konu anlatımı:** `UNUserNotificationCenter` ve izin durumları, bildirim delegesi
  ve `@UIApplicationDelegateAdaptor` (UIKit'teki AppDelegate karşılığı), URL şeması
  ve `onOpenURL`, router'la programatik navigasyon. 2026-12-05'te verildi; ek olarak
  `.task(id:)` ile bildirimsel eşitleme, sayaç (generation), tetikleyici türleri ve
  delegede `MainActor` / `completionHandler` çökmesi.
- **Bitti sayılır:** hatırlatıcı ve kilometre taşı bildirimleri gerçekten geliyor,
  dokununca doğru ekran açılıyor; Ayarlar'daki "henüz devrede değil" notu kalkıyor.

### [x] Faz 9 — Bırakma günü fotoğrafı
İstek (2026-12-03): sigarayı bıraktığın gün için kamerayla fotoğraf çekmek ya da
galeriden seçmek. Fotoğraf ekranda durur, altında "Yola başladığın günü unutma" yazar.
- **Yer:** Bugün ekranında bir kart: fotoğraf ve altında yazı. Fotoğraf yokken kart
  ekleme çağrısı gösterir. Kartta değiştirme ve kaldırma.
- **Galeri:** SwiftUI `PhotosPicker` (PhotosUI). Sistem seçicisi yalnızca seçilen
  fotoğrafı verir, izin istemez.
- **Kamera:** SwiftUI'da kamera seçicisi yok (iOS 27 SDK'da da yok, 2026-12-03'te
  bakıldı). `UIImagePickerController`, `UIViewControllerRepresentable` ve
  `Coordinator` ile sarılır. `NSCameraUsageDescription` gerekir. Simülatörde kamera
  yok: kamera yoksa yalnızca galeri seçeneği gösterilir, kamera gerçek cihazda denenir.
  (2026-12-07: iOS 27 simülatöründe sahte bir kamera var, menüde görünüyor ama çekmiyor;
  gerçek çekim yine cihazda.)
- **Saklama:** fotoğraf denemeye ait: `QuitAttempt.photo: Data?`,
  `@Attribute(.externalStorage)` (büyük veri veritabanının dışında, ayrı dosyada).
  Kaydetmeden önce küçültülür ve sıkıştırılır.
- **Şema:** projenin ilk model değişikliği. `VersionedSchema` (V1: bugünkü modeller,
  V2: fotoğraflı) ve `SchemaMigrationPlan` burada kurulur. İsteğe bağlı alan eklemek
  hafif göçle de olurdu, ama sonraki değişiklikler (Faz 13'te App Group'a taşıma) için
  zemin şimdi hazırlanır. README'deki "göç planı yok" eksiği kapanır.
- VoiceOver: fotoğrafın erişilebilirlik etiketi; yazı Dynamic Type ile.
- **Parçalar** (2026-12-05; Faz 9'dan itibaren düzen yine "kodu kullanıcı yerleştirir"):
  - [x] 1. Versiyonlu şema zemini, davranış değişmez. Yeni
    `Core/Persistence/SmokelessSchema.swift`: `SchemaV1` (şimdilik bugünkü sınıfları
    gösteriyor), tek sürümlü ve adımsız `SmokelessMigrationPlan`,
    `ModelContainer.smokeless(configuration:)` fabrikası. `SmokelessApp` container'ı
    `init`'te açıyor (açılamazsa `fatalError`: boş veritabanıyla devam etmek veriyi
    silinmiş gösterirdi) ve `.modelContainer(container)`; `SampleData` aynı fabrikayı
    bellekte kullanıyor. Yeni `SmokelessTests/SchemaTests.swift` (3 test: planın son
    sürümü, Faz 1–8'in sürümsüz dosyası planla açılıyor ve veri yerinde, planlı dosya
    kapatılıp açılıyor). Claude'un denemesi (geçici kopya): uyarısız derleniyor,
    23 suite'te 109 test geçiyor. 2026-12-06: kullanıcı yerleştirdi; test kodu yanlışlıkla
    `SmokelessTests.swift`'in üstüne yapıştırılmıştı (eski ~600 satır test silinmişti).
    Faz 8 commit'i sırasında fark edildi: Claude içeriği `SchemaTests.swift`'e taşıdı,
    `SmokelessTests.swift`'i `2742400`'den geri yükledi, Faz 8'i (`aa0295a`) Parça 1'siz
    commit'ledi. Kullanıcının projesinde 109 test geçiyor; simülatördeki mevcut veri
    (16:44'teki deneme) planla açıldı, çökme yok.
  - [x] 2. Şema V2: V1'in sınıfları `SchemaV1` içine donmuş kopya olarak taşınır, canlı
    `QuitAttempt`'e `photo: Data?` (`@Attribute(.externalStorage)`), `SchemaV2` ve V1→V2
    hafif göç adımı. Test: V1 dosyası V2'ye taşınıyor, veri yerinde, `photo` boş.
    README'deki "No schema migration plan yet" maddesi güncellenir. Claude'un denemesi
    (geçici kopya, 2026-12-06): uyarısız derleniyor, 23 suite'te 109 test (göç testi ve
    fotoğrafın gidip gelmesi dahil). Geçici kopya test host olarak simülatörde açılınca
    kullanıcının simülatördeki gerçek Faz 1–8 dosyasını V2'ye taşıdı: `ZPHOTO` sütunu
    eklendi, 1 deneme ve 1 kayıt yerinde, çökme yok. Donmuş V1 kopyası gerçek dosyayla
    birebir uyuyor. Yan etkisi: bu simülatörde Parça 1'lik derleme artık açılmaz (V2
    dosyasını tanımıyor); Parça 2 yerleşince düzelir.
    2026-12-06: kullanıcı yalnızca `SchemaV1+Models.swift`'i yerleştirdi (başlık iki kez
    yapışmıştı), sonra "parça 2'yi sen yap" dedi. Claude kalanını projeye koydu
    (`SmokelessSchema.swift`, `QuitAttempt.photo`, `SchemaTests.swift`, README'deki iki
    eskimiş madde: bildirimler ve göç planı), çift başlığı temizledi. Kullanıcının
    projesinde 109 test geçiyor; simülatördeki V2'ye taşınmış veri kullanıcının
    derlemesiyle açılıyor.
  - [x] 3. Fotoğraf hazırlama (saf, testli): ImageIO ile küçültme (uzun kenar sınırı,
    yön düzeltmesi) ve JPEG sıkıştırma; bellek dostu (görüntüyü tam boyutta açmadan). Yeni
    `Core/Photos/PhotoProcessor.swift`: `process` (senkron) ve `@concurrent prepare`
    (arka plan), `CGImageSourceCreateThumbnailAtIndex` (uzun kenar 1600, EXIF yönü
    uygulanıyor, küçük görüntü büyütülmüyor), JPEG 0.8, EXIF/GPS çıktıya taşınmıyor,
    typed throws (`Failure.unreadable/.encodingFailed`). Yeni
    `SmokelessTests/PhotoProcessorTests.swift` (6 test: küçültme, büyütmeme, yön, GPS,
    bozuk veri, async). Claude'un denemesi (geçici kopya): uyarısız, 24 suite'te 115 test.
    2026-12-07: kullanıcı yerleştirdi (test dosyasının başlık yorumunda "PhotoProcessorTests
    2.swift" yazıyor, zararsız); projede 24 suite'te 115 test geçiyor.
  - **Karar (2026-12-07, kullanıcı sordu): ayrı ViewModel yok.** Kalıcı veri SwiftData
    modelinde ve `@Query` ile view'a geliyor; mantık saf tiplerde ve testli
    (`PhotoProcessor`, Faz 8'de `NotificationPlan`). Kartın kendi durumu (seçim, işleniyor,
    hata, onay penceresi) birkaç `@State`. Projedeki desen aynı: `@Observable` yalnızca
    birden çok ekranın paylaştığı ya da yaşam döngüsü olan servislerde (`MotivationStore`,
    `AirQualityStore`, `NotificationScheduler`, `AppRouter`). Kart büyür, aynı kurallar
    başka ekranda da gerekir ya da view'da test edilemeyen bir karar birikirse küçük bir
    `@Observable` tipe çıkarılır.
  - [x] 4. Kamera: `CameraPicker` (`UIViewControllerRepresentable` + `Coordinator`);
    `NSCameraUsageDescription` kullanıcıda (Xcode, Info). Yeni
    `Features/Today/CameraPicker.swift`: `onCapture(Data)` ve `onCancel` closure'ları
    (kapatmak çağıranın işi, Coordinator ekransız test edilebiliyor), `isAvailable`
    (simülatörde yok), Coordinator `UIImage` → JPEG (kalite 1, yön EXIF'te kalıyor).
    Yeni `SmokelessTests/CameraPickerTests.swift` (3 test: çekim, görüntüsüz sonuç,
    vazgeç). Claude'un denemesi (geçici kopya): uyarısız, 25 suite'te 118 test.
    2026-12-07: kullanıcı iki dosyayı yerleştirdi (denenenle aynı) ve izin metnini Info
    sekmesinden ekledi; Xcode bunu `Info.plist`'e değil `INFOPLIST_KEY_NSCameraUsageDescription`
    build ayarı olarak yazdı (Debug ve Release), derlenen uygulamanın Info.plist'inde var.
    Projede 25 suite'te 118 test geçiyor.
  - [x] 5. Bugün kartı: fotoğraf ve "Yola başladığın günü unutma", boşken ekleme
    çağrısı; `PhotosPicker` ile galeri, cihazda kamera varsa kamera; değiştir ve
    kaldır (onaylı); VoiceOver etiketi. Yeni `Features/Today/QuitPhotoCard.swift`
    (`attempt: QuitAttempt` alıyor, durum birkaç `@State`; tek `Menu`: Galeriden seç,
    kamera varsa Fotoğraf çek, fotoğraf varsa Fotoğrafı kaldır; galeri
    `.photosPicker(isPresented:…, preferredItemEncoding: .current)` + `loadTransferable(type:
    Data.self)`, kamera `fullScreenCover` içinde `CameraPicker`; ikisi de
    `PhotoProcessor.prepare` → `attempt.photo`; işlenirken kartın üstünde `ProgressView`,
    okunamayan dosyada uyarı; kaldırma `confirmationDialog` ile). `TodayView`'da
    `MotivationCard()`'ın üstüne `if let attempt = activeAttempt { QuitPhotoCard(…) }`.
    Claude'un denemesi (geçici kopya, simülatör, 2026-12-07): uyarısız derleniyor; boş kart
    kilometre taşlarının altında; galeriden seçilen fotoğraf kartta, arka plana alınınca
    satırda 38 baytlık referans, `_EXTERNAL_DATA`'da 477 KB'lık 1600×1068 JPEG, GPS yok.
    **iOS 27 simülatöründe kamera var** (`isSourceTypeAvailable(.camera)` true, sahte gri
    önizleme açılıyor, izin sorulmadı); deklanşör bir şey çekmiyor, Vazgeç kapatıyor,
    fotoğraf yerinde kalıyor. Kaldır › onay › Kaldır: kart boş duruma dönüyor, satırda
    `ZPHOTO` NULL, ayrı dosya siliniyor (kullanıcının simülatör verisi böylece eski
    hâline döndü). Testi Claude ekledi (yeni kural): `SmokelessTests/QuitPhotoTests.swift`
    (3 test: hazırlanan fotoğraf kaydedilip dosya yeniden açılınca 1600×1200 ve GPS'siz,
    kaldırınca alan boş ve ayrı dosya siliniyor, görüntü olmayan veri denemeye yazılmıyor);
    kullanıcının projesinde 26 suite'te 121 test geçiyor. Kart kodu kullanıcıya verildi.
    2026-12-07: kullanıcı iki parçayı yerleştirdi (kart taslakla aynı, yalnızca Xcode'un
    başlık satırı; `TodayView`'da bir boş satır eksik, zararsız). Uyarısız derleniyor,
    26 suite'te 121 test geçiyor; kullanıcının derlemesi simülatörde açılıyor, boş kart
    kilometre taşlarının altında, mevcut veri yerinde. Yeni metinler String Catalog'a
    henüz düşmedi (komut satırı derlemesi kataloğu güncellemiyor; kaynak dil `tr` ve tek
    dil, ekranı etkilemiyor); Xcode'da bir derlemeyle eklenir.
  - [x] 6. Doğrulama: simülatörde galeriden ekleme, değiştirme, kaldırma; göçten sonra
    eski veri yerinde; gerçek cihazda kamera.
    Parça 5'in denemesinde yapılanlar (aynı kod, geçici kopya): galeriden ekleme,
    kamerada vazgeç, onaylı kaldırma, eski veri yerinde. Kalan: kullanıcının derlemesiyle
    değiştirme (fotoğraf varken yeniden seçme) ve yeniden açınca durması; gerçek cihazda
    kamerayla çekim (kullanıcı).
    2026-12-07, kullanıcının derlemesiyle (simülatör): galeriden ekleme (çiçek), "…" ›
    Galeriden seç ile değiştirme (yaprak): `_EXTERNAL_DATA`'da tek dosya kaldı, eskisi
    silindi; 1600×1063 JPEG, 307 KB, GPS bölümü yok. Uygulama kapatılıp açılınca fotoğraf
    yerinde. Kaldır › onay › Kaldır: kart boş, `ZPHOTO` NULL, klasör boş; 1 deneme ve 1
    kayıt yerinde (veri denemeden önceki hâlinde). Simülatör kısmı bitti; kalan yalnızca
    gerçek cihazda kamerayla çekim (kullanıcı).
    2026-12-07: kullanıcının cihazı yok ("cihaz yok, atla"). Cihazda kamerayla çekim
    Faz 18'in TestFlight turuna ertelendi (orada "gerçek cihazda son tur (kamera, …)"
    maddesi var). Kamera yolunun ekransız kısmı testli (`CameraPickerTests`: Coordinator
    görüntüyü JPEG'e çevirip `PhotoProcessor`'a veriyor); denenmemiş kalan, izin
    penceresi ve gerçek çekimin karta gelmesi.
- **Konu anlatımı:** PhotosUI ve `Transferable`, `UIViewControllerRepresentable` ve
  `Coordinator` (UIKit delegate'ini SwiftUI'a köprülemek), izin metinleri, SwiftData
  external storage, `VersionedSchema` ve göç planı.
- **Bitti sayılır:** kamera (cihazda) ve galeriden fotoğraf eklenip değiştirilip
  kaldırılabiliyor; uygulama yeniden açılınca duruyor; eski verili kurulum göçle açılıyor.

### [x] Faz 10 — Tasarım sistemi ve görsel yenileme
İstek (2026-12-06): Figma'da kurulan tasarım sistemini uygulamaya geçirmek ve
ekranları ona göre yeniden düzenlemek (refactor). Kaynak:
https://www.figma.com/design/cQkfoFum0wIgUJ5On6sFXC — Foundations (renk, tipografi,
spacing, ikon, illüstrasyon, hareket ve geri bildirim), Components (29 bileşen;
Skeleton Figma yerine kodda), Examples (Bugün Light/Dark, "İstek geldi" sheet'i). Düzen Faz
9'daki gibi: kodu kullanıcı yerleştirir.
- **Kararlar (2026-12-07, kullanıcı: "figmayı esas alalım ve yeni bileşenlere geçelim"):**
  - Figma tek kaynak. Ekran kenar boşluğu 16 (`layout/screen-margin`; kodda bugün 20).
  - İstek formu Figma'daki sheet gibi: tetikleyiciler çip (Chip / Tone=Craving),
    Direndim/İçtim iki büyük buton, şiddet `Slider` (1–10, `featureCravingVivid`).
  - Renklere erişim Xcode'un ürettiği sembollerle (`Color.accentDefault`,
    `.foregroundStyle(.labelSecondary)`); Figma'daki `Color.DS.accentDefault` yazımı
    yerine. Ayar zaten açık (`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`),
    elle yazılmış 49 satırlık eşleme gerekmiyor. Ölçüler `DS.Space/Radius/Size/Layout`;
    rakamla başlayan adlar yazıyla (`space/2xl` → `DS.Space.twoXL`).
  - Kontrast (Claude'un hesabı, Figma'nın Light/Dark tablosundan): kart yüzeylerinde
    bütün metin token'ları AA. İki istisna, ikisi de yalnızca kalın/büyük metinde
    (3:1) kullanılır: krem ekran zemininde (`bgGrouped`) renkli metin Light'ta 4.28
    (accent, success, craving; toolbar düğmeleri bu yüzden sorun değil, küçük normal
    renkli metin krem zemine konmaz) ve destructive tinted butonda kırmızı yazı 4.21.
  - `bg/scrim`'in Dark değeri Figma'da yok ("rgba (alpha)"); %60 siyah kondu (Light %40).
    Sheet karartmasını sistem çizdiği için kodda şimdilik kullanılmıyor.
- **Karar verildi (2026-12-06):** maskotun adı Pofi ("pofuduk" ve "puff"tan; nefes
  alınca balon gibi şişer). İlk tasarımdaki yapraklı "Filiz" bırakıldı.
- **Karar verildi (2026-12-07, kullanıcı: "Evet, ekle"):** tasarım "native ama
  ruhsuz" kalmasın; daha canlı olsun. Kural: hareket süs değil, anlam taşır (geri
  bildirim, yönlendirme ya da kutlama); ekranda tek yıldız; dokunuşa 150 ms içinde
  karşılık; Reduce Motion'da sade hâl. Ortak bir hareket ve haptic dili (Parça 2),
  Pofi'nin ritmiyle nefes alan skeleton, kayan sayılar, istek anında Pofi'yle nefes,
  veriye tepki veren Pofi. Fikirlerin kaynağı bu oturumdaki öneri listesi.
  Figma durumu (2026-12-07): Foundations'a "Motion & Feedback" bölümü eklendi
  (FOUNDATIONS · 06: başlık, dört ilke, dört hareket token'ı ve eğrileri, süre bütçesi)
  ve Dimensions koleksiyonuna 7 `motion/*` değişkeni (ms, code syntax `DS.Motion.*`).
  Yarım kalanlar: haptic sözlüğü, animasyon desenleri ve Reduce Motion tablosu
  (Foundations), Skeleton bileşenleri, iskelet kartları ve Quote Card / Loading'in
  nefes alması (Components · 06). Figma MCP'nin Starter plan limiti dolduğu için
  durdu (2026-12-08'de hâlâ kapalı).
- **Karar verildi (2026-12-08, kullanıcı: "Evet, güncelle"):** ücretli Figma planı
  alınmıyor. Figma'nın kalan kısmı isteğe bağlı, Faz 10'u beklemez. Figma'da
  kurulmuş olanlar (renk, tipografi, spacing, bileşenler, Pofi, Examples) kaynak
  olmaya devam eder. Hareket, haptic ve skeleton için kaynak kod: Parça 2'deki
  maddeler ve bileşenlerin Light/Dark `#Preview`'ları; animasyon ve haptic zaten
  önizlemede ve cihazda değerlendirilir. Starter planın aylık MCP hakkı yenilenirse
  kalan Figma belgeleri hazır iki betikle (2–4 çağrı) tamamlanabilir; Claude'un
  geçici klasöründe duruyorlar, silinirse yeniden yazılır.
- **Kapsam dışı:** yeni özellik yok (kutlama kartı ve istek anındaki isteğe bağlı nefes
  adımı hariç, aşağıda). Mimari, veri ve navigasyon değişmez; değişen görünüm ve
  bileşenler. Dynamic Island'da nefes sayacı (Live Activity) burada değil, Faz 13'te
  widget'la birlikte değerlendirilir.
- **Parçalar:**
  - [x] 1. Token'lar. Renkler Asset Catalog'da (`DesignSystem/Colors`): Figma'daki 49
    semantic renk, Any + Dark (Color ve Color Dark koleksiyonları), erişim üretilen
    `ColorResource` sembolleriyle; `AccentColor` = `accent/default` (nane yeşili).
    Primitive'ler yalnızca illüstrasyon için. `DS.Space`, `DS.Radius`, `DS.Size`
    sabitleri; tipografi sistem text style'larıyla, sayılar `.fontDesign(.rounded)`,
    büyük sayaç `@ScaledMetric`. Test: her metin token'ı zemininde WCAG AA (4.5:1),
    Light ve Dark'ta (renkler katalogdan okunur).
    Claude'un hazırlığı (2026-12-07, geçici kopya): `Assets.xcassets/DesignSystem/` altında
    49 renk seti (adlar camelCase: `accent/default` → `accentDefault`, `chart/1` →
    `chart1`), Figma'dan betikle üretildi; `AccentColor` mint/600 / mint/400. Yeni
    `DesignSystem/Tokens/DS.swift` (`nonisolated enum DS`: Space 2–64, Radius 6–28 ve
    `concentric(outer:padding:)`, Size, Layout), `Typography.swift` (`Font.roundedTitle/
    Stat/Title3/Label/Caption` sistem text style'larına bağlı; `.roundedFont(.counter/
    .display)` `@ScaledMetric` ile 64/40, `monospacedDigit`), `Elevation.swift`
    (`DS.Elevation.card/floating/overlay`, ikişer gölge, Figma blur / 2; `.elevation(_:)`
    koyu modda gölge çizmiyor). Test `SmokelessTests/DesignTokenTests.swift` (Claude):
    48 rengin Light/Dark değeri Figma'yla aynı, scrim, AccentColor = accentDefault,
    kontrast (gövde metni her yüzeyde 4.5, renkli metin kartlarda 4.5, on-subtle 4.5,
    kalın metin ve ikonlar 3), ölçek, eş merkezli köşe, buton boyları, gölge sırası.
    Uyarısız, 27 suite'te 132 test. Görünen tek değişiklik: uygulamanın tint'i
    maviden naneye (Light ve Dark simülatörde bakıldı).
    2026-12-07: renk setleri ve `AccentColor` projeye Claude tarafından kopyalandı
    (kullanıcı: "Evet, sen kopyala"); proje derleniyor, 50 renk sembolü üretildi (49 +
    `accent`). Üç Swift dosyası kullanıcıda; `DesignTokenTests.swift` onlar gelince
    eklenecek (`DS`'e bağlı, önce eklenirse test hedefi derlenmez).
    2026-12-08: kullanıcı üç dosyayı `DesignSystem/Tokens/`'a koydu (taslakla aynı, yalnızca
    Xcode başlıkları; `Typography.swift`'in başlığında "Untitled.swift" yazıyor, zararsız).
    Claude `DesignTokenTests.swift`'i ekledi: uyarısız, 27 suite'te 132 test geçti.
  - [x] 2. Hareket, haptic ve skeleton (`DesignSystem/Motion/`; kaynak bu maddeler ve
    `#Preview`'lar; Figma'daki Foundations · Motion & Feedback bölümü kısmen var):
    - `DS.Motion`: `snappy` (`.snappy(duration: 0.25)`; buton, chip, toggle, kayan
      sayı), `smooth` (`.smooth(duration: 0.35)`; kart girişi, crossfade, dolan
      ilerleme), `bouncy` (`.bouncy(duration: 0.5, extraBounce: 0.1)`; yalnızca
      kutlama), `breath` döngüsü 5 sn (0.8 bekle · 0.8 dol · 0.9 şiş · 0.5 tut · 2.0
      ver; Pofi'yle aynı sabitler). Süre bütçesi: dokunuş tepkisi ≤ 150 ms, geçiş
      250–400 ms, kutlama ≤ 1,2 sn. Reduce Motion açıkken kayma ve ölçeği crossfade'e
      çeviren tek bir yardımcı; ekranlar `accessibilityReduceMotion`'ı tek tek okumaz.
    - Haptic sözlüğü (`.sensoryFeedback(_:trigger:)`, iOS 17): şiddet adımı
      `.selection`, chip seçimi `.impact(weight: .light)`, "Direndim" `.success`,
      "İçtim" haptic yok (bilerek sessiz, yargılamayan ton), kilometre taşı kutlaması
      `.success`, grafikte gezinme `.selection`, hata `.error`, kayıt silme
      `.impact(weight: .medium)`. Durumu onaylar, her dokunuşu değil.
    - Basma tepkisi: kartlar ve büyük butonlar için `ButtonStyle` (basılıyken %4
      küçülür, `snappy` ile döner).
    - Skeleton: gerçek view + `.redacted(reason: .placeholder)` + Pofi ritminde
      opaklık nabzı (shimmer yok); 300 ms'den kısa yüklemede hiç görünmez, içeriğe
      `smooth` crossfade, Reduce Motion'da sabit, VoiceOver'da tek "Yükleniyor"
      etiketi. Yalnızca ağdan gelen içerikte: söz kartı (`MotivationCard`'daki
      `ProgressView` yerine), Hava kalitesi ("Yükleniyor…" yerine "Şu an" kartı ve
      grafik iskeleti), fotoğraf kartı yüklenirken blok. Yerel veri (SwiftData) anında
      geldiği için oralarda skeleton yok, kısa bir giriş animasyonu var.
    - Saf kurallar testli (testleri Claude yazar): skeleton gösterilsin mi (geçen
      süre ≥ 300 ms), nefes fazlarının süreleri toplamı 5 sn, şiddet → renk eşlemesi
      (1–10: nane → mandalina → kiraz).
    Claude'un hazırlığı (2026-12-08, geçici kopya): yedi `motion/*` değerinin kaynağı Figma
    betiği (MCP kapalı olduğu için öbür oturumun kaydından): tap-max 150, snappy 250,
    smooth 350, bouncy 500, skeleton-delay 300, celebrate-max 1200, breath-cycle 5000 ms.
    Dosyalar: `DesignSystem/Motion/Motion.swift` (`DS.Motion`: üç `Animation` + dört süre,
    saniye; Reduce Motion'a duyarlı tek yardımcı `MotionEffect` (kayma ve ölçek →
    opaklık), üstünde `.transition(.rise/.pop)`, `.entrance(delay:)`, `.numericRoll(_:)`),
    `BreathPhase.swift` (rest 0.8 · filling 0.8 · inhale 0.9 · hold 0.5 · exhale 2.0; Pofi
    de bunu kullanacak), `PressableButtonStyle.swift` (`.buttonStyle(.pressable)`: %4,
    basış `tapMax`, bırakış `snappy`; Reduce Motion'da %70 opaklık), `Haptics.swift`
    (`SensoryFeedback.intensityStep/chartScrub/chipToggle/milestone/entryDeleted`,
    `cravingSaved(resisted:)` → "İçtim"de `nil`), `Skeleton.swift` (`.skeleton(_:)`:
    `SkeletonStage` saf kuralı, ilk 300 ms boş çerçeve, `.redacted` + `keyframeAnimator`
    ile `BreathPhase` sürelerinde %40–80 nabız, Reduce Motion'da sabit %60, VoiceOver'da
    tek "Yükleniyor", crossfade `smooth`) ve `DesignSystem/Tokens/IntensityColor.swift`
    (`IntensityScale` saf kuralı + `Color.intensity(_:)`, `Color.mix` iOS 18, perceptual).
    Şiddet renkleri `accentDefault` → `featureCravingDefault` → `statusDanger`; 7 Aralık'taki
    "slider `featureCravingVivid`" kararının yerine geçti. 2–4 arası zeytin/kahve
    tonlarından geçiyor: kontrastı koruyan (koyu) sarı zeytindir, kaçınılmaz. Kontrast her
    yüzeyde Light'ta en az 4.27, Dark'ta 6.9. Skeleton'ın uygulanması: söz kartı Parça
    5'te, Hava kalitesi Parça 7'de. Simülatörde demo ekranıyla bakıldı (yalnızca geçici
    kopyada): Light/Dark, iskelet → içerik crossfade'i, düzen zıplamıyor, Reduce Motion'da
    iskelet duruyor, koyu modda kart gölgesi yok. Haptic'ler cihazda (Parça 10). Test
    `SmokelessTests/MotionTests.swift` (Claude, dosyalar gelince eklenecek): motion
    değerleri, nefes fazları (sıra, toplam 5 sn, en uzun exhale), skeleton aşamaları
    (parametreli), şiddet ölçeği (uçlar, sabitleme, tekdüze artış), şiddet kontrastı
    (3:1, üç yüzey, Light/Dark), "İçtim" sessiz. Uyarısız, 28 suite'te 138 test.
    2026-12-08: kullanıcı altı dosyayı koydu (taslakla aynı, yalnızca Xcode başlıkları;
    `BreathPhase.swift`'in başlığında "BreathPrease.swift" yazıyor, zararsız). Claude
    `MotionTests.swift`'i ekledi: uyarısız, 28 suite'te 138 test geçti.
  - [x] 3. Temel bileşenler (`DesignSystem/`): buton stilleri (Filled, Tinted, Gray,
    Plain, Destructive; sistem stilleri + tint ve `controlSize`), `CardSurface`
    güncellemesi (radius 20, gölge Elevation/1, iOS 26'da cam), `CravingButton`
    yeni görünümde, IconTile, Badge, Chip, ProgressBar/ProgressRing, StatCard (bugünkü
    `StatTile`'ın yerine), Banner, EmptyState (`ContentUnavailableView`). Her biri
    Light/Dark `#Preview` ile; dokunulabilir olanlar Parça 2'nin basma tepkisi ve
    haptic'iyle. ProgressBar/Ring ilk görünüşte 0'dan `smooth` ile dolar.
    Claude'un hazırlığı (2026-12-08, geçici kopya): ölçüler Figma betiklerinden (Buttons,
    Controls, Feedback, Lists & Cards, Navigation). Yeni klasör `DesignSystem/Components/`.
    Dosyalar: `Tokens/Tone.swift` (`DS.Tone`: accent, craving, milestone, air, journal,
    neutral, danger; her tonda `subtle` zemin, `onSubtle` yazı, `default` ikon, `vivid`
    ilerleme), `Components/LightDarkPreview.swift` (önizlemelerde iki mod alt alta),
    `Buttons.swift` (`DSButtonStyle`: `.filled/.tinted/.gray`; Plain sistemin
    `.borderless`'ı; `role: .destructive` her stilde kiraz; `controlSize` 52/44/32; basılıyken
    %75 opaklık + %3 küçülme; pasifken gri), `IconTile.swift` (28/36/48), `Badge.swift`
    (22 pt kapsül), `Chip.swift` (36 pt, seçilince zemin + 1.5 pt kenar + ikon bounce +
    `.chipToggle` haptic, VoiceOver'da "seçili"), `Progress.swift` (`ProgressBar` 8 pt,
    `ProgressRing` 64/120, halka kalınlığı çapın %11'i, ortada yüzde; ilk görünüşte 0'dan
    `smooth`, Reduce Motion'da doğrudan; saf kural `ProgressFraction`), `StatCard.swift`
    (`FormatStyle` ile generic: rakam `.numericRoll` ile kayar, VoiceOver "Biriken, ₺1.240"),
    `Banner.swift` (info/warning/success → gökyüzü/güneş/nane; tek eylem, 44 pt kapatma),
    `EmptyState.swift` (`ContentUnavailableView`; görsel şimdilik büyük IconTile, Parça
    4'te Pofi/spot). Değişen: `CardSurface.swift` (köşe 20; iOS 26'da `glassEffect`, eskide
    `bgGroupedSecondary` + Elevation/1) ve `CravingButton.swift` (`featureCravingDefault`,
    accessory'de zeminsiz, yüzerken `regularMaterial` kapsül + Elevation/2, `.pressable`).
    Kararlar: sistem buton stilleri yerine kendi stilimiz (her yazı/zemin çifti token ve
    testli). Kontrast istisnaları (hepsi kalın yazı, 3:1): Gray buton nane yazı Light 3.91,
    Danger rozet ve Destructive buton Light 4.21 / Dark 4.47, "İstek geldi" krem gruplu
    zeminde Light 4.29. İlerleme dolgusu rayda Light'ta 3:1'in altında (güneş 1.31); yanında
    her zaman sözel değer olduğu için kabul. Figma'dan bilinçli sapma: Banner'ın kapatma
    ikonu `labelTertiary` yerine `labelSecondary` (tonlu zeminde 1.8–2.7 → 4.7+), ikon
    sütunu sabit genişlikte (metinler hizalı). Para biçimi kuruşsuz
    (`.currency(code: "TRY").precision(.fractionLength(0))`). Simülatörde demo ekranıyla
    bakıldı (yalnızca geçici kopyada): Light/Dark, chip seçimi, sayıların kayması,
    ilerlemenin dolması, banner kapatma, Reduce Motion'da ilerleme doğrudan yerinde. iOS 18
    kart dalı simülatörde yok (yalnızca iOS 17.4 ve 27 runtime'ı); elle çizilen hâli
    görüldü, gerçek kontrol Parça 10'da. Test (Claude, dosyalar gelince eklenecek):
    `SmokelessTests/ColorContrast.swift` (ortak WCAG yardımcısı; `MotionTests` buna
    geçiyor) ve `ComponentTests.swift` ("Bileşenler": buton çiftleri, Destructive'in her
    stilde aynı olması, yedi tonda yazı 4.5 / ikon 3:1, chip, banner, "İstek geldi"
    kontrastı, icon tile ölçüleri, halka kalınlığı, ilerleme sabitleme). Uyarısız, 29
    suite'te 147 test.
    2026-12-08: yeni çalışma düzeniyle dosyaları Claude projeye kendisi koydu (taslakla
    aynı) ve testleri ekledi; projede uyarısız, 29 suite'te 147 test geçti. Uygulamada
    Bugün'ün sayaç ve Biriken/İçilmeyen kartları şimdiden yeni yüzeyde (köşe 20, iOS 27'de
    cam); ekranların asıl uyarlaması Parça 5'ten itibaren.
  - [x] 4. Maskot Pofi: sevimli, hafif gerçekçi akciğer; dört duygu (Happy, Celebrate,
    Calm, Support). Figma'daki vektörlerden SwiftUI `Shape`'leri (`LungMascot(mood:)`).
    Nefes üç fazlı `PhaseAnimator`: Exhale → Filling (0.8 sn, hava soluk borusundan
    girer, loblar üstten açık renkle dolar, dolum `mask` ile; ağız küçük bir "o" olur)
    → Inhale (0.9 sn, iki lob da şişer: genişlik %12, yükseklik %9,6, alttan; yanaklar
    %30 büyür, renk hafifçe açılır; nefesini tutan bir bebek gibi) → 0.5 sn tut →
    Exhale (2.0 sn, ağız duygudaki hâline döner). Reduce Motion
    açıkken durağan, VoiceOver'da gizli. Faz değerleri (ölçek, dolum oranı, süre) saf
    bir tipte, testli. Spot illüstrasyonlar vektör asset (PDF/SVG, "Preserve Vector Data").
    Veriye tepki veren Pofi (saf kural, testli): bugün direndiysen ya da istek yoksa
    Happy, yeni kilometre taşında Celebrate, istek kaydından hemen sonra Calm,
    "İçtim"den sonra Support. Kilometre taşlarıyla küçük ödüller (parıltı, daha pembe
    yanaklar); utandırma ve ceza yok.
    Yapılan (2026-12-08, Claude doğrudan projeye): kaynak, öbür oturumun kaydındaki son
    Pofi betiği (12 varyantın SVG'si) ve spot illüstrasyon betiği; Figma MCP kapalı.
    Yeni klasör `DesignSystem/Mascot/`: `SVGPath.swift` (Figma'daki SVG yollarını `Path`'e
    çeviren küçük ayrıştırıcı: M/L/C/Q/Z), `PofiPose.swift` (`PofiMood` + duygu kuralı
    `PofiMood.current(hasNewMilestone:latestLog:now:)`; `PofiPose` exhale/filling/inhale
    sayıları ve `pose(for: BreathPhase)`), `Pofi.swift` (`Pofi(mood:size:breathes:)`:
    `PhaseAnimator(BreathPhase.allCases)`, gövde y = 136'dan ölçeklenir, hava lob
    biçimiyle `mask`'lenir, animasyonlu `Shape`'ler `animatableData` ile; Reduce Motion'da
    ve `breathes: false`'ta durağan; VoiceOver'da gizli; renkler `PofiGeometry.Palette`,
    gölge `fillSecondary`), `SpotIllustration.swift` (6 spot; asset'ler
    `Assets.xcassets/Illustrations/*.imageset`, SVG + Preserve Vector Data). Plandaki ad
    `LungMascot` yerine `Pofi`. `EmptyState` artık `artwork: .spot / .pofi / .symbol`
    alıyor (eski `systemImage:` çağrısı aynen çalışıyor). Duygu kuralı: yeni kilometre
    taşı → Celebrate; bugünün son kaydı "İçtim" → Support (ertesi güne ya da bir sonraki
    "Direndim"e kadar); son kayıt "Direndim" ve 10 dakikadan yeni → Calm; diğerleri Happy.
    Kilometre taşı ödülleri (parıltı, daha pembe yanak) Parça 8'e (kutlama) bırakıldı;
    "yeni kilometre taşı" bilgisini de o parça üretecek. Görsel kontrol: 12 poz ve 6 spot
    `ImageRenderer` ile Light/Dark çizildi, Figma'yla aynı; simülatörde nefes döngüsü
    çalışıyor (dolum karesinde kabarcıklar, hava, "o" ağız). Not: koyu zeminde iki lob
    arasındaki ince boşluk siyah çizgi gibi görünüyor (Figma'da da öyle); spot'ların pastel
    daireleri koyu zeminde parlak duruyor. İkisi Parça 10'da gözden geçirilecek. Reduce
    Motion dalı simülatörde ayrıca denenmedi. Test `SmokelessTests/PofiTests.swift`
    ("Pofi"): faz → poz eşlemesi ve 5 sn döngü, şişme oranları, ağızların görünürlüğü,
    duygu kuralı (Happy/Celebrate/Calm/Support, 10 dk sınırı, dünkü kayıt), SVG
    ayrıştırıcı, lobların Figma'daki konumu ve simetrisi, 6 spot asset'i. Uyarısız,
    30 suite'te 157 test.
  - [x] 5. Bugün: sayaç kartı (hero, maskotla), Biriken/İçilmeyen kartları, kilometre
    taşları kartı, söz kartı, hava kalitesi girişi; Faz 9'un fotoğraf kartı aynı dilde.
    Canlılık: Biriken, İçilmeyen ve sayaç `.contentTransition(.numericText(value:))`
    ile kayar, ilk açılışta 0'dan sayar; söz kartında skeleton (Parça 2). İsteğe bağlı:
    sayaç kartının arkasında yavaş bir `MeshGradient` (iOS 18), kaydırınca küçülen
    sayaç (`onScrollGeometryChange`), iOS 26'da istek butonu
    `.glassEffect(.regular.interactive())` ve butondan sheet'e `glassEffectID` geçişi
    (`if #available(iOS 26, *)`; iOS 18'de bugünkü görünüm).
    Yapılan (2026-12-08, Claude doğrudan projeye): kaynak Figma betikleri (Counter Card,
    Milestone Row, Quote Card ve Examples › Bugün). Yeni dosyalar: `Core/TodaySummary.swift`
    (saf kurallar: `ElapsedParts` sayacı "3 gün" + "04 sa 12 dk 08 sn"e böler, gün aşağı
    kesilir; `HealthMilestone.state(elapsed:)` → geçildi / sıradaki (ilerleme, kalan) /
    kilitli; `HealthMilestone.summary(elapsed:)` karttaki üç satır: son geçilen, sıradaki,
    sonraki; uçlarda pencere kayar), `Features/Today/CounterCard.swift` (hero: accent/subtle
    zemin + iki süs dairesi, "SİGARASIZ", gün `.roundedFont(.counter)`, saat-dakika-saniye,
    Pofi 104 pt, sıradaki taş kutusu ProgressBar ve yüzdeyle, son sigara; geniş yazıda Pofi
    üste çıkar (`ViewThatFits`); VoiceOver dakika hassasiyetinde), `MilestonesCard.swift`
    (kart + `MilestoneRow`: üç hâl; "Tümü" listesi de aynı satırı kullanıyor). Değişen:
    `TodayView.swift` (kenar 16, kartlar arası 16, `bgGrouped`; sıra: sayaç, Biriken/İçilmeyen
    (StatCard, accent/craving), kilometre taşları, günün sözü, hava kalitesi satırı (IconTile
    air + chevron, `.pressable`, zoom kaynağı korunuyor), fotoğraf kartı; kartlar sırayla
    `.entrance`; ilk açılışta sayılar 0'dan kayar (250 ms sonra, Reduce Motion'da beklemeden);
    Pofi'nin duygusu `PofiMood.current` ile, son kayıt `fetchLimit: 1`'li `@Query`'den;
    eski `StatTile` ve eski `MilestoneRow` silindi), `MotivationCard.swift` (journal/subtle
    zemin, söz `roundedTitle3`, yüklenirken aynı yerleşim yer tutucu sözle `.skeleton`, hata
    durumunda "Tekrar dene" 44 pt), `QuitPhotoCard.swift` (`cardSurface`, boşken spot
    "seedling" + accent/subtle kutu, "…" 44 pt dokunma alanı). Figma'dan bilinçli sapmalar:
    kilitli satırın açıklaması `labelTertiary` yerine `labelSecondary` (kontrast), "14 sa
    kaldı" `milestone/default` yerine `milestone/on-subtle` (4.5:1). Kalan süre aşağı
    yuvarlanıyor (varsayılan yuvarlama 1 gün 23 sa 40 dk'yı "2 gün 0 sa" yapıyordu).
    İsteğe bağlılar (MeshGradient, kaydırınca küçülen sayaç, iOS 26 cam istek butonu)
    yapılmadı. Simülatörde Light/Dark bakıldı: kartlar Figma'daki gibi, Tümü listesi yeni
    satırlarla, zoom geçişi çalışıyor. Test `SmokelessTests/TodaySummaryTests.swift`
    ("Bugün"): sayaç parçaları ve metinleri (tr), taş hâlleri ve sınır, karttaki pencere
    (parametreli 4 durum), tek sıradaki, kalan süre metni, yeni yazı/zemin kontrastları.
    Ayrıca Pofi düzeltmesi: lobdaki hava faz geçişinde 2 kare tam boya zıplıyordu (özel
    `animatableData`'lı şekil `mask` içinde); `frame` ile boyutlanan `Rectangle`'a geçti,
    gradyan da havanın kendisine yayılıyor. Uyarısız, 31 suite'te 165 test.
  - [x] 6. İstek formu ve Günlük: sheet (Vazgeç/Kaydet, şiddet x/10, tetikleyiciler,
    sonuç, not), Günlük satırı (Direndim/İçtim ikon + metinle), boş durumlar.
    İstek anı uygulamanın duygusal merkezi: sheet açılınca isteğe bağlı "Benimle nefes
    al" adımı (Pofi / Calm ile 3 nefes, atlanabilir; Reduce Motion'da yalnızca metinle
    sayar). Şiddet rengi nane → mandalina → kiraz kayar, Pofi'nin yüzü şiddete tepki
    verir, her adımda `.selection`. Chip seçilince ikon `.bounce`. "Direndim" → Pofi /
    Celebrate, `.success`, "+1 direnç"; "İçtim" → Pofi / Support ve yargılamayan bir
    metin ("Olur böyle. Bir sonrakinde birlikteyiz."), haptic yok. Boş Günlük'te Pofi
    ve davet eden metin.
    Yapılan (2026-12-08, Claude doğrudan projeye): kaynak Figma betikleri (Examples ›
    İstek geldi · Sheet, Intensity Slider, Journal Entry Row). Yeni: `Core/CravingSession.swift`
    (saf: `BreathingSession` 3 nefes = 15 adım, 15 sn; `BreathPhase.instruction` "Hazır ol /
    Nefes al / Tut / Yavaşça ver"; `PofiMood.forIntensity` 1–3 Happy, 4–7 Calm, 8–10 Support;
    `CravingOutcome` → Celebrate "+1 direnç" / Support "Olur böyle. Bir sonrakinde
    birlikteyiz."), `Core/JournalSections.swift` (günlüğü güne göre gruplar; başlık Bugün /
    Dün / "5 Ara Cuma", başka yılda yıl da), `DesignSystem/Components/FlowLayout.swift`
    (`Layout` protokolüyle sarmalayan düzen; satır hesabı saf `FlowRows`),
    `IntensitySlider.swift` (sayı + uçlarda söz, renk `Color.intensity`, her adımda
    `.intensityStep`), `Features/Journal/BreathingStep.swift` (Pofi Calm 160 pt ile üç nefes,
    fazları view yürütüyor ve hem yazıya hem Pofi'ye veriyor; "Atla"; Reduce Motion'da Pofi
    durağan, yazı sayıyor), `CravingResultView.swift` (Pofi pop + metin rise, "Tamam";
    haptic yalnızca Direndim'de). Değişen: `Pofi.swift` (`phase:` parametresi: dışarıdan
    verilen faza göre nefes), `CravingLoggerView.swift` (adım enum'u nefes → form → tepki, tek
    sheet, `.large`; form: başlıklı bölümler, şiddet kartında Pofi 64 pt şiddete göre yüz,
    tetikleyiciler `FlowLayout` içinde Chip (craving), sonuç iki büyük buton (seçili tinted,
    diğeri gray) + "“İçtim” de bir kayıttır…" notu, not alanı kart; taslak değiştiyse aşağı
    çekip kapatma kapalı), `JournalView.swift` (güne göre bölümler, satır IconTile + tetikleyici
    + "14:32 · Şiddet 7/10" + Direndim/İçtim rozeti, `bgGrouped` zemin, boş günlükte Pofi'li
    davet, filtre boşsa ayrı mesaj, silinince `.entryDeleted`), `Chip.swift` (önizleme gerçek
    `FlowLayout`'u kullanıyor). Ayrıca: hedefe ilerleme yüzdesi artık aşağı yuvarlanıyor
    (`ProgressFraction.format`): 2 dk kalmışken "%100" yazıyordu. Simülatörde: nefes adımı
    (yazı ve Pofi eşzamanlı), Atla, form (Light), Kahve + İçtim kaydı → Support tepkisi, Günlük'te
    "Bugün" bölümünde yeni kayıt; Dark'ta Bugün ve nefes adımı. Denenmedi: Direndim tepkisi
    ve haptic'ler (haptic cihazda, Parça 10), boş Günlük (yalnızca önizlemede), Reduce Motion.
    Test `SmokelessTests/CravingSessionTests.swift` ("İstek akışı ve Günlük"): nefes adımları
    ve süresi, yönergeler, şiddet → yüz (parametreli), tepki ve haptic, günlük gruplama (gece
    yarısı sınırı), başlıklar, `FlowRows`, kontrast; `ComponentTests`'e yüzde yuvarlama.
    Uyarısız, 32 suite'te 174 test.
  - [x] 7. İstatistik, Hava kalitesi, Ayarlar: stat kartları, grafik renkleri
    (`chart/1–6`), gruplu liste satırları; tab bar ve bottom accessory kontrolü.
    Canlılık: grafikler ilk görünüşte büyüyerek gelir; `chartXSelection` ile parmakla
    gezinme, her değerde `.selection`. Hava kalitesi ikonu `.symbolEffect(.breathe)`
    (iOS 18), yükleme Parça 2'deki skeleton'la, hata durumunda Pofi / Support. Hava
    kalitesine zoom geçişi zaten var (`.navigationTransition(.zoom)`); aynısı stat
    kartından İstatistik'e. Kartlar kayarken hafif `scrollTransition`.
    Yapılan (2026-12-08, Claude doğrudan projeye): kaynak Figma betikleri (List Row, Stat
    Card, chart renkleri). Yeni: `Core/InsightsRules.swift` (saf: `ChartSelection.day` ham
    seçimi güne oturtur, grafik dışındaysa nil; `PinnedSelection` parmak kalkınca da seçimi
    tutar, seçili güne tekrar basınca kaldırır; `AirQualityBand.tone` iyi → accent, makul →
    air, orta → milestone, kötü → craving, çok/aşırı kötü → danger), `Motion.swift`'e
    `cardScrollTransition()` (kenara yaklaşan kart 0.7 opaklık, 0.96 ölçek; Reduce Motion'da
    ölçek yok). Değişen: `InsightsView.swift` (özet üç StatCard: Direnme accent, Ort. şiddet
    craving, Toplam journal; **artık seçili aralığa göre** — önceden aralık seçicisi özet
    kartlarını etkilemiyordu; haftalık grafik chart1 / chart5, tetikleyiciler chart2; çubuklar
    ilk görünüşte 0'dan büyür, eksen sabit; uzun basınca gün seçilir, diğer günler soluklaşır,
    grafik içinde balon (gün + iki sayı), her yeni günde `.chartScrub`; boş durumda filiz
    illüstrasyonu), `AirQualityView.swift` (yüklemede gerçek düzenin skeleton'ı; kart: bant
    tonunda IconTile + `.symbolEffect(.breathe)`, kart zemini nötr; çizgi + degrade alan
    featureAirVivid, 0'dan yükselir; hata → Pofi / Support + "Tekrar dene"), `SettingsView.swift`
    (her satırda küçük IconTile'lı `RowLabel`, `bgGrouped` zemin, satırlar `bgGroupedSecondary`,
    tint accentDefault; mantık aynı). Stat kartından İstatistik'e zoom yapılmadı: zoom geçişi
    yalnızca aynı NavigationStack içinde çalışıyor, İstatistik ayrı sekme. Testler iki bulgu
    çıkardı: (1) hava kartını bant tonuyla boyamak "Çok kötü"de ikincil yazıyı 4.38:1'e
    düşürüyordu → kart nötr, renk yalnızca ikon karosunda; (2) Figma'nın `chart/1` ve `chart/5`
    renkleri açık modda beyaz kartta 2.85 ve 2.91:1 (WCAG grafik için 3:1) → token'a
    dokunulmadı, bilgi legend + balon + VoiceOver'da da var; test 2.5 alt sınırla kilitli,
    **Parça 10'da token tarafında ele alınacak**. Simülatörde: İstatistik (Light), uzun basışla
    seçim ve balon, scrollTransition, Ayarlar (Light/Dark), Hava kalitesi skeleton → veri
    (Dark). Not: ScrollView içindeki grafikte seçim uzun basışla başlıyor (Charts kaydırmayla
    çakışmasın diye); alt başlık "basılı tut" diyor. Denenmedi: hata durumu (ağ kesmek gerekir),
    `.chartScrub` haptic'i (cihazda), Reduce Motion, İstatistik Dark.
    Test `SmokelessTests/InsightsRulesTests.swift` ("İstatistik ve Hava kalitesi"): gün
    oturtma, grafik dışı/nil, yapışkan seçim (dokun/tekrar dokun/sürükle), bant → ton
    (parametreli), grafik ve ikon kontrastı. Uyarısız, 33 suite'te 181 test.
  - [x] 8. Kutlama kartı: yeni bir kilometre taşına ulaşılınca bir kez (Pofi /
    Celebrate, konfeti; Reduce Motion'da konfeti yok). "Hangi taş kutlandı" bilgisi
    `@AppStorage`'da; hangi taşın kutlanacağı saf kural, testli. Faz 8'deki kilometre
    taşı bildirimine dokununca da açılabilir. Kart `bouncy` ile gelir, açılınca bir
    kez `.success`. Zaman daralırsa Faz dışına alınır.
    Yapılan (2026-12-08, Claude doğrudan projeye): kaynak Figma betiği (Components ›
    Celebration Card). Yeni: `Core/MilestoneCelebration.swift` (saf: `CelebrationRecord`
    "bırakma anı | taş" — `RawRepresentable` olduğu için `@AppStorage` doğrudan saklıyor;
    `MilestoneCelebration.pending`: **en son geçilen** taş, aynı bırakma için kutlanmadıysa;
    arada birkaç taş geçildiyse yalnızca sonuncusu; bırakma tarihi değişince kayıt geçersiz),
    `DesignSystem/Components/Confetti.swift` (Figma'daki 10 parça, chart/1–6; Pofi'nin
    merkezinden sırayla fırlıyor, 0,04 sn arayla, son parça 0,86 sn'de yerinde — 1,2 sn
    bütçesinde; Reduce Motion'da yerinde ve durağan), `Features/Today/CelebrationCard.swift`
    (milestone zemini, Pofi / Celebrate 128 pt, "KİLOMETRE TAŞI", "3 gün dumansız!", beden +
    kazanç metni — 20 dakikada sigara sayısı 0 olduğu için yalnızca beden; "Devam et" filled
    large, "Paylaş" `ShareLink`; açılınca bir kez `.milestone` = `.success`). Değişen:
    `TodayView.swift` (kart Bugün'ün en üstünde, saniyelik `TimelineView` içinde — taş tam o
    saniyede geçilebilir; "Devam et" kaydı `withAnimation(bouncy)` ile yazar, kart `.pop` ile
    kalkar; Pofi'nin `hasNewMilestone` sinyali artık gerçek), `AppRouter.swift` (kilometre
    taşı bildirimi `smokeless://milestones` artık Bugün'ün köküne açılıyor, kart orada;
    liste "Tümü"den bir dokunuş), `StorageKey.celebratedMilestone`. Simülatörde: kart (Light,
    3 gün, 60 sigara / ₺225), Devam et → kart kalkıyor ve Pofi normale dönüyor, yeniden
    açılışta kart gelmiyor, İstatistik'ten `smokeless://milestones` → Bugün kökü. Denenmedi:
    Dark (yalnızca önizleme; kontrast testli), haptic (cihazda), Paylaş sayfası, Reduce Motion,
    taşın uygulama açıkken geçildiği an. Test `SmokelessTests/CelebrationTests.swift`
    ("Kutlama"): ilk taştan önce yok, yalnızca sonuncusu, iki kez değil, yeni taş, yeni deneme,
    salise toleransı, kayıt metin dönüşümü, konfeti bütçesi, kart kontrastı, bildirim → Bugün
    kökü. Uyarısız, 34 suite'te 191 test.
  - [x] 9. Uygulama ikonu (aday): maskottan, Figma'da 1024 px; Bakım'daki eksik kapanır.
    Yapılan (2026-12-08, Claude doğrudan projeye): Figma MCP limiti dolu olduğu için ikon
    Figma'da değil **koddan** üretildi: `DesignSystem/Mascot/AppIconArtwork.swift` (Pofi /
    Happy 860/1024, nane degrade zemin `accentSubtle` → `accentVivid` %28 karışım, sayaç
    kartındaki dekor dairesi; Light ve Dark aynı view, renkler `colorScheme`'e göre; Tinted
    siyah zemin + gri tonlu, aydınlatılmış Pofi, koyu şemada — açık şemada yer gölgesi beyaz
    leke oluyordu). PNG'leri `SmokelessTests/AppIconRenderTests.swift` üretiyor
    (`ImageRenderer`, scale 1, opak; yazma testi yalnızca
    `TEST_RUNNER_RENDER_APP_ICON=<appiconset yolu>` verilince çalışıyor, normal koşuda
    atlanıyor). `AppIcon.appiconset`: `AppIcon-Light/Dark/Tinted.png` (1024, alfa yok).
    İlk denemede Pofi 700'dü, ana ekranda küçük kaldı → 860. Simülatörde: ana ekran ve
    Uygulama Kitaplığı (Light). Denenmedi: ana ekranda Dark/Tinted görünüm (ana ekranın
    "Özelleştir" menüsünden seçiliyor; PNG'ler dosya olarak kontrol edildi). Not: aday
    ikon; Figma'ya aktarılması ve gerekirse iOS 26 Icon Composer (`.icon`, katmanlı
    Liquid Glass) sürümü Faz 18'e kadar. Uyarısız, 35 suite'te 193 test.
  - [x] 10. Doğrulama: simülatörde Light/Dark, en büyük Dynamic Type, VoiceOver,
    Reduce Motion (her animasyonun sade hâli); iOS 18 görünümü (cam yok); ekran
    görüntüleri Figma'daki Examples ile karşılaştırılır. Kodda doğrudan renk ve sabit
    ölçü kalmadığı grep ile kontrol edilir. Haptic'ler gerçek cihazda denenir
    (simülatör titreşim vermez). Skeleton'ın 300 ms kuralı yavaş ağda (Network Link
    Conditioner) görülür.
    Yapılan (2026-12-08, Claude doğrudan projeye): grep denetimi → sabit punto/boşluklar
    token'a (Motivation/Milestones ikonları, RootView boşlukları); kalanlar bilinçli (grafik
    yükseklikleri, dekor daireleri, Figma'daki 14 pt). Dark: spot illüstrasyonlara koyu
    zemin dairesi (`-dark.svg`, luminosity appearance), Pofi'nin loblar arası siyah çatlağı
    arka dolguyla kapandı (ikonlar yeniden üretildi). En büyük Dynamic Type (AX5):
    sayaç kartı "Sıradaki" başlığı `ViewThatFits`, "İstek geldi" aksesuarı
    `...accessibility2` ile sınırlı, Günlük satırı ve Direndim/İçtim butonları
    `AnyLayout` ile alt alta, logger'da süs Pofi gizli, `FlowLayout` taşan chip'i satır
    genişliğiyle yeniden ölçüyor (önceden ekrandan taşıyordu), Ayarlar stepper satırı
    `ViewThatFits`, grafik yazıları `DS.Layout.chartTextMax` (xxxLarge) ile sınırlı.
    Reduce Motion: simülatörde nefes ekranında Pofi durağan; hareketler merkezi
    (`MotionEffect`, `MotionTransition`, `NumericRoll`, Pofi, Confetti, Skeleton,
    `CardScrollTransition`), Chip zıplaması da kapatıldı. VoiceOver: kod üzerinden — salt
    ikonlu butonlarda etiket var, süsler gizli (spot illüstrasyonlar `Image(decorative:)`
    init'inden geçiyor, Pofi ve IconTile `accessibilityHidden`). Kalan (cihaz/karar gerektiren):
    haptic'ler gerçek cihazda, iOS 18 görünümü (simülatörde iOS 18 runtime yok),
    Skeleton 300 ms yavaş ağda, ana ekranda Dark/Tinted ikon, VoiceOver'ın elle
    gezilmesi, chart1/chart5 Light kontrastı (2.85/2.91, Figma token kararı).
    Uyarısız, 35 suite'te 193 test.
- **Paylaşım:** tasarım sistemi arayüz katmanı olduğu için uygulama hedefinde kalır,
  Faz 12'deki pakete girmez. Widget (Faz 13) renkleri ve maskotu aynı dosyaları
  extension hedefine de ekleyerek kullanır.
- **Konu anlatımı:** Asset Catalog renkleri (Any/Dark, üretilen `ColorResource`, iOS 17),
  `ButtonStyle` ve `ViewModifier` ile stil kütüphanesi (UIKit'teki `UIAppearance` ve
  `UIButton.Configuration` karşılığı), `Shape` ve `Path` ile vektörden çizim,
  `PhaseAnimator` ve `mask` (Core Animation / `UIView.animateKeyframes` karşılığı),
  `@ScaledMetric` ve Dynamic Type, `accessibilityReduceMotion`, `ContentUnavailableView`,
  önizlemelerde Light/Dark ve yazı boyutu. Yay animasyonları (`.snappy/.smooth/.bouncy`;
  UIKit'teki `UISpringTimingParameters` karşılığı), `.sensoryFeedback` (`UIFeedbackGenerator`
  karşılığı), `.contentTransition(.numericText)`, `.redacted(reason:)`, `.symbolEffect`,
  `scrollTransition` ve `.navigationTransition(.zoom)`.
- **Bitti sayılır:** bütün ekranlar sistemin token ve bileşenleriyle çiziliyor; Light,
  Dark, en büyük yazı boyutu ve Reduce Motion'da düzgün; maskot nefes alıyor;
  dokunuşlar hareket ve haptic'le karşılık veriyor, ağdan gelen içerik skeleton'la
  yükleniyor; testler geçiyor.

### [x] Faz 11 — Tanıtım akışı (walkthrough)
İstek (2026-12-03): uygulama ilk açıldığında onu tanıtan, "İleri" diyerek geçilen
slaytlar. Öneri: tanıtımın ardından ilk kurulum, aynı akışın devamı olarak.
- **Tanıtım slaytları (3–4):** sayaç ve kilometre taşları, istek günlüğü, istatistikler,
  hava kalitesi. Her slaytta görsel (Faz 10'daki Pofi ve spot illüstrasyonlar ya da
  uygulamadan bir kesit), başlık,
  kısa metin. Sayfa göstergesi, "İleri", "Atla".
- **İlk kurulum adımları:** bırakma zamanı, günde kaç sigara ve paket fiyatı (bugün
  yalnızca Ayarlar'da girilebiliyor), isteğe bağlı bırakma günü fotoğrafı (Faz 9),
  hatırlatıcı izni yerinde (Faz 8). Atlanan adımın değeri varsayılan kalır.
- Yalnızca ilk açılışta: tamamlandı bayrağı `@AppStorage`'da; `RootView`'dan tam
  ekran gösterim. Debug'da "Tanıtımı yeniden göster".
- Hareketi azalt ayarına ve en büyük yazı boyutuna uyum.
- **Konu anlatımı:** sayfalı `TabView` (`.page` stili), `fullScreenCover` ile koşullu
  kök arasındaki fark, ilk açılış bayrağı, geçiş ve animasyonlar, formun parçalara
  bölünmesi.
- **Bitti sayılır:** temiz kurulumda akış bir kez çıkıyor, girilen değerler Bugün
  ekranına yansıyor, atlanınca uygulama varsayılanlarla çalışıyor.
- **Kararlar (Claude, 2026-12-09; kullanıcı: "sonraki fazda yapabileceğin işleri başlat"):**
  - Mevcut kullanıcı tanıtımı görmez. Karar, bayrak anahtarı hiç yazılmamışken bir kez
    veriliyor (`SmokelessApp.init`'te, view'lar kurulmadan önce): veritabanında deneme ya da
    kayıt varsa `true`, yoksa `false` yazılır. Güncellemeyle gelen kullanıcı doğrudan
    Bugün'e düşer. (Parça 4'te düzeltildi: önceden kontrol her açılışta yapılıyordu.)
  - "Atla" slaytlardan kurulumun ilk adımına geçer; kurulum adımlarının her biri ayrıca
    atlanabilir. Slaytlar kaydırılabilir (`TabView` `.page`); kurulum adımları
    kaydırılamaz, "İleri" ile ilerler (DatePicker ve stepper sayfa kaydırmasıyla çakışmasın).
  - Bildirim adımı izni yalnızca kullanıcı "Bildirimleri aç" derse ister ve kilometre taşı
    bildirimini açar; hatırlatıcı Ayarlar'da kalır.
- **Parçalar:**
  - [x] 1. İskelet ve ilk açılış kuralı: `StorageKey.onboardingCompleted`, mevcut kullanıcı
    kuralı (saf, testli), akış modeli (aşama sırası, ileri/geri/atla; saf, testli),
    `RootView`'dan `fullScreenCover`, Debug'da "Tanıtımı yeniden göster".
    Yapılan (2026-12-09, Claude doğrudan projeye): `Core/Onboarding/OnboardingFlow.swift`:
    `IntroPage` (4), `SetupStep` (4), `OnboardingStage` (`all`, `first`, `next`,
    `previous`, `skipped`: slayttan kurulumun ilk adımına, adımdan bir sonrakine),
    `OnboardingGate` (`isCompleted(flag:hasExistingData:)` ve
    `markExistingUser(in:defaults:)`: bayrak kapalıyken QuitAttempt ya da CravingLog
    varsa bayrağı açar). `StorageKey.onboardingCompleted` tercih değil durum; "Tüm
    ayarları sıfırla" ona dokunmaz. `SmokelessApp.init` göçü container kurulduktan hemen
    sonra çağırır (TodayView'ın `.task`'ı ilk açılışta deneme oluşturduğu için view'lardan
    önce olmalı). `RootView`: `.fullScreenCover(isPresented:)`, bağlama bayrağın tersi;
    `.environment`'lardan önce durur ki scheduler ve router kapağa da ulaşsın. Settings'te
    `#if DEBUG` "Tanıtımı yeniden göster". Simülatörde mevcut kullanıcı doğrudan Bugün'e
    düşüyor; Debug düğmesi kapağı açıyor.
    Parça 4'te değişti: örtü yerine `.overlay` katmanı; kapı
    `isCompleted(storedFlag:hasExistingData:)` ve karar bir kez veriliyor.
  - [x] 2. Tanıtım slaytları: 4 sayfa (sayaç ve kilometre taşları, istek günlüğü,
    istatistikler, hava kalitesi), Pofi ve spot illüstrasyonlar, sayfa göstergesi,
    "İleri" / "Atla", Reduce Motion ve en büyük yazı boyutu.
    Yapılan (2026-12-09, Claude doğrudan projeye): `Features/Onboarding/IntroPager.swift`:
    `TabView(selection:)` + `.page(indexDisplayMode: .never)`; `IntroSlide` önce görselli
    düzeni dener, sığmazsa `ViewThatFits(in: .vertical)` ile kaydırılabilir düzene, AX
    boyutlarda görseli gizleyerek düşer. Görseller: Pofi (Happy), `.journal` ve
    `.freshAir` spotları, istatistik için `ChartSketch` (spotlarla aynı oranda zemin
    dairesi ve yükselen çubuklar). Kendi `PageIndicator`'ımız (seçili kapsül, VoiceOver'da
    tek öğe "Sayfa, n / 4", Reduce Motion'da animasyonsuz). `OnboardingView`: slayt ile
    `stage` arasında `Binding`, alt çubukta tam genişlik birincil düğme, araç çubuğunda
    "Atla"; slaytlar `.opacity`, kurulum adımları `.id(step)` + `.transition(.rise)` ile
    değişir. Simülatörde 4 slayt, kaydırma ile göstergenin eşleşmesi ve "Başlayalım"
    denendi.
  - [x] 3. İlk kurulum: bırakma zamanı, alışkanlık (günde, pakette, paket fiyatı), bırakma
    günü fotoğrafı (Faz 9'un seçicisi), bildirim izni (Faz 8). Değerler Ayarlar'la aynı
    yerlere yazılır.
    Yapılan (2026-12-09, Claude doğrudan projeye): `OnboardingDraft` (MainActor):
    kayıtlı değerlerle başlar, yalnızca "İleri" ile onaylanan adımları `apply` ile yazar
    (bırakma zamanı → `QuitAttempt.startDate`, alışkanlık → Ayarlar'ın üç anahtarı);
    atlanan adım dokunulmadan kalır. `yearlySaving` günde ÷ pakette × fiyat × 365,25.
    `Features/Onboarding/SetupSteps.swift`: ortak `SetupStepLayout` (generic,
    `@ViewBuilder` içerik; ikon karosu, "Adım n / 4", başlık, açıklama), `QuitDateStep`
    (geleceğe kapalı `.graphical` DatePicker), `HabitStep` (iki Stepper, para biçimli
    fiyat alanı, `@FocusState` + klavye üstünde "Bitti" (Parça 4'te kalktı: ana düğme
    "Bitti" oluyor), yıllık birikim kartı
    `.numericRoll`), `PhotoStep` (Faz 9'un `QuitPhotoCard`'ı olduğu gibi),
    `NotificationStep` ("Bildirimleri aç" izni ister ve kilometre taşı bildirimini açar;
    "Şimdi değil" hiçbir şeye dokunmadan bitirir). Testler: `OnboardingTests` (13 test:
    aşama sırası, ileri/geri/atla, kapı tablosu, temiz kurulum / mevcut kullanıcı göçü,
    taslağın yalnızca onaylananı yazması, yıllık birikim). Simülatörde dört adım ve
    "Şimdi değil" ile kapanış denendi; kullanıcının verisi değişmedi (alışkanlık ve
    bildirim adımları atlandı).
  - [x] 4. Doğrulama ve konu anlatımı: temiz kurulum (ayrı bir simülatörde), Light/Dark,
    AX5, Reduce Motion, VoiceOver.
    Yapılan (2026-12-11, Claude doğrudan projeye): ayrı simülatör "Smokeless Temiz"
    (iPhone 18 Pro, iOS 27); temiz kurulum yalnızca orada. İlk kareler `simctl io
    recordVideo` ve kare dökümüyle, Dark / AX5 `simctl ui` ile, Reduce Motion test
    simülatöründe, VoiceOver erişilebilirlik ağacı üzerinden (simülatörde VoiceOver yok).
    Bulunan ve düzeltilenler:
    - İlk karede Bugün görünüyor, örtü ondan sonra kayıyordu → `fullScreenCover` yerine
      `RootView`'da `.overlay { if … }` katmanı; sekmelere `.accessibilityHidden`; geçiş
      Reduce Motion'da `.opacity`, yoksa `.move(edge: .bottom)`.
    - Açılış ekranı beyaz, zemin krem → Info.plist `UILaunchScreen` › `UIColorName`
      = `bgGrouped`.
    - Yarıda kalan tanıtım bir daha çıkmıyordu (Bugün'ün açtığı deneme "veri var"
      sayılıyordu) → `OnboardingGate` kararı anahtar yokken bir kez veriyor, yeni
      kullanıcıya `false` yazıyor; yeni test `interruptedOnboarding`.
    - Klavye toolbar'ındaki "Bitti" iOS 27'de yüzen düğme olarak "İleri"yi örtüyordu;
      çubuğu odakta gizlemek donanım klavyesinde kullanıcıyı kilitliyordu → toolbar
      kalktı, fiyat odaktayken ana düğme "Bitti" oluyor ve yalnızca odağı kapatıyor.
    - AX5'te fiyat "₺100,..." diye kesiliyordu → `AnyLayout` ile etiket üstte, alan altta.
    - Adım etiketi "2 / 4" → `.accessibilityLabel("Adım 2, toplam 4")`.
    Sorunsuz: Dark'ta bütün adımlar, AX5'te slaytlar ve takvim, izin sonrası kilometre
    taşı planının kendiliğinden yenilenmesi (bırakma zamanı 8 Aralık + izin → Bugün'de
    "Son sigara: 8 Ara" ve 3. gün kartı, Debug'da bekleyen bildirim 6), tanıtım
    bittikten sonra yeniden açılışta doğrudan Bugün. 36 suite'te 207 test geçiyor.
    Konu anlatımı: `Faz11-Konu-Anlatimi.md`, "Parça 4" bölümü ve eski başlıklara notlar.
    Açık: iOS 18 runtime yok (biçimli fiyat alanı ve genel tur denenmedi); cihazda gerçek
    VoiceOver denenmedi; açılış ekranının koyu moddaki rengine bakılmadı; yeni
    "Adım %lld, toplam %lld" dizesi Xcode'da derlenince katalog'a girecek.
  - [x] 5. Sigara geçmişi ve isli Pofi. İstek (2026-12-11): kurulumda "ne zamandır
    içiyorsun?" sorusu radio butonlarla (1 yıl, 5 yıl, 10+ yıl). Pofi'nin ayrı bir hâli
    geçmişe göre isli başlıyor (10+ yıl en koyu) ve bırakma anından itibaren 3 ayda
    bugünkü pembesine dönüyor. Bu hâl ekranın üstünde yüzen, göz alıcı yuvarlak bir
    butonda duruyor; sayaç kartındaki Pofi olduğu gibi kalıyor. Butona dokununca ekranın
    ortasında çarpıyla kapanan kare bir pencere açılıyor: büyük isli Pofi ve altında,
    Pofi'nin iyileşeceğini anlatan, zamanla değişen bir motivasyon mesajı. Mesajlar
    anahtarlı bir enum'da; Firebase'den beslenebilir.
    - **Tasarım sistemine eklenenler** (kodda `DesignSystem/`; Figma karşılığı isteğe bağlı,
      MCP limiti): Radio Group (`RadioGroup`, `RadioButton`), Floating Pofi Button (yüzen
      yuvarlak buton: iyileşme halkası, yeni mesajda nabız ve nokta), Dialog (ortada kart,
      çarpı, `bgScrim` örtü, VoiceOver'da modal), Pofi'nin isli paleti (`Pofi(soot:)`, is
      lekeleri), `.dialog` geçişi, `DS.Size.floatingButton`.
    - **Kurallar (saf, testli):** `SmokingHistory` (başlangıç isi 0,45 / 0,75 / 1),
      `LungRecovery` (90 gün; is, iyileşme yüzdesi, kalan gün, yeni mesaj, butonun
      kalkması), `RecoveryMessage` (9 aşama; ham değer Remote Config anahtarı, ör.
      `recovery_message_week_1`; yerel metin varsayılan), `RecoveryMessageCatalog` (uzaktan
      gelen boş olmayan metin yerelin önüne geçer; environment'ta duruyor, Faz 15'te Remote
      Config buraya bağlanacak).
    - **Ekranlar:** kurulumda "Alışkanlık"tan sonra yeni adım (kurulum 5 adım; seçim
      değiştikçe Pofi'nin başlangıç rengi önizlemede değişir); Ayarlar › Alışkanlığın'da
      Picker; "Tüm ayarları sıfırla" geçmişi de varsayılana döndürür.
    - **Kararlar (Claude, 2026-12-11):**
      - Yüzen buton Bugün sekmesinin sağ üstünde, gezinme çubuğu hizasında, içeriğin
        üstünde duran bir katman (toolbar düğmesi değil: 44 pt'ye sığmıyor, göze
        batmıyordu). Yalnızca Bugün'ün kökünde; alt ekranlarda gizli.
      - Nabız yalnızca açılmamış yeni bir mesaj varken atıyor (Faz 10 kuralı: hareket anlam
        taşır, ekranda aynı anda tek yıldız; sayaç kartındaki Pofi zaten nefes alıyor).
        Reduce Motion'da nabız yok, köşedeki nokta var. Göz alıcılığı sürekli taşıyan şey
        renk: koyu Pofi, beyaz yuvarlak zemin, nane rengi iyileşme halkası.
      - İyileşme eğrisi başta hızlı: ilerleme = 1 − (1 − t)², t = geçen süre / 90 gün. İlk
        haftada renk değişimi gözle görülüyor; 1. ayda %55, 2. ayda %88.
      - En koyu renk tam siyah değil, koyu kömür grisi; gözler ve ağız 3:1 kontrastla
        okunuyor (testli). Siyahlığı kenar, bronş ve is lekeleri taşıyor.
      - Kurulumda atlanan ya da hiç sorulmayan geçmiş (güncellemeyle gelen kullanıcı):
        varsayılan 5 yıl; Ayarlar'dan değişir.
      - Pencere `fullScreenCover` değil, `RootView`'da bir katman (tanıtımla aynı desen):
        sekme çubuğunun da üstünde, ortada. Örtüye ya da çarpıya dokunmak, VoiceOver'da
        iki parmakla "Z" çizmek kapatıyor.
      - İyileşme bitince buton "Başardın" mesajı görülene kadar duruyor, sonra kalkıyor.
        Bırakma tarihi değişirse (yeniden başlama) Pofi yeniden isli, buton geri geliyor.
    - **Konu anlatımı:** `Color.mix` ve algısal renk karışımı, `keyframeAnimator`,
      overlay ile kendi modal sunumumuz (`.isModal`, `.escape`, ekran değişti duyurusu),
      `@Entry` ile kendi environment değerimiz, `Binding` alan generic bileşen.
    - **Bitti sayılır:** temiz kurulumda soru çıkıyor ve seçim Pofi'nin rengine yansıyor;
      Bugün'de buton yeni mesajda dikkat çekiyor, pencere açılıp kapanıyor; Light/Dark,
      AX5, Reduce Motion ve VoiceOver'da kullanılabilir; kurallar testli.
    Yapılan (2026-12-11, Claude doğrudan projeye): plandaki gibi. Temiz kurulum "Smokeless
    Temiz" simülatöründe (Parça 4 bittikten sonra), Dark ve AX5 `simctl ui` ile. Yeni
    dosyalar: `Core/Recovery/` (`LungRecovery`, `RecoveryMessage`), tasarım sisteminde
    `Radio.swift`, `Dialog.swift`, `FloatingPofiButton.swift`; Bugün'de `RecoveryButton`,
    `RecoveryDialog`; `RecoveryTests.swift` (17 test) ve `OnboardingTests`'e 3 test.
    Bulunan ve düzeltilenler:
    - Pencere modifier'ının `.accessibilityHidden(isPresented)`'ı kapalıyken `false` yazıp
      `RootView`'daki tanıtım gizlemesini eziyordu: tanıtım açıkken sekmeler ve yüzen buton
      VoiceOver'a görünüyordu → `.accessibilityHidden(true, isEnabled: isPresented)` (iOS 18).
    - En isli gövdede yüz kontrastı 3:1'in altındaydı (test yakaladı) → gövde `0x67615F`.
    - Koyu modda halkanın gri rayı ve isli kol/ayaklar zeminde kayboluyordu → ray
      `accentSubtle`, isli kenar rengi `0x4A4442`.
    Sorunsuz: kurulum 5 adım ("Adım 3 / 5"), seçim değişince önizlemedeki Pofi'nin rengi,
    Ayarlar'daki seçicinin kurulumdaki seçimi göstermesi; yeni mesajda nabız ve nokta, pencere
    açılınca nokta kalkıyor; örtü ve çarpı kapatıyor; AX5'te pencere kayıyor, çarpı sabit;
    pencere açıkken erişilebilirlik ağacında yalnızca pencere var. 37 suite'te 227 test geçiyor.
    Konu anlatımı: `Faz11-Konu-Anlatimi.md`, "Parça 5" bölümü.
    Açık: Reduce Motion'da nabzın kalkması simülatörde denenmedi (kodda tek koşul); gerçek
    VoiceOver cihazda denenmedi; iOS 18 runtime yok (`Color.mix` ve
    `accessibilityHidden(_:isEnabled:)` iOS 18 API'leri, derleyici doğruladı); mesajların
    Firebase'den beslenmesi Faz 15'te (`RecoveryMessageCatalog.overrides`); Figma'ya eklenmedi
    (isteğe bağlı, 2026-12-08 kararı).
  - [x] 6. Kilometre taşlarıyla iyileşen Pofi. İstek (2026-12-11): "3 ay" ifadesi
    kalksın; Pofi'nin rengi her kilometre taşında biraz daha açılsın, yeni taşta
    kullanıcıya bildirim gitsin ve kare kart Bugün'de kendiliğinden açılsın. İlk
    açılışta yuvarlak buton animasyonla göze çarpsın ki kullanıcı mutlaka dokunsun.
    Metinler buna göre güncellensin.
    - **Kurallar:** `LungRecovery` süreye değil taşlara bağlı: ilerleme = geçilen taş /
      11, is = başlangıç isi × (1 − ilerleme); son taşta (10 yıl) pembe. `duration` ve
      `daysLeft` kalktı; yerine `reachedCount`, `latestMilestone`, `nextMilestone`,
      `needsIntro`, `opensAutomatically`. `RecoveryMessage` taş başına bir mesaj (12
      case: `start` + 11 taş; ör. `recovery_message_day_1`); her case `milestoneID`
      taşıyor. Metinler süre vaat etmiyor, taşın kazanımını Pofi'nin rengine bağlıyor.
    - **Kendiliğinden açılma:** yeni taş geçildiyse ve görülmediyse; yalnızca kullanıcı
      Bugün'ün kökündeyken, tanıtım, istek sayfası ya da pencere önünde değilken; 0,7 sn
      sonra. İlk tanışma kullanıcının dokunuşuyla (pencere hiç açılmadıysa kendiliğinden
      açılmıyor, buton çağırıyor); `start` için açılmıyor.
    - **İlk açılış:** `FloatingPofiButton.Attention` (`none`, `news`, `intro`). `intro`'da
      buton aralıklarla büyüyüp sallanıyor, yanında "Bana dokun!" balonu butona doğru
      dürtüyor; nabız ve nokta da var. Reduce Motion'da yalnızca balon ve nokta.
    - **Bildirim:** kilometre taşı bildiriminin metnine "Pofi biraz daha iyileşti, rengine
      bir bak!" eklendi; dokununca yeni `DeepLink.recovery` (`smokeless://recovery`)
      Bugün'ün kökünde pencereyi açıyor. `.milestones` bağlantısı duruyor.
    - **Pencere:** başlığın üstünde geçilen taş ("48 SAAT SİGARASIZ"); alt satır "Sıradaki
      kilometre taşı: 3 gün" ya da "Bütün kilometre taşları tamam".
    Yapılan (2026-12-11, Claude doğrudan projeye): plandaki gibi. `RecoveryTests` yeni
    kurallara göre yeniden yazıldı (taş başına adım, taş başına mesaj, ilk tanışma,
    kendiliğinden açılma, metinlerde "üç ay" yok); router ve bildirim metni için birer test.
    "Smokeless Temiz"de temiz kurulum: ilk açılışta balon, zıplama ve nabız; dokununca
    `start` mesajı, balon kalkıyor. Bırakma tarihi Ayarlar'dan 2 gün geriye alınıp Bugün'e
    dönülünce pencere kendiliğinden açıldı ("48 SAAT SİGARASIZ", %36); kapatınca yeniden
    açılmadı. `simctl openurl smokeless://recovery` pencereyi açtı. Dark'ta pencere
    okunuyor. 37 suite'te 230 test geçiyor.
    Konu anlatımı: `Faz11-Konu-Anlatimi.md`, "Parça 6" bölümü.
    Açık: gerçek bildirime dokunarak açılma denenmedi (izin verilmedi; aynı yol
    `simctl openurl` ve Debug'daki deneme bildirimiyle); Reduce Motion'da balonun durması
    simülatörde denenmedi; uygulama açıkken dakikalık zaman çizelgesiyle yeni taşa
    geçişte açılma beklenerek denenmedi (aynı koşul, testli).

### [ ] Faz 12 — SPM'e bölme
Kodda adıyla geçiyor (`NetworkError+Message.swift:14`, orada "Faz 9").
- Yerel paket: domain tipleri (`QuitCalculator`, `CravingAggregator`, `CravingDraft`,
  `InsightsRange`…), `Networking/Client` ve (widget okuyacağı için) SwiftData modelleri
  ile versiyonlu şema. Arayüze ait metinler dışarıda kalır; `NetworkError+Message`
  bunun için zaten ayrı.
- Paketin varsayılan izolasyonu yok; bugünkü `nonisolated` işaretleri gereksizleşir.
  Bakım'daki iki hata da bu izolasyon belirsizliğinden doğuyor; paket sınırı bu türü
  baştan önler.
- Domain testleri Mac'te `swift test` ile, simülatörsüz.
- **Konu anlatımı:** modül sınırı ve `public` erişim, paket kaynakları ve
  yerelleştirme, paket ile uygulama hedefinin farklı izolasyon ayarları.
- **Bitti sayılır:** uygulama paketi kullanıyor, domain testleri `swift test` ile geçiyor.

### [ ] Faz 13 — Widget
`QuitCalculator` bunun için saf tutuldu (`QuitCalculator.swift:15`).
- Widget extension, App Group. SwiftData store'u App Group klasörüne taşınır:
  mevcut veri için taşıma kodu gerekir (Faz 9'daki versiyonlu şemanın üstüne).
- Sayaç widget'ta sistemin zamanlayıcı metniyle; kilometre taşı ilerlemesi timeline'la.
  Aday: bırakma günü fotoğraflı widget.
- `widgetURL` ile Faz 8'deki deep link yolu.
- **Konu anlatımı:** WidgetKit (timeline, provider, aileler), App Group ve paylaşılan
  store, widget'ta canlı metin, extension ile uygulama arasında kod paylaşımı.
- **Bitti sayılır:** widget güncel sayacı gösteriyor, dokununca doğru ekran açılıyor,
  taşımadan sonra eski veriler yerinde.

### [ ] Faz 14 — Firebase Analytics ve olaylar
İstek (2026-12-03). İzmir Dolmuş'ta aynı iş yapıldı (`../izmir_dolmus_ios/PLAN.md`,
"Faz A"); oradaki teknik dersler burada da geçerli.
- **Hesap (kullanıcı):** Smokeless için Firebase projesi, iOS uygulaması
  (`com.barangocen.smokeless`), `GoogleService-Info.plist`, GA4 bağlantısı.
- **SDK (kullanıcı, Xcode):** `firebase-ios-sdk`, yalnızca uygulama hedefine.
  Karar: IDFA'sız `FirebaseAnalyticsCore` mı, IDFA'lı `FirebaseAnalytics` mı? Öneri
  Core: analitiğin reklam kimliğine ihtiyacı yok, izleme izni zaten AdMob için
  sorulacak. İzmir Dolmuş'ta Analytics ancak `-ObjC` linker bayrağıyla başladı.
- **Ortamlar:** Debug'da toplama kapalı, yalnızca `-FIRDebugEnabled` ile DebugView'a;
  testlerde hiç başlamaz. Bunun için uygulamaya bir test modu (launch argument) gelir.
- **Olay modeli:** Firebase'e bağımlı olmayan, pakette bir `AnalyticsEvent` (ad,
  parametreler, kırpma), testli. Uygulamada `AnalyticsTracker` protokolü, Firebase'e
  gönderen ve hiçbir şey yapmayan iki uygulaması, environment ile dağıtım.
- **Ekran görüntülemeleri:** otomatik ekran raporlaması kapatılır (SwiftUI'da
  controller adları anlamsız), sekme ve ekranlar için elle `screen_view`.
- **Olay adayları:** istek kaydı (tetikleyici, direndi mi), kilometre taşı, bırakma
  tarihi değişti, fotoğraf eklendi (kamera/galeri), tanıtım tamamlandı ya da atlandı,
  bildirime dokunma, widget'tan açılış. Kesin liste fazda birlikte seçilir.
- **Gizlilik:** istek kayıtları sağlıkla ilgili sayılabilir; serbest metin notlar ve
  fotoğraf asla gönderilmez, olaylara yalnızca sayı ve kategori girer. Gizlilik
  manifesti, App Privacy cevapları ve gizlilik politikası güncellenir (Faz 18'de girilir).
- **Konu anlatımı:** uygulama yaşam döngüsünde başlatma, protokol ve environment ile
  bağımlılık (UIKit'teki singleton/delegate karşılığı), alan modelini SDK'dan ayırmak,
  SwiftUI'da görünürlük (`onAppear`, sekme seçimi), gizlilik manifesti.
- **Bitti sayılır:** olaylar DebugView'da görünüyor; testlerde ve Debug'da gerçek veri
  gitmiyor.

### [ ] Faz 15 — Zorunlu güncelleme (Firebase Remote Config)
İstek (2026-12-03). İzmir Dolmuş'ta aynısı var ("Faz A", "AU").
- Remote Config'te `ios_min_version` (String). Uygulamadaki varsayılan sürümden
  düşük olduğu için hiçbir zaman kilitlemez.
- `AppVersion` (sayısal karşılaştırma, eksik kısım 0) ve "güncelleme gerekli mi"
  kuralı saf tipler, testli. Okunamayan ya da bozuk değer asla kilitlemez.
- Açılışta ve uygulama öne her geldiğinde kontrol (`scenePhase`). Gerekiyorsa tam
  ekran "Yeni sürüm gerekli" ve App Store bağlantısı.
- App Store bağlantısı için uygulamanın Apple ID'si gerekir: App Store Connect'te
  uygulama kaydı bu fazda açılabilir (Faz 18'in ilk adımı).
- Neden 1.0'da: mekanizma yalnızca onu içeren sürümlerde çalışır; sonradan eklense
  ilk sürümün kullanıcıları zorlanamaz.
- **Konu anlatımı:** Remote Config (varsayılanlar, fetch ve activate, önbellek),
  `scenePhase`, kökte engelleyici ekran, sürüm karşılaştırması ve testleri.
- **Bitti sayılır:** konsolda değer yükseltilince ekran çıkıyor, geri alınınca kalkıyor.

### [ ] Faz 16 — AdMob reklamları
İstek (2026-12-03).
- **Hesap (kullanıcı):** AdMob'da uygulama ve reklam birimleri. Debug'da Google'ın test
  birimleri, Release'te gerçekleri.
- **SDK:** Google Mobile Ads (SPM; UMP onunla gelir). Info'da uygulama kimliği,
  `SKAdNetworkItems`, `NSUserTrackingUsageDescription`.
- **Rıza:** UMP (AB/Birleşik Krallık için GDPR mesajı), ardından ATT. Tanıtım
  akışından sonra sorulur. UMP sonucu Analytics'in rıza ayarına aktarılır (Faz 14).
- **Yerleşim:** banner, uygun ekranlarda. İstek kaydı formu gibi zor anlarda reklam
  gösterilmez. Gösterim kuralları saf bir tipte, testli. Premium'da (Faz 17)
  reklamlar kapanabilsin diye tek bir açma/kapama noktası.
- **İçerik:** AdMob'da hassas kategoriler engellenir; alkol tetikleyicilerden biri,
  bir bırakma uygulamasında alkol reklamı ters düşer.
- **Yayından sonra (Faz 18):** AdMob uygulamayı App Store kaydına bağlamadan incelemez,
  geliştirici sitesinde `app-ads.txt` ister. İzmir Dolmuş'ta reklamlar bu yüzden
  yayından sonra bir süre gelmedi.
- **Konu anlatımı:** UMP ve ATT akışı, UIKit tabanlı bir SDK view'ını SwiftUI'a
  sarmak, reklam yaşam döngüsü, gizlilik ve App Privacy'deki karşılığı.
- **Bitti sayılır:** test reklamları görünüyor, rıza akışı AB test coğrafyasıyla
  deneniyor, Release derlemesi gerçek birimleri kullanıyor.

### [ ] Faz 17 — Paywall ve uygulama içi satın alma
İstek (2026-12-03): premium sürüm ya da kişisel plan satışı. **Fazın başında
kararlaştırılacak:**
- Ne satılıyor: premium (reklamsız + ek özellikler) mi, kişisel bırakma planı mı,
  ikisi mi?
- Nasıl: abonelik, tek seferlik kilit (non-consumable) ya da tüketilebilir ürün.
- Premium'a ne girer, ücretsizde ne kalır.

Teknik zemin (karardan bağımsız):
- StoreKit 2: ürünleri yükleme, satın alma, `Transaction.updates` dinleyicisi,
  `currentEntitlements`, geri yükleme. Hak durumu `@Observable` bir store'da;
  reklamlar ona göre kapanır.
- Paywall ekranı: StoreKit'in SwiftUI view'ları (`SubscriptionStoreView`,
  `ProductView`, iOS 17) ya da özel tasarım.
- Yerel deneme StoreKit configuration dosyasıyla (simülatörde, hesapsız); ardından
  sandbox test kullanıcıları.
- **Hesap (kullanıcı):** App Store Connect'te Paid Apps Agreement (banka ve vergi
  bilgileri), ürünlerin kaydı. Ürünler ilk kez sürümle birlikte incelemeye gider.
- App Review: geri yükleme düğmesi; abonelikte koşullar ve gizlilik bağlantıları.
- **Konu anlatımı:** StoreKit 2 (async sequence, `VerificationResult`), hak yönetimi,
  StoreKit testleri, satın alma akışının hataları ve iptali.
- **Bitti sayılır:** StoreKit dosyasıyla ve sandbox'ta satın alma, geri yükleme ve
  hakkın uygulamaya yansıması çalışıyor.

### [ ] Faz 18 — App Store'da yayın
İstek (2026-12-03): son faz.
- **Hesap (kullanıcı):** ücretli Apple Developer Program üyeliği (projedeki takım
  `L279NTSG4F`; ücretli üyelik olup olmadığı kontrol edilecek), App Store Connect'te
  uygulama kaydı (Faz 15'te açılmadıysa).
- **Web sitesi:** gizlilik politikası (Analytics, AdMob, satın alma; fotoğraf ve
  kayıtlar cihazda kalır), destek sayfası, AdMob için `app-ads.txt`.
- **Mağaza bilgileri:** uygulama ikonu (Bakım), ekran görüntüleri (6,9 inç),
  açıklama, anahtar kelimeler, yaş sınırı anketi (tütün ile ilgili içerik), App
  Privacy cevapları, şifreleme beyanı, inceleme notu.
- **Sağlık iddiaları:** kilometre taşı metinleri ("Kalp krizi riski düşmeye başlar"
  gibi) tıbbi bilgi sayılır; kaynak gösterilmesi (DSÖ gibi) App Review'a karşı
  güvence olur.
- TestFlight iç testi, gerçek cihazda son tur (kamera, bildirimler, satın alma,
  reklamlar), arşivleme ve yükleme, incelemeye gönderme.
- **Yayından sonra:** AdMob'da uygulamayı mağaza kaydına bağlamak, `app-ads.txt`
  doğrulaması, Remote Config'teki asgari sürümün varsayılanda kaldığının kontrolü.
- **Konu anlatımı:** imzalama ve provisioning, sürüm ve derleme numaraları, App
  Review'da sık ret nedenleri (izin metinleri, ATT, satın alma, sağlık bilgisi),
  TestFlight, aşamalı yayın, yayın sonrası izleme.
- **Bitti sayılır:** uygulama App Store'da.

### Faz dışı adaylar
- **Yeni deneme / nüks akışı:** model birden çok denemeyi destekliyor (`endDate`),
  ama arayüzde deneme bitirilemiyor ve geçmiş görünmüyor. "Tüm ayarları sıfırla"
  aktif denemenin başlangıcını şimdiye çekiyor: geçmişi yeniden yazıyor, yeni deneme
  açmıyor. Fotoğraf denemeye bağlı olduğu için (Faz 9) yeni denemenin yeni fotoğrafı
  olur. Premium'a aday bir özellik de olabilir (Faz 17).
- **Konum:** hava kalitesi İstanbul'a sabit (`AirQualityView.swift:12`).
  CoreLocation izni, önce nedenini anlatan bir ekranla.
- **Faz 1–7'nin konu notları:** `LEARNING.md` kayıp; istenirse yeniden yazılır.
