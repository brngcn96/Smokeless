# Faz 11 Konu Anlatımı: Tanıtım akışı

Bu belge Faz 11'in beş parçasını anlatıyor: ilk açılış kuralı, tanıtım slaytları, ilk kurulum, doğrulama, sigara geçmişi ve isli Pofi.

- Başlık 1–10 Parça 1–3'ü anlatıyor.
- Parça 4'te (temiz kurulum, Light/Dark, AX5, Reduce Motion, VoiceOver) altı şey düzeltildi. Etkilenen başlıklara **Güncel not (Parça 4)** kutuları eklendi.
- Parça 4'ün kendi anlatımı "Parça 4" bölümünde.
- Parça 5 (sigara geçmişi, isli Pofi, yüzen buton, pencere) en sonda, "Parça 5" bölümünde. Kuruluma bir adım ekledi: eski başlıklardaki "4 kurulum adımı, 8 aşama" artık "5 adım, 9 aşama".
- Kod bağlantıları bugünkü satırlara göre.

Düzen Faz 10'daki gibi:
- Kod projede, sen okuyorsun.
- Kavramlar bizim kodumuz üzerinden, UIKit karşılıkları ve tuzaklarıyla anlatılıyor.
- Faz 10'da anlatılanı tekrar etmiyorum; gerektiğinde "Faz 10, Bölüm X" diye atıf yapıyorum. Atıflar [Faz10-Konu-Anlatimi.md](Faz10-Konu-Anlatimi.md)'ye.

---

## Ne yapıldı (kısaca)

- **Kural:** tanıtım yalnızca yeni kurulumda çıkıyor. Eski sürümden güncelleyen kullanıcının veritabanında veri olduğu için bayrak açılıyor ve kullanıcı doğrudan Bugün'e düşüyor.
- **Akış:** 4 slayt kaydırılarak gezilir. Ardından 4 kurulum adımı "İleri" ile geçilir: bırakma zamanı, alışkanlık, fotoğraf ve bildirim. Her adım atlanabilir; atlanan adımın değeri değişmez.
- **Gösterim:** `RootView`'da sekmelerin üstünde tam ekran bir katman (`overlay`). Akış bitince bayrak açılıyor ve katman kendiliğinden kalkıyor. Parça 1–3'te bu bir örtüydü (`fullScreenCover`). Temiz kurulumda ilk karede Bugün göründüğü için Parça 4'te katmana geçti.
- **Debug:** Ayarlar › Geliştirici › "Tanıtımı yeniden göster".
- **Testler:** 14 yeni test (biri Parça 4'te), toplam 36 suite'te 207 test.
- **Parça 4:** ayrı bir temiz simülatörde uçtan uca deneme ve altı düzeltme:
  - ilk karede Bugün görünmesi;
  - açılış ekranının rengi;
  - yarıda kalan tanıtımın bir daha çıkmaması;
  - klavye ve "Bitti";
  - AX5'te kesilen fiyat;
  - VoiceOver'daki adım etiketi.

---

## Okuma rotası (~15 dk)

Sırayla aç; her satırda neye bakacağın yazıyor.

1. [RootView.swift:68](Smokeless/App/RootView.swift:68): tanıtım katmanı (`.overlay`) ve hemen altındaki `.environment` sırası. Üstünde [RootView.swift:59](Smokeless/App/RootView.swift:59): katman açıkken sekmeleri VoiceOver'dan gizleyen satır.
2. [SmokelessApp.swift:36](Smokeless/App/SmokelessApp.swift:36): göç neden `init`'te. Kuralın kendisi [OnboardingFlow.swift:106](Smokeless/Core/Onboarding/OnboardingFlow.swift:106)'da.
3. [OnboardingFlow.swift:41](Smokeless/Core/Onboarding/OnboardingFlow.swift:41): `OnboardingStage`. Akışın bütün sırası 6 satırda: `all`, `next`, `previous`, `skipped`.
4. [OnboardingView.swift:62](Smokeless/Features/Onboarding/OnboardingView.swift:62): `content`'teki `switch`. Neden yalnızca kurulum dalında `.id(step)` var?
5. [OnboardingView.swift:92](Smokeless/Features/Onboarding/OnboardingView.swift:92): `introPage`, `stage`'i pager'ın anladığı bir `Binding<IntroPage>`'e çeviriyor.
6. [IntroPager.swift:19](Smokeless/Features/Onboarding/IntroPager.swift:19): sayfalı `TabView`. Ardından [IntroPager.swift:38](Smokeless/Features/Onboarding/IntroPager.swift:38): dikey `ViewThatFits`.
7. [OnboardingFlow.swift:129](Smokeless/Core/Onboarding/OnboardingFlow.swift:129): `OnboardingDraft`. Özellikle [apply](Smokeless/Core/Onboarding/OnboardingFlow.swift:169): yalnızca onaylanan adımlar yazılıyor.
8. [SetupSteps.swift:85](Smokeless/Features/Onboarding/SetupSteps.swift:85): `HabitStep`. `FocusState<Bool>.Binding` parametresi ve [priceRow](Smokeless/Features/Onboarding/SetupSteps.swift:130). Ardından [OnboardingView.swift:148](Smokeless/Features/Onboarding/OnboardingView.swift:148): fiyat yazılırken ana düğme "Bitti" oluyor.
9. [OnboardingTests.swift:19](SmokelessTests/OnboardingTests.swift:19): testlerin adlarını oku. Akışın kuralları orada cümle cümle yazıyor.

---

## 1. `fullScreenCover` mı, koşullu kök mü?

İlk açılışta tanıtımı göstermenin iki yolu var.

```swift
// A) Koşullu kök
if onboardingCompleted { MainTabs() } else { OnboardingView() }

// B) Örtü (Parça 1–3'teki hâli) — RootView.swift
TabView(selection: $router.selectedTab) { … }
    .fullScreenCover(isPresented: isShowingOnboarding) {
        OnboardingView()
    }
```

**A'da** iki dal iki farklı kimlik (Faz 10, Bölüm 1.7). Bayrak değişince tanıtım tamamen yok oluyor ve sekmeler sıfırdan kuruluyor. Geçişi `transition` ile kendin tasarlarsın.

**B'de** sekmeler baştan beri altta kurulu duruyor. Örtü kapanınca kullanıcı aşağı kayan ekranın arkasından, girdiği değerlerle dolu Bugün'ü görüyor. Kapanış animasyonu sistemden hazır geliyor. Bizim için ikinci bir fayda daha var: Bugün ekranı ilk açılışta denemeyi (`QuitAttempt`) örtünün altında açmış oluyor. Kurulumun fotoğraf adımı bu denemeye yazabiliyor ([prepareAttempt](Smokeless/Features/Onboarding/OnboardingView.swift:223)).

**`fullScreenCover` ile `.sheet` arasındaki fark burada önemli:** sheet aşağı kaydırılarak kapatılabilir, örtü kapatılamaz. Tek çıkış akışın sonu.

**UIKit karşılığı:**
- B: `vc.modalPresentationStyle = .fullScreen` ve ardından `present(vc, animated: true)`.
- A: `window.rootViewController`'ı değiştirmek, genelde `UIView.transition(with: window, …)` içinde.

**Tuzak 1, bağlamanın `set`'i (Parça 1–3 sürümü).** Örtüyü bir bayrağa bağlamak için `Binding(get:set:)` yazdık:

```swift
private var isShowingOnboarding: Binding<Bool> {
    Binding(get: { !onboardingCompleted }, set: { onboardingCompleted = !$0 })
}
```

`set`, sistem örtüyü kendisi kapatırsa çağrılır. `fullScreenCover`'da kullanıcı bunu yapamadığı için pratikte hiç çağrılmıyor. Ama bir gün bunu `.sheet`'e çevirirsen aşağı kaydırma `set(false)` çağırır. O da bayrağı açar ve tanıtım "bitti" sayılır. Sheet'e geçersen `.interactiveDismissDisabled()` şart.

**Tuzak 2, modifier sırası ve environment.** Örtü `.environment(router)` ve `.environment(notifications)`'tan **önce** duruyor. Modifier'lar içten dışa sarılıyor; `.environment` kendisinden önce (içte) kalan her şeye, sunulan örtünün içeriğine de değer veriyor. Sırayı ters çevirseydin `OnboardingView`'daki `@Environment(NotificationScheduler.self)` değeri bulamaz ve uygulama çökerdi. Kural: **sunulan içerik, environment'ı sunum modifier'ının bulunduğu yerden alır.**

> **Güncel not (Parça 4):** Temiz kurulumda baktık.
> - **Bulgu:** ilk karede Bugün göründü, örtü ancak ondan sonra aşağıdan kaydı.
> - **Şimdiki gösterim:** üçüncü bir yol, C) katman: `.overlay { if … }`.
> - `isShowingOnboarding` artık bir `Binding` değil, düz bir `Bool`. Tuzak 1 ortadan kalktı; katmanı aşağı kaydırıp kapatmak zaten mümkün değil.
> - Tuzak 2 aynen geçerli: katman da environment'ı modifier'ın durduğu yerden alıyor.
> - **Karşılığında:** sunumun bedava verdiği iki şeyi (VoiceOver'da alttaki ekranı gizlemek, açılış/kapanış animasyonu) kendimiz yazdık.
>
> Ayrıntı: Parça 4, başlık P4.1.

## 2. İlk açılış bayrağı: "ne zaman kontrol edilir?" asıl soru

Bayrak sıradan bir `@AppStorage(StorageKey.onboardingCompleted)`. İki view aynı anahtarı okuyor: `RootView` örtüyü açmak için, `OnboardingView` de bitirince `true` yazmak için. `@AppStorage` `UserDefaults`'u izlediği için birinin yazdığını öbürü hemen görüyor. Örtüyü bu yüzden `dismiss()` ile değil, bayrakla kapatıyoruz.

İnce nokta zamanlamada:

```swift
// SmokelessApp.init — view'lar kurulmadan önce
container = try .smokeless()
OnboardingGate.markExistingUser(in: container.mainContext)
```

`markExistingUser` şöyle çalışıyor: bayrak kapalıysa ve veritabanında deneme ya da kayıt varsa bayrağı açıyor. Neden `RootView`'ın `.task`'ında değil? Çünkü Bugün ekranı ilk karede `QuitAttempt.activeOrNew` ile bir deneme oluşturuyor. Kontrol ondan sonra yapılsaydı yepyeni kullanıcı da "verisi var" sayılır, tanıtımı hiç görmezdi. `App.init` görünüm ağacından önce çalışan tek yer.

> **Güncel not (Parça 4):** Yukarıdaki cümlede bir hata saklıydı.
> - **Sorun:** kontrol *her açılışta* yapılıyordu. Tanıtımın ortasında uygulama kapanınca, Bugün'ün açtığı deneme kaydedilmiş oluyordu. Sonraki açılışta yeni kullanıcı "eski kullanıcı" sayıldı ve tanıtımı bir daha görmedi; temiz kurulumda bunu gördük.
> - **Düzeltme:** karar artık bir kez veriliyor, anahtar hiç yazılmamışken. Yeni kullanıcıya `false` yazılıyor.
>
> Ayrıntı: P4.2.

- **UIKit karşılığı:** `application(_:didFinishLaunchingWithOptions:)` içinde `UserDefaults.standard.bool(forKey:)` ile kontrol, sonra hangi ekranın kök olacağına karar vermek.
- **Tuzak, "hasLaunchedBefore" kalıbı:** yalnızca bir bayrağa bakmak yeni kurulumla güncellemeyi ayıramaz. Faz 11'den önceki sürümde bu anahtar hiç yoktu, yani güncelleyen herkes için de kapalı. Ayıran şey veri: `fetchCount` ile sayıyoruz, nesneleri belleğe çekmiyoruz.
- **Durum ile tercih farkı:** bu anahtar bir tercih değil, bir durum. "Tüm ayarları sıfırla" ona dokunmuyor ([StorageKey.swift](Smokeless/Core/Preferences/StorageKey.swift)). Sıfırlayan kişiye tanıtımı yeniden göstermek yanlış olurdu.
- **Test edilebilirlik:** `markExistingUser(in:defaults:)`, `UserDefaults`'u parametre olarak alıyor. Testler `UserDefaults(suiteName:)` ve bellek içi bir container veriyor; gerçek ayarlara dokunmuyor. Faz 10, Bölüm 2.7'deki "tarihi dışarıdan almak" ile aynı fikir.

## 3. Hesaplanan `Binding(get:set:)`: bir değeri başka bir biçime çevirmek

Pager bir `Binding<IntroPage>` istiyor; bizim tuttuğumuz değer ise `OnboardingStage`. Arada bir çevirici var:

```swift
private var introPage: Binding<IntroPage> {
    Binding(
        get: { if case .intro(let page) = stage { page } else { .counter } },
        set: { stage = .intro($0) }
    )
}
```

- Kullanıcı kaydırınca pager `set`'i çağırıyor ve `stage` güncelleniyor. "İleri"ye basınca `stage` değişiyor ve pager `get` ile yeni sayfayı okuyor.
- Tek doğruluk kaynağı (`stage`) korunuyor. Ayrı bir `@State var page` tutsaydık ikisini senkron tutmak zorunda kalırdık; bu, iki kaynaklı state'in klasik hatası.
- `isShowingOnboarding` da aynı kalıp: `Bool`'u tersine çeviriyor.

**UIKit karşılığı:** yok. UIKit'te bunu delegate'te elle yaparsın: `pageViewController(_:didFinishAnimating:…)` içinde modeli güncellemek, model değişince de `setViewControllers(_:direction:animated:)` çağırmak.

**Tuzak:** `get` saf olmalı. İçinde state değiştirmek ya da pahalı iş yapmak yok; SwiftUI onu istediği kadar çağırabilir. `else { .counter }` dalı yalnızca derleyiciyi memnun etmek için var. Kurulumdayken pager zaten ekranda değil.

## 4. Sayfalı `TabView`: `selection` + `tag`

`TabView` yalnızca sekme çubuğu değil. `.page` stiliyle her çocuk yatay kaydırılan bir sayfa oluyor:

```swift
TabView(selection: $page) {
    ForEach(IntroPage.allCases) { page in
        IntroSlide(page: page)
            .tag(page)
    }
}
.tabViewStyle(.page(indexDisplayMode: .never))
```

- **`selection` + `tag`:** hangi sayfanın gösterileceğini `tag` değeri belirliyor. Kaydırınca `selection` o sayfanın tag'ine dönüyor.
- **`indexDisplayMode: .never`:** sistemin beyaz noktalarını kapatıyor. Krem zeminde neredeyse görünmüyorlardı; yerine tasarım sisteminin renklerinde kendi `PageIndicator`'ımız var ([IntroPager.swift:167](Smokeless/Features/Onboarding/IntroPager.swift:167)). VoiceOver için tek öğe ("Sayfa, 2 / 4"); Reduce Motion açıkken animasyon `nil`.
- **UIKit karşılığı:** `UIPageViewController(transitionStyle: .scroll, …)`. Önceki ve sonraki sayfa için `dataSource`, göstergeyi güncellemek için `delegate` ve ayrı bir `UIPageControl` gerekir. Burada tek bir `Binding` iki yönü de taşıyor.

**Tuzak 1, tag tipi:** tag'in tipi `selection`'ın tipiyle **birebir** aynı olmalı. `Binding<IntroPage>`'e `.tag(page.rawValue)` (yani `Int`) verirsen derleyici bir şey demez, ama seçim sessizce çalışmaz.

**Tuzak 2, kaydırma çakışması:** kurulum adımlarını bu pager'a koymadık. `DatePicker`'ın takvimi ve `Stepper` kendi dokunuşlarını istiyor; sayfa kaydırmasıyla çakışırlardı. Ayrıca "İleri"ye basmadan kaydırıp geçmek, "onaylanmadan geçildi" ile "atlandı" ayrımını bulanıklaştırırdı (başlık 7). Slaytlar kaydırılıyor, adımlar kaydırılmıyor.

## 5. Saf aşama makinesi: sıra kuralları view'ın dışında

Faz 10, Bölüm 4.2'de "İstek geldi" akışını bir enum ile kurmuştuk. Orada sıra view'ın içindeydi: `BreathingStep { show(.form) }`. Burada sekiz aşama var ve geri/atla kuralları da eklendi. Bu yüzden sıra, view'dan ayrı, test edilebilir bir tipte duruyor:

```swift
nonisolated enum OnboardingStage: Hashable, Sendable {
    case intro(IntroPage)
    case setup(SetupStep)

    static let all = IntroPage.allCases.map(OnboardingStage.intro)
                   + SetupStep.allCases.map(OnboardingStage.setup)

    var next: OnboardingStage? { neighbor(offset: 1) }
    var previous: OnboardingStage? { neighbor(offset: -1) }
    var skipped: OnboardingStage? {
        switch self {
        case .intro: .setup(SetupStep.allCases[0])
        case .setup: next
        }
    }
}
```

- **`OnboardingStage.intro` bir fonksiyon:** associated value'lu bir case, `(IntroPage) -> OnboardingStage` tipinde bir fonksiyon gibi kullanılabiliyor. `map(OnboardingStage.intro)` bu yüzden çalışıyor.
- **View yalnızca soruyor:** `advance()` içinde `stage.next` var; `nil` dönerse akış bitiyor ([OnboardingView.swift:189](Smokeless/Features/Onboarding/OnboardingView.swift:189)). Yeni bir slayt eklemek `IntroPage`'e bir case eklemek demek; view'da sıra değişmiyor.
- **Testler UI'sız:** "Kurulumun ilk adımından geri gelince son slayt", "Atla her slayttan kurulumun ilk adımına" gibi kurallar 4 kısa testte. Simülatör açmadan.
- **`nonisolated` + `Sendable`:** projede varsayılan izolasyon MainActor (Faz 10, Bölüm 1.11). Saf veri tipi olduğu için ana thread'e bağlamıyoruz. `static let all` da `Sendable` olduğu için güvenli bir global sabit.

**UIKit karşılığı:** bir "coordinator" nesnesinin içindeki `currentStep` ve `func nextViewController()`. Fark şu: orada coordinator view controller'ları da yaratır. Burada tip yalnızca "hangi aşama?" sorusunu cevaplıyor; çizmek view'ın işi.

## 6. `.id` + `.transition`: geçiş hangi view'a bağlı?

```swift
@ViewBuilder private var content: some View {
    switch stage {
    case .intro:
        IntroPager(page: introPage)
            .transition(.opacity)
    case .setup(let step):
        setupView(step)      // içinde de bir switch var
            .id(step)
            .transition(.rise)
    }
}
```

`ZStack` ve `withAnimation` gereğini Faz 10, Bölüm 4.2'de görmüştük. Yeni olan, `.id(step)` satırı.

**`.id` olmasa ne olurdu?** Adım 1'den 2'ye geçerken dış `switch` hep aynı dalda kalıyor (`.setup`). `.transition(.rise)` modifier'ı o dalın kendisine bağlı. SwiftUI'ın gözünde o view yerinden hiç çıkmadı, yalnızca içi değişti, yani dış geçiş oynamaz. İçerideki `setupView`'ın `switch`'i dal değiştiriyor, ama onlara geçiş vermediğimiz için varsayılan solma oynar.

`.id(step)` ile her adım ayrı bir kimlik oluyor. Adım değişince eski kimlik "çıktı", yeni kimlik "girdi" sayılıyor ve `.rise` iki yönde de oynuyor. Kural:

> **Geçiş, eklenen ya da çıkarılan view'a aittir.** Bir view'ın içeriği değişiyorsa ve geçiş istiyorsan, ona yeni bir kimlik vermen gerekir.

- **Yan etki:** `.id` değişince o alt ağaçtaki bütün `@State` sıfırlanır (Faz 10, Bölüm 1.7). Burada istediğimiz bu: adımların kalıcı değeri zaten `draft`'ta, yukarıda duruyor.
- **Slaytlarda neden `.id` yok?** Bütün slaytlar tek bir `IntroPager`'ın içinde. Sayfa değişince pager yeniden kurulmuyor, yalnızca seçimi değişiyor. `.id(page)` verseydik her kaydırmada pager sıfırdan kurulur ve kaydırma animasyonu bozulurdu.
- **Reduce Motion:** `.rise` tasarım sistemindeki `MotionEffect`'e dayanıyor; Reduce Motion açıkken kayma solmaya dönüyor (Faz 10, Bölüm 1.4). Akışta ayrıca bir şey yazmadık.

**UIKit karşılığı:** `UIView.transition(from:to:duration:options:)` ya da bir container VC'de `transition(from:to:…)`. Orada "eski view, yeni view" açıkça iki nesne. SwiftUI'da bu ikisini **kimlik** belirliyor.

## 7. Taslak ve onay: formu parçalara bölmek

Alışkanlık adımındaki değerler (günde kaç sigara, pakette kaç sigara, paket fiyatı) Ayarlar'da da `@AppStorage` ile duruyor. Adımlar doğrudan `@AppStorage`'a yazabilirdi. Yazmıyorlar; akış bitene kadar bir taslakta bekliyorlar:

```swift
struct OnboardingDraft: Equatable {
    var quitDate: Date
    var cigarettesPerDay: Int
    var cigarettesPerPack: Int
    var pricePerPack: Double
    private(set) var confirmed: Set<SetupStep> = []

    func apply(to defaults: UserDefaults = .standard, attempt: QuitAttempt) {
        if confirmed.contains(.quitDate) { attempt.startDate = quitDate }
        if confirmed.contains(.habit) { /* üç anahtarı yaz */ }
    }
}
```

**Neden taslak?**
1. **"Atla" anlamlı kalsın.** Kullanıcı fiyatı değiştirip sonra "Atla" derse değer yazılmamalı. Doğrudan `@AppStorage`'a bağlı olsaydı her dokunuş anında kaydedilirdi.
2. **Tek yazma noktası.** Ne yazıldığı `apply`'da, bir yerde. Testlerde `UserDefaults(suiteName:)` ile "yalnızca onaylanan yazılıyor" doğrulanıyor.
3. **Debug'da gerçek veri korunuyor.** "Tanıtımı yeniden göster" taslağı kayıtlı değerlerden başlatıyor (`OnboardingDraft.current`). Bugün simülatörde denedim: akışı açıp fiyatı değiştirdim, hiçbir adımı onaylamadan uygulamayı yeniden başlattım. Bugün ekranındaki ₺4.661 olduğu gibi kaldı.

Fotoğraf ve bildirim adımları taslakta yok, çünkü ikisi de değer değil, **eylem**. Fotoğraf seçmek Faz 9'un `QuitPhotoCard`'ı ile anında kaydediliyor (kartı olduğu gibi yeniden kullandık). İzin istemek de anında sistem penceresini açıyor.

**`$draft.quitDate`: bağlamanın içinden bağlama.** `draft` bir `@State` struct. `$draft` bir `Binding<OnboardingDraft>`. `$draft.quitDate` ise bir `Binding<Date>`. `Binding` `@dynamicMemberLookup` ile işaretli; struct'ın her yazılabilir özelliği için otomatik bir alt bağlama üretiyor (key path ile). Böylece `QuitDateStep` yalnızca `@Binding var date: Date` biliyor; taslaktan, `UserDefaults`'tan ya da `QuitAttempt`'ten habersiz. Önizlemede bir `@State var date` vermek yetiyor.

**`.task` neden?** Taslağın bırakma zamanı süren denemeden geliyor, deneme de `modelContext`'ten. Environment bir view'ın `init`'inde henüz yok; ancak `body` çalışırken ya da `.task`/`.onAppear`'da okunabiliyor. Bu yüzden `@State` başlangıçta `.now` ile kuruluyor ve `prepareAttempt()` onu `.task`'ta düzeltiyor.

**UIKit karşılığı:** akış boyunca view controller'dan view controller'a elden ele geçirilen bir model nesnesi (`prepare(for:sender:)` ya da coordinator). Son ekranda "Kaydet" denince yazılır.

**Tuzak, `@State` başlangıç değeri:** `@State private var draft = OnboardingDraft.current(quitDate: .now)` satırı, `OnboardingView` struct'ı her yeniden oluşturulduğunda çalışır (`RootView`'ın body'si her yeniden hesaplandığında). Ama yalnızca **ilk** değer saklanır, sonrakiler atılır. Burada okuma ucuz olduğu için sorun yok. Başlangıç değerinde ağır bir iş (dosya okuma, ağ) yapmak ise her seferinde boşa çalışmak demek.

## 8. `ViewThatFits(in: .vertical)` ve son seçenek olarak ScrollView

`ViewThatFits`'i Faz 10'da iki kez yatay eksende gördük (Bölüm 3.3 ve 8.1). Slaytta dikey eksende kullanıyoruz:

```swift
ViewThatFits(in: .vertical) {
    slide(showsArtwork: true)              // 1) sığarsa: ortalanmış, kaydırmasız
    ScrollView {                           // 2) sığmazsa: kaydırılabilir
        slide(showsArtwork: !dynamicTypeSize.isAccessibilitySize)
    }
    .scrollBounceBehavior(.basedOnSize)
}
```

- **`in: .vertical`:** yalnızca yüksekliğe bakıyor. Genişlik zaten ekran genişliği; metin o genişlikte satır sarıyor ve ideal yüksekliğini bildiriyor.
- **`Spacer(minLength: 0)` burada kritik.** Ölçümde Spacer'ın ideal boyu minimum boyu, yani 0. Böylece `ViewThatFits` yalnızca içeriği ölçüyor (görsel ve metin). İçerik sığarsa Spacer'lar büyüyüp onu ortalıyor. `Spacer()` deseydin varsayılan minimum aralık hesaba katılırdı.
- **Son seçenek her zaman gösterilir** (Faz 10, Bölüm 8.1'deki tuzak). Bu yüzden sona "her durumda kabul edilebilir" olan ScrollView'ı koyduk. AX boyutlarında görsel de çıkıyor, metin öne geçiyor.
- **`scrollBounceBehavior(.basedOnSize)`:** içerik sığıyorsa ScrollView esnemiyor. Kurulum adımlarının iskeletinde de aynı modifier var. İçerik kısayken ekranın "boşuna" yaylanması bir şeyin bozuk olduğu hissini veriyor.

**UIKit karşılığı:** içeriği her durumda bir `UIScrollView`'a koyup `contentSize` ekrandan küçükse `alwaysBounceVertical = false` yapmak ve ortalamak için ek kısıtlar yazmak. Burada iki ayrı düzen arasında framework seçiyor.

## 9. `@FocusState` ve klavye toolbar'ı

> **Güncel not (Parça 4):** Klavye toolbar'ı kaldırıldı.
> - Fiyat yazılırken alttaki ana düğme "Bitti" oluyor ve yalnızca odağı kapatıyor ([OnboardingView.swift:148](Smokeless/Features/Onboarding/OnboardingView.swift:148)). Odak kapanınca yeniden "İleri".
> - `@FocusState`'in nerede durduğu ve `.focused` aynen geçerli. Değişen tek şey "Bitti"nin yeri.
> - Aşağıdaki toolbar kodu Parça 1–3 sürümü. Neden değişti: P4.3.

Fiyat alanı ondalık klavye açıyor (`.decimalPad`). Bu klavyede "Return" yok, yani kullanıcı klavyeyi kapatamıyor. Çözümün iki parçası var:

```swift
// OnboardingView — kararı veren yer
@FocusState private var isEditingPrice: Bool
HabitStep(draft: $draft, isEditingPrice: $isEditingPrice)

// HabitStep — alanın olduğu yer
var isEditingPrice: FocusState<Bool>.Binding
TextField(…).focused(isEditingPrice)
.toolbar {
    ToolbarItemGroup(placement: .keyboard) {
        Spacer()
        Button("Bitti") { isEditingPrice.wrappedValue = false }
    }
}
```

- **`@FocusState` nerede durmalı?** Odağı değiştirmesi gereken en üstteki yerde. "İleri" düğmesi `OnboardingView`'da ve basılınca klavyeyi kapatıyor (`isEditingPrice = false`). Bu yüzden durum orada; `HabitStep`'e `$isEditingPrice` ile bir `FocusState<Bool>.Binding` iniyor. `@Binding`'in odak versiyonu gibi düşün.
- **`.focused(_:)`:** alan odaklanınca değer `true`, odak gidince `false` oluyor. Ters yönde de çalışıyor: `false` yazarsan klavye kapanıyor.
- **`placement: .keyboard`:** toolbar öğesi klavyenin üstünde beliriyor. `OnboardingView`'da bir `NavigationStack` olduğu için toolbar'ın bağlanacağı bir yer var. "Alışkanlık" önizlemesini de bu yüzden `NavigationStack`'e sarmıştık (Parça 4'te toolbar gidince o da kalktı).
- **`.scrollDismissesKeyboard(.interactively)`:** adımın ScrollView'ını aşağı çekince klavye parmakla birlikte iniyor.

**UIKit karşılığı:** `textField.becomeFirstResponder()` / `resignFirstResponder()` ve `inputAccessoryView`'a bir `UIToolbar` koymak. SwiftUI'da odak bir değer: "klavyeyi kapat" bir metot çağrısı değil, `false` yazmak.

**Tuzak, biçimli `TextField` ne zaman yazar?** `TextField(value: $draft.pricePerPack, format: .currency(…))` metni sayıya çeviriyor. Bugün simülatörde (iOS 27) denedim: "150" yazarken yıllık birikim kartı anında ₺54.7xx'e döndü, yani değer yazarken taslağa geçiyor. Hedefimiz iOS 18 ve orada denemedik. Bu yüzden "İleri"den önce odak kapanıyor: düzenleme her durumda bitiyor, alanın değeri ne zaman yazdığına bağlı kalmıyoruz. Parça 4'ten beri bunu "Bitti" yapıyor; odak açıkken "İleri" görünmüyor. Koddaki yorumu da bugünkü gözleme göre düzelttim ([OnboardingView.swift:39](Smokeless/Features/Onboarding/OnboardingView.swift:39)).

## 10. Küçükler

- **Generic iskelet:** `SetupStepLayout<Content: View>` ve `@ViewBuilder let content` ([SetupSteps.swift:15](Smokeless/Features/Onboarding/SetupSteps.swift:15)), `MilestonesCard`'daki kalıbın aynısı (Faz 10, Bölüm 3.2). Bu sefer bir kartın değil, bir ekranın iskeleti: dört adım aynı başlık düzenini paylaşıyor, içerik çağırandan geliyor.
- **`.disabled` bir kapsayıcıda:** `bottomBar`'ın VStack'ine verilen `.disabled(isRequestingPermission)` içindeki **bütün** düğmeleri kilitliyor. `.disabled` aslında environment'a `isEnabled = false` yazıyor ve aşağı doğru akıyor (Faz 10, Bölüm 1.6). İzin penceresi açıkken "Bildirimleri aç"a ikinci kez basılıp iki istek gitmesin diye.
- **`Task { await … }` bir düğmeden:** `enableNotifications()` önce tercihi açıyor, sonra izni istiyor, sonra bitiriyor ([OnboardingView.swift:203](Smokeless/Features/Onboarding/OnboardingView.swift:203)). Kullanıcı reddetse de tercih açık kalıyor. Ayarlar'daki davranış da böyle: izin sonradan verilirse plan kendiliğinden yazılıyor.
- **`LocalizedStringResource` ile `LocalizedStringKey`:** slayt başlıkları bir enum'da saklanıyor ve `LocalizedStringResource` dönüyor. Bu bir **değer**: saklanabilir, taşınabilir, gösterildiği yerde çevrilir. `primaryTitle` ise doğrudan `Text`'e giden bir `LocalizedStringKey`. İkisi de String Catalog'a düşüyor.

---

## İstersen düşün (3 soru)

1. Parça 1–3 sürümünde `isShowingOnboarding` bir `Binding`'di. `set`'i neden vardı ve `fullScreenCover`'da neden pratikte hiç çağrılmıyordu? Örtüyü `.sheet`'e çevirip başka hiçbir şeye dokunmasaydık, aşağı kaydıran bir kullanıcı ne yaşardı?
2. [OnboardingView.swift:73](Smokeless/Features/Onboarding/OnboardingView.swift:73)'teki `.id(step)` satırını silsek, kurulum adımları arasında geçerken ne görürdün? Neden?
3. `OnboardingGate.markExistingUser`'ı `SmokelessApp.init`'ten alıp `RootView`'ın `.task`'ına taşısaydık, uygulamayı ilk kez kuran biri ne görürdü?

## 5 dakikalık Canvas görevi

[IntroPager.swift](Smokeless/Features/Onboarding/IntroPager.swift)'i aç, "Slaytlar" önizlemesini seç.

1. Canvas'ın alt çubuğundaki Dynamic Type ayarını en büyük boyuta (AX5) çek. Slaytın kaydırılabilir düzene geçtiğini ve görselin kaybolduğunu gör.
2. Şimdi [IntroPager.swift:38](Smokeless/Features/Onboarding/IntroPager.swift:38)'deki `ViewThatFits(in: .vertical)`'ı `ViewThatFits(in: .horizontal)` yap. AX5'te ne değişti? Metin neden artık ekrandan taşıyor?
3. ⌘Z ile geri al.

İpucu: ikinci adımda `ViewThatFits` artık yalnızca genişliğe bakıyor.

---

## UIKit karşılıkları (Faz 11'e eklenenler)

| SwiftUI | UIKit |
|---|---|
| `.fullScreenCover(isPresented:)` | `modalPresentationStyle = .fullScreen` + `present(_:animated:)` |
| Koşullu kök (`if … else …`) | `window.rootViewController` değiştirmek |
| `@AppStorage` bayrağı + `App.init`'te göç | `didFinishLaunchingWithOptions` içinde `UserDefaults` kontrolü |
| `TabView` + `.page` + `selection` | `UIPageViewController` + `dataSource`/`delegate` + `UIPageControl` |
| `Binding(get:set:)` | delegate'te modeli elle senkron tutmak |
| `OnboardingStage` (saf aşama tipi) | coordinator'daki `currentStep` |
| `.id(x)` + `.transition` | `UIView.transition(from:to:…)` |
| `$draft.alan` (`@dynamicMemberLookup`) | modeli VC'ler arasında elden ele geçirmek |
| `ViewThatFits(in: .vertical)` + ScrollView | her zaman `UIScrollView` + `alwaysBounceVertical` + ortalama kısıtları |
| `@FocusState` + `.focused` | `becomeFirstResponder()` / `resignFirstResponder()` |
| `ToolbarItemGroup(placement: .keyboard)` | `inputAccessoryView` = `UIToolbar` |

---

# Parça 4: Doğrulama ve düzeltmeler

## Ne yapıldı, nasıl denendi

- **Ayrı simülatör:** "Smokeless Temiz" adında yeni bir iPhone 18 Pro (iOS 27). Temiz kurulum için uygulamayı yalnızca orada silip yeniden kurdum. Senin simülatöründeki verilere dokunulmadı.
- **İlk kareler:** ekranı `simctl io recordVideo` ile kaydedip kareleri yan yana dizdim. Açılışın ilk yarım saniyesi gözle yakalanmıyor, kare kare bakınca görünüyor.
- **Görünüm ayarları:** Dark (`simctl ui … appearance dark`), AX5 (`content_size accessibility-extra-extra-extra-large`) ve test simülatöründe Reduce Motion. Her birinde akışı baştan sona geçtim.
- **VoiceOver:** simülatörde VoiceOver çalışmıyor. Onun yerine erişilebilirlik ağacını okudum: VoiceOver'ın okuyacağı etiketler, değerler ve özellikler (trait). Gerçek VoiceOver denemesi cihazda yapılmadı.
- **Sonuç:** altı düzeltme ve bir yeni test. 36 suite'teki 207 testin hepsi geçti.

**Sorunsuz çıkanlar:**
- Koyu modda slaytlar, takvim, alışkanlık ve bildirim adımı okunaklı.
- AX5'te:
  - slaytlar dikey kayıyor ve görsel kalkıyor;
  - takvim kendini büyütüyor;
  - "Bildirimleri aç" sığıyor.
- Bildirim izni ve bırakma zamanı:
  - Kurulumda bırakma zamanını 8 Aralık seçip onayladım, "Bildirimleri aç" ile izin verdim.
  - Bugün "Son sigara: 8 Ara" gösterdi ve "3 gün dumansız!" kutlama kartı çıktı.
  - Kilometre taşı bildirimleri kendiliğinden yeniden planlandı; Debug'da "Bekleyen bildirim" 6.
  - `NotificationSync` `startDate`'i izliyor, ayrıca bir şey yazmak gerekmedi.
- Tanıtım bir kez gösteriliyor. Bittikten sonra uygulama yeniden açılınca doğrudan Bugün geliyor.

**Açık kalanlar:**
- iOS 18 çalışma ortamı (runtime) yok. Biçimli fiyat alanının iOS 18'deki davranışı ve genel bir iOS 18 turu yapılmadı.
- Gerçek VoiceOver ile cihazda deneme yapılmadı.
- Açılış ekranının koyu moddaki rengine bakılmadı.

## Okuma rotası (Parça 4, ~10 dk)

1. [RootView.swift:59](Smokeless/App/RootView.swift:59) ve [RootView.swift:68](Smokeless/App/RootView.swift:68): katman, `accessibilityHidden` ve `ZStack { if … }` + `.animation(_:value:)`.
2. [Info.plist:5](Smokeless/Info.plist:5): `UILaunchScreen` › `UIColorName`.
3. [OnboardingFlow.swift:106](Smokeless/Core/Onboarding/OnboardingFlow.swift:106): `object(forKey:)` ile "henüz karar yok". Testi: [OnboardingTests.swift:76](SmokelessTests/OnboardingTests.swift:76).
4. [OnboardingView.swift:148](Smokeless/Features/Onboarding/OnboardingView.swift:148) ve [primaryAction](Smokeless/Features/Onboarding/OnboardingView.swift:167): bir düğme, iki rol.
5. [SetupSteps.swift:130](Smokeless/Features/Onboarding/SetupSteps.swift:130): `priceRow`. Ardından [SetupSteps.swift:35](Smokeless/Features/Onboarding/SetupSteps.swift:35): adım etiketi.

## P4.1 Sunum mu, katman mı: ilk kare

**Ne gördük:** temiz kurulumda kareler şöyle sıralandı:
1. beyaz açılış ekranı;
2. **Bugün**;
3. aşağıdan kayan tanıtım.

Yani yeni kullanıcı bir an, henüz kurmadığı sayaç ekranını gördü.

**Neden:** `fullScreenCover` bir *sunum* (presentation). Arkada UIKit'in `present` mekanizması çalışıyor. Sunum, sunan ekran pencereye yerleştikten sonra başlayabiliyor; o ana kadar çizilen kare alttaki ekranın karesi. Bayrak ilk karede kapalı olsa da sonuç değişmiyor.

**Çözüm:** tanıtımı ayrı bir sunum yerine aynı görünüm ağacında bir katman yapmak:

```swift
// RootView.swift
TabView(selection: $router.selectedTab) { … }
    .accessibilityHidden(isShowingOnboarding)
    .overlay {
        ZStack {
            if isShowingOnboarding {
                OnboardingView()
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom))
            }
        }
        .animation(DS.Motion.smooth, value: isShowingOnboarding)
    }
```

Katman ağacın parçası olduğu için ilk karede zaten yerinde. Videoda açılış ekranından doğrudan tanıtıma geçiliyor; arada Bugün yok.

Sunumun bedava verdiği şeyleri artık kendimiz yazıyoruz:

- **VoiceOver:**
  - Sunulan bir ekran, altındakini VoiceOver'dan otomatik gizler. Katman gizlemez: sekmeler ekranın arkasında durduğu hâlde VoiceOver onları da gezerdi. `.accessibilityHidden(isShowingOnboarding)` bu yüzden var.
  - **Sıra önemli:** satır `TabView`'a, `.overlay`'den **önce** veriliyor. Sonra verilseydi katmanı da gizlerdi.
  - Erişilebilirlik ağacında doğruladım: tanıtım açıkken yalnızca tanıtımın öğeleri var, kapanınca sekmeler geri geliyor.
- **Animasyon:** `.transition` yalnızca eklenen ya da çıkarılan bir view'da oynar (başlık 6'daki kural). `if`'in etrafındaki `ZStack`, o view'ın girip çıktığı **sabit kap**. `.animation(_:value:)` da bu kaba bağlı.
- **Animasyonu kim veriyor?** Bayrağı yazan `finish()` içinde `withAnimation` yok, çünkü yazan view (`OnboardingView`) ile değişimi gösteren view (`RootView`) ayrı. `@AppStorage` değişince `RootView` yeniden çiziliyor. Kap değerin değiştiğini görüp animasyonu kendisi veriyor. Bu, Faz 10, Bölüm 1.8'deki örtük animasyon.
- **Reduce Motion:** `.move(edge: .bottom)` bir kayma; Reduce Motion açıkken yerine `.opacity` kullanılıyor. Test simülatöründe Reduce Motion'ı açıp kapanışı kaydettim: katman kaymadan yerinde soluyor.
- **İlk açılışta animasyon yok:** bayrak baştan kapalı. `isShowingOnboarding` hiç *değişmediği* için ekleme geçişi oynamıyor; katman ilk karede hazır. Debug'daki "Tanıtımı yeniden göster" ise değeri değiştiriyor, bu yüzden katman aşağıdan kayarak geliyor.

**Açılış ekranı:** videoda bir şey daha vardı. Açılış ekranı beyazdı, uygulamanın zemini krem; ikisi arasında bir sıçrama oluyordu. [Info.plist](Smokeless/Info.plist:5)'e şu anahtar eklendi:

```xml
<key>UILaunchScreen</key>
<dict>
    <key>UIColorName</key>
    <string>bgGrouped</string>
</dict>
```

- **Nasıl birleşiyor:** projede `GENERATE_INFOPLIST_FILE = YES` var; Xcode bizim `Info.plist`'imizi ürettiği anahtarlarla birleştiriyor. Derlenen uygulamanın plist'inde `UILaunchScreen = { UIColorName = bgGrouped }` var. Videoda da açılış artık krem.
- **UIKit karşılığı:** `LaunchScreen.storyboard`'daki kök view'ın arka plan rengi.
- **Tuzak:** iOS açılış ekranını önbelleğe alıyor. Değişikliği görmek için uygulamayı silip yeniden kurmak gerekebilir.

**UIKit karşılığı (katman):**
- Açılış: `addChild(onboardingVC)`, ardından `view.addSubview(onboardingVC.view)` ve `didMove(toParent:)`.
- Kapanış: `UIView.animate` ile aşağı kaydırmak, sonra `removeFromParent()`.
- VoiceOver: katmanın view'ına `accessibilityViewIsModal = true`.

## P4.2 "Yok" ile "false" aynı şey değil

**Ne gördük:** temiz kurulumda tanıtım açıldı. Uygulamayı arka plana alıp kapattım, sonra yeniden açtım: tanıtım yerine Bugün geldi.

**Neden:**
1. İlk açılışta Bugün ekranı (katmanın altında) bir deneme açıyor.
2. SwiftData denemeyi kendiliğinden kaydediyor.
3. `markExistingUser` her açılışta "bayrak kapalı mı, veri var mı?" diye bakıyordu.
4. İkinci açılışta veri vardı, bayrak da hâlâ kapalıydı. Kural yeni kullanıcıyı güncelleyen kullanıcıdan ayıramadı.

**Ayırmanın yolu, bayrağın üç durumu olduğunu kabul etmek:**

| Anahtar | Anlamı |
|---|---|
| hiç yazılmamış | bu kurulumda henüz karar verilmedi (yeni kurulum ya da Faz 11 öncesinden güncelleme) |
| `false` | karar verildi: tanıtım gösterilecek (ya da yarıda kaldı) |
| `true` | tanıtım bitti |

```swift
// OnboardingFlow.swift
static func isCompleted(storedFlag: Bool?, hasExistingData: Bool) -> Bool {
    storedFlag ?? hasExistingData
}

static func markExistingUser(in context: ModelContext, defaults: UserDefaults = .standard) {
    let storedFlag = defaults.object(forKey: StorageKey.onboardingCompleted) as? Bool
    guard storedFlag == nil else { return }       // karar bir kez veriliyor
    …
    defaults.set(completed, forKey: StorageKey.onboardingCompleted)   // false da yazılıyor
}
```

- **`bool(forKey:)` tuzağı:** yazılmamış anahtar için de `false` döner, yani "hiç yok" ile "false"u ayıramazsın. `object(forKey:) as? Bool` ise bir `Bool?` veriyor; `nil` "henüz karar yok" demek. `OnboardingDraft.current` da aynı kalıbı kullanıyor (`… as? Int ?? StorageDefault…`).
- **Yeni kullanıcıya `false` yazmak şart.** `@AppStorage`'ın varsayılan değeri (`= false`) diske yazılmaz, yalnızca okurken kullanılır. Biz yazmasaydık sonraki açılışta anahtar yine "yok" görünürdü.
- **Test:** [OnboardingTests.swift:76](SmokelessTests/OnboardingTests.swift:76).
  1. İlk açılışta karar veriliyor.
  2. Sonra bir deneme ekleniyor ve kural yeniden çalışıyor.
  3. Bayrak hâlâ `false`.

  Önceki kodla bu test kırmızı olurdu.
- **Yan etki (iyi yönde):** Debug'daki "Tanıtımı yeniden göster" artık uygulama yeniden açılınca da geçerli. Önceden kural yeniden açılışta bayrağı yine açıyordu.
- **UIKit karşılığı:** aynı Foundation API'si. İlk açılışı `UserDefaults.standard.object(forKey:) == nil` ile ayırmak UIKit projelerinde de bilinen kalıp.

## P4.3 Odak ile klavye aynı şey değil

Fiyat alanı için "klavyeyi nasıl kapatırız?" sorusunu dört kez cevapladık. Ders, sonuncusunun neden kaldığında.

1. **Klavye toolbar'ında "Bitti" (Parça 3).** Alt çubuk klavyenin üstüne biniyordu. iOS 27 `ToolbarItemGroup(placement: .keyboard)`'u klavyenin üstünde yüzen bir düğme olarak çiziyor; bu düğme "İleri"nin sağ alt köşesini örtüyordu.
2. **Odaktayken alt çubuğu gizlemek.**
   - Yazılım klavyesiyle düzgün görünüyordu.
   - Sonra simülatör panelinde donanım klavyesi bağlıyken denedim. Alan odakta, ama ekranda ne klavye ne "Bitti" var; alt çubuk da gizli.
   - Kullanıcının ileri gitmesinin yolu kalmadı, yalnızca "Atla" ve "Geri" vardı. iPad'de ya da Bluetooth klavyeli bir iPhone'da gerçek kullanıcı da bunu yaşardı.
3. **Ekranda klavye var mı, ölçmek.**
   - Önce alt güvenli alanı (safe area) karşılaştırdım.
   - Sonra klavyeyi yok sayan (`ignoresSafeArea(.keyboard)`) bir arka planın çerçevesiyle karşılaştırdım.
   - İkisi de bu görünüm ağacında yazılım klavyesini algılamadı, bu yolu bıraktım.
4. **Bir düğme, iki rol (şimdiki çözüm):**

```swift
// OnboardingView.swift
private var primaryTitle: LocalizedStringKey {
    if isEditingPrice { return "Bitti" }
    return switch stage { … }
}

private func primaryAction() {
    if isEditingPrice {
        isEditingPrice = false     // yalnızca düzenlemeyi bitir
        return
    }
    …
}
```

- **Yazılım klavyesinde:** alt çubuk klavyenin üstünde; tek ve tam genişlikte bir "Bitti" var, üst üste binen ikinci bir düğme yok.
- **Donanım klavyesinde:** çubuk yerinde duruyor ve "Bitti" görünüyor.
- İki durumu da simülatörde denedim.
- "Bitti"ye basınca yıllık birikim kartı güncel değeri gösteriyor (100 ₺ → ₺36.525) ve düğme yeniden "İleri" oluyor.

**Ders:** `@FocusState` "alan düzenleniyor mu?" sorusunu cevaplar, "ekranda klavye var mı?" sorusunu değil. Bu ikisini aynı sanmak 2. denemedeki tuzağı kurdu. Klavyenin durumunu bilmeyi **gerektirmeyen** bir tasarım her klavyede çalışıyor.

- **`return switch`:** `switch` Swift 5.9'dan beri bir ifade (expression). Önünde başka bir satır olunca örtük `return` çalışmıyor; açıkça `return switch …` yazıyoruz.
- **UIKit karşılığı:**
  - Düğmenin başlığını ve hedefini `textFieldDidBeginEditing` / `textFieldDidEndEditing` içinde değiştirmek.
  - Klavyenin gerçekten ekranda olup olmadığını UIKit'te `keyboardWillShowNotification` / `keyboardWillHideNotification` ve klavyenin çerçevesiyle öğrenirsin.

  Burada o bilgiye hiç ihtiyaç bırakmadık.

## P4.4 AX5'te fiyat: `AnyLayout`'un yeni bir kullanımı

**Ne gördük:** en büyük yazı boyutunda "Paket fiyatı" iki satıra sarıldı, fiyat da "₺100,..." diye kesildi. `LabeledContent` etiketi ve alanı yan yana koyuyor; AX5'te ikisine yetecek genişlik yok.

`AnyLayout`'u Faz 10, Bölüm 8.2'de görmüştük. Aynı desen ([SetupSteps.swift:130](Smokeless/Features/Onboarding/SetupSteps.swift:130)):

```swift
let isStacked = dynamicTypeSize.isAccessibilitySize
let layout = isStacked
    ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.twoXS))
    : AnyLayout(HStackLayout(spacing: DS.Space.sm))
return layout {
    Text("Paket fiyatı")
        .accessibilityHidden(true)
    TextField("Paket fiyatı", value: …, format: .currency(…))
        .multilineTextAlignment(isStacked ? .leading : .trailing)
        .focused(isEditingPrice)
}
```

Yeni olan iki ayrıntı:

- **Hizalama da düzene göre değişiyor.** Yan yanayken fiyat sağa yaslı. Alt altayken etiketle aynı hizada, solda.
- **Görünen etiket VoiceOver'dan gizli.**
  - `TextField`'ın başlığı ("Paket fiyatı") zaten alanın erişilebilirlik etiketi.
  - `LabeledContent` bunu kendisi birleştiriyordu.
  - Ayrı bir `Text` koyunca VoiceOver aynı etiketi iki kez okurdu: bir kez metin, bir kez alan olarak.

**Neden `ViewThatFits` değil?** Karar "sığıyor mu?" sorusundan değil, bir ayardan geliyor (`isAccessibilitySize`). Faz 10'daki kural bu durumda `AnyLayout` diyor. Ayrıca `AnyLayout` kimliği koruyor: düzen değişse de alan aynı alan kalıyor.

## P4.5 `textCase` erişilebilirlik etiketini de değiştiriyor

Adım başlığı `Text("Adım 2 / 4").textCase(.uppercase)` ile çiziliyor. Erişilebilirlik ağacında etiketi "ADIM 2 / 4" olarak gördük. Buradan iki şey çıktı:

- `textCase` yalnızca görünüşü değil, `Text`'in erişilebilirlik etiketini de büyük harfe çeviriyor.
- "2 / 4"ü VoiceOver "iki bölü dört" diye okuyabiliyor. Ona açık bir cümle verdik: `.accessibilityLabel("Adım 2, toplam 4")` ([SetupSteps.swift:35](Smokeless/Features/Onboarding/SetupSteps.swift:35)).

Ağaçta bu etiket de büyük harfle görünüyor ("ADIM 1, TOPLAM 4"), çünkü `textCase` environment'tan geliyor ve verdiğimiz etiket de bir `Text`. Okunuşu cihazda VoiceOver'la denemedik.

- **UIKit karşılığı:** `label.text = "ADIM 2 / 4"` ve `label.accessibilityLabel = "Adım 2, toplam 4"`. UIKit'te ikisi baştan ayrı özellikler.

## P4.6 Kendin denemek istersen

- **Xcode'da çalışan uygulama:** Debug Bar'daki Environment Overrides düğmesi Dark ve Dynamic Type'ı uygulamayı kapatmadan değiştiriyor.
- **Reduce Motion:** simülatörde Ayarlar › Erişilebilirlik › Hareket.
- **Accessibility Inspector** (Xcode › Open Developer Tool): simülatördeki uygulamanın erişilebilirlik ağacını gösteriyor; burada okuduğum ağacın aynısı. "Audit" bölümü kesilen metin, küçük dokunma alanı gibi sorunları listeliyor.
- **Temiz kurulum:** kendi simülatöründe değil, ayrı bir simülatörde dene. Uygulamayı silmek verisini de siler.

---

## İstersen düşün (Parça 4, 3 soru)

1. Katmana geçerken [RootView.swift:59](Smokeless/App/RootView.swift:59)'daki `.accessibilityHidden(isShowingOnboarding)` satırını unutsaydık, tanıtımdaki bir VoiceOver kullanıcısı sağa kaydırarak gezinirken nereye varırdı? Bu satırı `.overlay`'in **arkasına** taşısaydık ne olurdu?
2. `markExistingUser`'da `object(forKey:)` yerine yine `bool(forKey:)` kullansaydık, `interruptedOnboarding` testi hangi satırda, neden kırmızı olurdu?
3. Fiyat alanı odaktayken kullanıcı "Bitti" yerine üstteki "Atla"ya basarsa ne olur? Yazdığı fiyat kaydedilir mi? İpucu: [skip()](Smokeless/Features/Onboarding/OnboardingView.swift:183) ve başlık 7.

## 5 dakikalık Canvas görevi (Parça 4)

[SetupSteps.swift](Smokeless/Features/Onboarding/SetupSteps.swift)'i aç, "Alışkanlık" önizlemesini seç.

1. Canvas'ın alt çubuğundaki Dynamic Type ayarını önce en büyük standart boyuta (xxxLarge), sonra AX1'e çek. Fiyat satırı hangisinde alt alta geçiyor?
2. [SetupSteps.swift:130](Smokeless/Features/Onboarding/SetupSteps.swift:130)'daki `priceRow`'da `dynamicTypeSize.isAccessibilitySize` yerine `dynamicTypeSize >= .xxxLarge` yaz. Şimdi hangi boyutta geçiyor?
3. ⌘Z ile geri al.

İpucu: `DynamicTypeSize` `Comparable`; boyutlar küçükten büyüğe sıralı.

## UIKit karşılıkları (Parça 4'te eklenenler)

| SwiftUI | UIKit |
|---|---|
| `.overlay { if … }` + `.transition(.move(edge: .bottom))` | `addChild` + `addSubview` + `UIView.animate` |
| Alttaki ekrana `.accessibilityHidden(true)` | katmana `accessibilityViewIsModal = true` |
| Info.plist `UILaunchScreen` › `UIColorName` | `LaunchScreen.storyboard`'da arka plan rengi |
| `object(forKey:) as? Bool` (üç durumlu bayrak) | aynı Foundation API'si |
| Ana düğmenin başlığı `@FocusState`'e bağlı | `textFieldDidBeginEditing` / `DidEndEditing`'de başlığı değiştirmek |
| Görünen metinden ayrı `.accessibilityLabel` | `accessibilityLabel` özelliği |

---

# Parça 5: Sigara geçmişi ve isli Pofi

## Ne yapıldı, nasıl denendi

- **Kurulumda yeni adım:** "Ne zamandır içiyordun?" Alışkanlık'tan sonra, Fotoğraf'tan önce geliyor; kurulum artık 5 adım.
  - Seçenekler radio kartları: 1 yıl, 5 yıl, 10+ yıl.
  - Seçim değiştikçe üstteki Pofi'nin rengi değişiyor.
  - Aynı değer Ayarlar › Alışkanlığın'da bir seçiciyle (`Picker`) değişiyor.
- **İsli Pofi:** `Pofi(soot:)`. 0 bugünkü pembe Pofi, 1 kömür grisi.
  - Başlangıç isi geçmişe göre: 0,45 / 0,75 / 1.
  - Bırakma anından itibaren 90 günde sıfıra iniyor; ilk haftalarda daha hızlı.
- **Yüzen Pofi butonu:** Bugün'ün sağ üstünde, içeriğin önünde duran yuvarlak buton.
  - İçinde isli Pofi, çevresinde iyileşme halkası.
  - Yeni mesaj varken halka nabız gibi atıyor ve köşede nokta beliriyor.
- **Pencere:** butona basınca ortada kare bir kart açılıyor.
  - İçinde büyük Pofi, mesaj, iyileşme yüzdesi ve kalan gün var.
  - Çarpı, örtüye dokunmak, VoiceOver'da iki parmakla "Z" ve donanım klavyesinde Esc kapatıyor.
- **Mesajlar:** `RecoveryMessage` enum'unda 9 aşama var.
  - Her aşamanın ham değeri (`recovery_message_week_1` gibi) ileride Remote Config anahtarı olacak.
  - Metinler bugün String Catalog'dan geliyor.
- **Testler:** `RecoveryTests.swift`'te 17 test, `OnboardingTests`'te 3 yeni test. 37 suite'te 227 test geçiyor.
  - `RecoveryTests` şunlara bakıyor: eğri, kalan gün, mesaj sınırları, anahtar kuralı, uzaktan metnin önceliği, "yeni" işareti, renkler ve yüz kontrastı.
- **Simülatörde:** "Smokeless Temiz"de temiz kurulumla baştan sona geçtim; Light, Dark ve AX5'te baktım. VoiceOver yerine erişilebilirlik ağacını okudum (Parça 4'teki gibi).

**Bulunan ve düzeltilenler:**
1. Tanıtım açıkken sekmeler ve yüzen buton VoiceOver'a görünüyordu. Sebep pencere modifier'ındaki tek bir satırdı (P5.3).
2. En isli Pofi'de göz ve ağzın gövdeyle kontrastı 3:1'in altındaydı. Test yakaladı; gövde rengi bir ton açıldı.
3. Koyu modda halkanın gri rayı ve isli kol/ayaklar siyah zeminde kayboluyordu.
   - Ray nane rengine (`accentSubtle`) alındı.
   - İsli kenar rengi bir ton açıldı.

**Açık kalanlar:**
- Reduce Motion'da nabzın kalkması simülatörde denenmedi; kodda tek bir koşul.
- Gerçek VoiceOver cihazda denenmedi.
- Mesajların Firebase'den gelmesi Faz 15'te.

## Okuma rotası (Parça 5, ~15 dk)

1. [LungRecovery.swift:58](Smokeless/Core/Recovery/LungRecovery.swift:58): iyileşme eğrisi ve is. Ardından [hasNewMessage](Smokeless/Core/Recovery/LungRecovery.swift:85) ve [showsButton](Smokeless/Core/Recovery/LungRecovery.swift:91).
2. [RecoveryMessage.swift:20](Smokeless/Core/Recovery/RecoveryMessage.swift:20): anahtarlar. Ardından [text(for:)](Smokeless/Core/Recovery/RecoveryMessage.swift:85) ve [@Entry](Smokeless/Core/Recovery/RecoveryMessage.swift:97).
3. [Pofi.swift:437](Smokeless/DesignSystem/Mascot/Pofi.swift:437): `PofiPalette`. Kullanıldığı yer: [Pofi.swift:44](Smokeless/DesignSystem/Mascot/Pofi.swift:44).
4. [Radio.swift:23](Smokeless/DesignSystem/Components/Radio.swift:23): `RadioGroup`. Kurulumdaki kullanımı: [SetupSteps.swift:213](Smokeless/Features/Onboarding/SetupSteps.swift:213).
5. [FloatingPofiButton.swift:119](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:119): nabız.
6. [Dialog.swift:39](Smokeless/DesignSystem/Components/Dialog.swift:39): pencere modifier'ı. Erişilebilirliği: [Dialog.swift:91](Smokeless/DesignSystem/Components/Dialog.swift:91).
7. Bağlantılar:
   - [TodayView.swift:43](Smokeless/Features/Today/TodayView.swift:43): butonun yeri.
   - [RecoveryButton.swift:27](Smokeless/Features/Today/RecoveryButton.swift:27): buton.
   - [RecoveryDialog.swift:100](Smokeless/Features/Today/RecoveryDialog.swift:100): "görüldü" kaydı.
   - [RootView.swift:62](Smokeless/App/RootView.swift:62): pencerenin takıldığı yer.

## P5.1 `Color.mix`: iki rengin arasında bir yer

İsli Pofi ayrı bir çizim değil: şekiller aynı, renkler karışık.
- Her parçanın iki ucu var: pembe Pofi'deki rengi ve onun kömür grisi karşılığı.
- `soot`, rengin bu iki uç arasında nerede durduğunu söylüyor.

```swift
var pink: Color { mixed(P.pink, S.pink) }
// …
private func mixed(_ healthy: Color, _ sooty: Color) -> Color {
    soot == 0 ? healthy : healthy.mix(with: sooty, by: soot)
}
```
([Pofi.swift:448](Smokeless/DesignSystem/Mascot/Pofi.swift:448))

**`mix(with:by:in:)` (iOS 18):** üçüncü parametre karışımın hangi renk uzayında yapılacağı. Varsayılanı `.perceptual`; diğer seçenek `.device`.
- `.device`: bileşenler sRGB'de düz ortalanıyor. Göz parlaklığı eşit adımlarla görmediği için ara renkler çamurlu ve olduğundan koyu çıkıyor.
- `.perceptual`: karışım gözün algısına göre kurulmuş bir uzayda yapılıyor. Yarı yol gerçekten yarı yol görünüyor; pembeden griye geçiş her gün eşit adımlarla ilerliyor.

**`Color` bir değer değil, bir tarif:**
- Asset renkleri, koyu mod ve erişilebilirlik ayarları, renk çözülene (resolve) kadar belli değil.
- `mix`'in sonucu da bir tarif; ekrana çizilirken çözülüyor.
- Bu yüzden testte renkleri `resolve(in:)` ile çözüp bileşenlerini karşılaştırıyoruz.

**Tuzak 1 (testte yaşadık):** soot 1'de `palette.pink == S.pink` false çıktı.
- Karışım algısal uzaya gidip geliyor; kayan noktalı sayılarda binde birlik farklar kalıyor.
- Renkleri `==` ile değil, toleransla karşılaştır: [RecoveryTests.swift:216](SmokelessTests/RecoveryTests.swift:216)'daki `isClose`.

**Tuzak 2:** `Color`'ın `==`'i "aynı tarif mi" diye bakıyor, "aynı görünüyor mu" diye değil.
- soot 0'da `mixed` karışıma hiç girmiyor, pembe rengi olduğu gibi döndürüyor.
- Böylece uygulamanın her yerindeki bugünkü Pofi birebir aynı kalıyor (`healthyPalette` testi). Nefes animasyonunda boşuna karışım hesabı da yapılmıyor.

**Renk geçişi:**
- `PofiPalette` `Equatable`. Pofi'nin gövdesinde `.animation(DS.Motion.smooth, value: palette)` var ([Pofi.swift:64](Smokeless/DesignSystem/Mascot/Pofi.swift:64)).
- Kurulumda seçim değişince yeni palet geliyor; dolgular eski renkten yenisine yumuşakça geçiyor.

**Neden tam siyah değil:**
- Göz ve ağız neredeyse siyah (`ink`). Gövde de siyah olsaydı yüz kaybolurdu.
- [sootyFaceContrast](SmokelessTests/RecoveryTests.swift:197) testi en isli gövdeyle yüz arasında en az 3:1 istiyor. Bu, WCAG'ın metin dışı öğeler için önerdiği oran.

**UIKit:** hazır bir karşılığı yok. `UIColor`'ın `getRed(_:green:blue:alpha:)`'sıyla bileşenleri alıp ara değeri elle hesaplarsın. Bu genelde sRGB'de, yani "cihaz" karışımı olur.

## P5.2 `keyframeAnimator`: bir değerin zaman çizelgesi

Faz 10'da `PhaseAnimator`'ı gördük: birkaç durum (faz) verirsin, SwiftUI aralarında canlandırır. Nabız için istediğimiz başka bir şey: tek bir halkanın ölçeği ve saydamlığı, her birinin kendi zamanlamasıyla.

```swift
.keyframeAnimator(initialValue: Pulse(), repeating: true) { ring, pulse in
    ring
        .scaleEffect(pulse.scale)
        .opacity(pulse.opacity)
} keyframes: { _ in
    KeyframeTrack(\.scale) {
        LinearKeyframe(1.5, duration: 1.4, timingCurve: .easeOut)
        LinearKeyframe(1.5, duration: 1)
    }
    KeyframeTrack(\.opacity) {
        LinearKeyframe(0, duration: 1.4, timingCurve: .easeOut)
        LinearKeyframe(0, duration: 1)
    }
}
```
([FloatingPofiButton.swift:125](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:125))

- **Değer tipi:** `Pulse` iki alanlı bir struct (`scale`, `opacity`). Her `KeyframeTrack` bir alanı key path ile yönetiyor; izler aynı anda (paralel) çalışıyor.
- **Anahtar kare (keyframe) türleri:**
  - `LinearKeyframe`: düz ya da verilen eğriyle.
  - `SpringKeyframe`: yayla.
  - `CubicKeyframe`: yumuşak bir eğriyle.
  - `MoveKeyframe`: anında atlayarak.
  - İkinci `LinearKeyframe(1.5, duration: 1)` aynı değerde durmak demek: nabızlar arasında 1 saniyelik bekleme.
- **Döngü başa sararken:** `repeating: true`'da her turun sonunda değer bir anda `initialValue`'ya dönüyor (ölçek 1, saydamlık 0,7). Bu sıçrama görünmüyor, çünkü:
  - ölçek 1'de halka butonun dairesiyle aynı boyda;
  - ZStack'te dairenin **arkasında**.
- **`content` closure'ı `@Sendable`:** imzası `content: @escaping @Sendable (PlaceholderContentView<Self>, Value) -> some View`. SwiftUI bu closure'ı ana actor'e bağlı olmadan çağırabiliyor.
  - Projede varsayılan izolasyon MainActor. `Pulse` da kendiliğinden MainActor'e bağlı sayılırdı ve alanlarını bu closure'da okumak Swift 6'da hata verirdi.
  - Çözüm: `nonisolated private struct Pulse` ([FloatingPofiButton.swift:145](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:145)).
- **Ne zaman hangisi:**
  - Durumlar arasında gidip gelmek (ör. "dinleniyor → nefes alıyor") → `PhaseAnimator`.
  - Bir değerin zaman içindeki eğrisi, özellikle birden çok özelliğin ayrı zamanlaması → `keyframeAnimator`.
  - Bir olay olunca bir kez oynatmak → `keyframeAnimator(initialValue:trigger:)`. Döngü yok, tetik değişince bir tur.
- **Hareket kuralı (Faz 10):**
  - Nabız yalnızca görülmemiş bir mesaj varken var.
  - Reduce Motion açıkken `PulseRing` hiç oluşturulmuyor; nokta yine görünüyor ([FloatingPofiButton.swift:56](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:56)).
- **UIKit:** `CAKeyframeAnimation` (`values`, `keyTimes`, `timingFunctions`). İki özelliği birlikte oynatmak için `CAAnimationGroup`, sonsuz döngü için `repeatCount = .infinity`.

## P5.3 Kendi modal pencerem: katman + erişilebilirlik

İstenen: ekranın ortasında, çarpıyla kapanan kare bir pencere. Sistemin sunduklarından hiçbiri uymuyor:
- `.sheet` alttan geliyor, genişliği dolduruyor, ortalanamıyor.
- `.alert`'e büyük bir Pofi konamıyor.
- `.fullScreenCover` her şeyi örtüyor; arkadaki ekran görünmüyor.

Parça 4'te tanıtım için seçtiğimiz desen (P4.1, katman) burada yeniden kullanılabilir bir modifier oldu. API'si bilerek `.sheet(isPresented:content:)` ile aynı biçimde:

```swift
.modalDialog(isPresented: $router.isShowingRecovery) {
    RecoveryDialog()
}
```
([RootView.swift:62](Smokeless/App/RootView.swift:62))

İçi:

```swift
content
    .accessibilityHidden(true, isEnabled: isPresented)
    .overlay {
        ZStack {
            if isPresented {
                Color.bgScrim
                    .ignoresSafeArea()
                    .contentShape(.rect)
                    .onTapGesture { isPresented = false }
                    .accessibilityHidden(true)
                    .transition(.opacity)

                DialogCard(onClose: { isPresented = false }, content: dialogContent)
                    .padding(DS.Space.xl)
                    .transition(.dialog)
            }
        }
    }
```
([Dialog.swift:39](Smokeless/DesignSystem/Components/Dialog.swift:39))

Sistem sunumunun kendiliğinden yaptıklarını burada biz yapıyoruz:

| Sistem sunumunda kendiliğinden | Bizde |
|---|---|
| Arkadaki ekran VoiceOver'dan gizli | `.accessibilityHidden(true, isEnabled: isPresented)` |
| VoiceOver odağı pencereden çıkmıyor | karta `.accessibilityAddTraits(.isModal)` |
| İki parmakla "Z" kapatıyor | `.accessibilityAction(.escape, onClose)` |
| Donanım klavyesinde Esc kapatıyor | çarpıya `.keyboardShortcut(.cancelAction)` |
| Açılınca odak yeni içeriğe geçiyor | `AccessibilityNotification.ScreenChanged().post()` |
| Arka plan kararıyor, dışına dokununca kapanıyor | örtü (`bgScrim`) + `.onTapGesture` |
| Uzun içerik kayıyor | `ViewThatFits` + ScrollView (başlık 8) |

- `AccessibilityNotification`, `Accessibility` framework'ünde. SwiftUI onu dışa vermiyor (re-export); dosyanın başında `import Accessibility` gerekiyor.
- **Durum nerede:** `AppRouter.isShowingRecovery`.
  - Butonu Bugün açıyor ama pencere `RootView`'da; böylece örtü sekme çubuğunun da üstüne çıkıyor.
  - Bir bildirim ya da derin bağlantı uygulamayı başka bir ekrana götürürken `open(_:)` pencereyi kapatıyor.

**Bulunan hata: `false`, "hiçbir şey yapma" demek değil.**

İlk hâli `.accessibilityHidden(isPresented)` idi; pencere kapalıyken bu `.accessibilityHidden(false)` demek. `RootView`'da sıra şöyle:

```swift
TabView { … }
    .accessibilityHidden(isShowingOnboarding)   // içte: tanıtım açıkken true
    .modalDialog(isPresented: …) { … }          // dışta: kapalıyken false yazıyordu
    .overlay { if isShowingOnboarding { … } }
```

- Dıştaki `false` içteki `true`'yu ezdi. Tanıtım açıkken sekmeler ve yüzen buton erişilebilirlik ağacına geri geldi.
- Nasıl fark ettik: simülatör aracı "Atla"ya dokunmak isteyince dokunuşun yüzen butona gideceğini söyledi. Ağacı okuyunca sekme çubuğu da oradaydı.
- Çözüm iOS 18'de gelen `accessibilityHidden(_:isEnabled:)`: `isEnabled` false iken modifier hiçbir şey yazmıyor, içteki karar korunuyor.
- **Genel ders:** koşullu bir modifier yazarken "kapalı" hâlin bir değer mi yazdığına, yoksa hiçbir şey mi yazmadığına bak. `isEnabled:` alan bir sürüm varsa onu kullan.

**Küçük bir yan etki:** pencere kapanırken örtü kısa bir süre daha ekranda kalıyor ve dokunuşu yakalıyor.
- Çarpıdan hemen sonra bir sekmeye basarsan o dokunuş boşa gidiyor.
- Sistem sayfaları (sheet) da kapanırken benzer davranıyor; şimdilik böyle bıraktık.

**UIKit:**
- `modalPresentationStyle = .overFullScreen` ve `.crossDissolve` ile sunulan bir view controller.
- Karta `accessibilityViewIsModal = true`.
- `accessibilityPerformEscape()`'i override etmek.
- `UIAccessibility.post(notification: .screenChanged, argument: card)`.

## P5.4 `@Entry`: kendi environment değerin

Mesajlar ileride Firebase Remote Config'den güncellenecek. Pencere metni nereden alacak?

```swift
extension EnvironmentValues {
    @Entry var recoveryMessages = RecoveryMessageCatalog()
}
```
([RecoveryMessage.swift:97](Smokeless/Core/Recovery/RecoveryMessage.swift:97))

Okuyan taraf:

```swift
@Environment(\.recoveryMessages) private var messages
// …
Text(messages.text(for: recovery.message(at: now)))
```
([RecoveryDialog.swift:45](Smokeless/Features/Today/RecoveryDialog.swift:45))

**`@Entry`'den önce** her değer için iki şey yazılırdı:
- bir `EnvironmentKey` tipi (`static let defaultValue`);
- `EnvironmentValues`'a `get`/`set` yazan hesaplanan bir özellik.

`@Entry` makrosu (Xcode 16) bunların ikisini de üretiyor.

**Neden environment, neden `static let shared` değil:**
- Faz 15'te `RootView`, Remote Config'den gelen kataloğu tek satırla verecek: `.environment(\.recoveryMessages, catalog)`. Pencere hiç değişmeyecek.
- Değer değişince onu okuyan view'lar yeniden çiziliyor. Singleton'da bunu ayrıca kurman gerekirdi.
- Önizlemede ya da testte sahte metin vermek kolay: `.environment(\.recoveryMessages, RecoveryMessageCatalog(overrides: [...]))`.

**Anahtar tasarımı (Firebase'e hazırlık):**
- Enum'un ham değeri, Remote Config parametre adı: `recovery_message_week_1`.
  - [messageKeys](SmokelessTests/RecoveryTests.swift:106) testi hepsinin benzersiz olduğuna ve parametre adı kuralına (`^[a-z_][a-z0-9_]*$`) uyduğuna bakıyor.
- Yerel metin her zaman var (String Catalog).
  - Uzaktan gelen metin boşsa ya da yalnızca boşluksa yok sayılıyor ([catalog](SmokelessTests/RecoveryTests.swift:137) testi).
  - İnternet yokken de mesaj çıkıyor.
- Hangi mesajın görüneceğine uygulama karar veriyor (`RecoveryMessage.current(elapsed:)`); Firebase yalnızca metni değiştiriyor.
  - Metni değiştirmek güncelleme istemiyor.
  - Yeni bir aşama eklemek uygulama güncellemesi istiyor.

**UIKit:** en yakın karşılık iOS 17'nin özel trait'leri (`UITraitDefinition`). Ya da değeri init ile içeri verirsin (dependency injection).

## P5.5 `Binding` alan generic bileşen: `RadioGroup`

iOS'ta radio düğmesi yok (`.radioGroup` Picker stili yalnızca macOS'ta). Tasarım sistemine kendimiz ekledik:

```swift
struct RadioGroup<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> LocalizedStringResource
    // …
    init(_ options: [Option], selection: Binding<Option>, /* … */) {
        self.options = options
        self._selection = selection
        // …
    }
}
```
([Radio.swift:23](Smokeless/DesignSystem/Components/Radio.swift:23))

Kullanımı:

```swift
RadioGroup(SmokingHistory.allCases, selection: $history) { $0.title }
```
([SetupSteps.swift:213](Smokeless/Features/Onboarding/SetupSteps.swift:213))

- **Neden generic:** tasarım sistemi `SmokingHistory`'yi bilmiyor; herhangi bir `Hashable` seçenek listesiyle çalışıyor. `Hashable` iki iş görüyor:
  - `ForEach(options, id: \.self)` için kimlik;
  - `selection == option` karşılaştırması.
- **Neden closure (`title:`):** seçeneklerin bir protokole (ör. `RadioOption`) uymasını istemiyoruz; başlığı çağıran veriyor. `SmokingHistory` olduğu gibi kalıyor; aynı bileşen yarın `String` ya da `Int` seçeneklerle de çalışır.
- **`self._selection = selection`:** `@Binding` bir property wrapper; alt çizgili ad wrapper'ın kendisi (`Binding<Option>`).
  - `self.selection = …` yazsaydın Binding'i değil, içindeki **değeri** atamaya çalışırdın.
  - Üstelik init'te henüz kurulmamış bir Binding'e yazmış olurdun.
- **Haptic grupta:** `.sensoryFeedback(.radioSelection, trigger: selection)` her düğmede değil, grupta. Tetik seçimin kendisi; aynı seçeneğe yeniden dokunmak değeri değiştirmiyor, titreşim de olmuyor.
- **Erişilebilirlik:** her kart bir `Button`; seçili olan `.isSelected` trait'i taşıyor. Ağaçta `Button (Selected) "10+ yıl"` olarak göründü.
- **Ayarlar'da neden radio değil:** `Form` içinde platformun alışkanlığı satır ve menü (`Picker`). Radio kartları kurulum adımının asıl içeriği olduğu için orada.
- **UIKit:** `UIButton`'lardan bir `UIStackView`. Seçili olanda `isSelected = true` ve `accessibilityTraits.insert(.selected)`; seçim değişince `UISelectionFeedbackGenerator().selectionChanged()`.

## P5.6 Küçükler

- **"Görüldü"yü Bool değil anahtar olarak saklamak:** `@AppStorage(StorageKey.recoveryMessageSeen)` en son açılan mesajın anahtarını tutuyor.
  - `hasNewMessage` şunu soruyor: şu anki mesajın anahtarı görülenden farklı mı?
  - Aşama değişince (ör. 7. gün) anahtar da değişiyor ve nokta kendiliğinden geri geliyor. Zamanlayıcı ya da bildirim gerekmiyor.
- **Eğri `1 − (1 − t)²`:** başta hızlı, sonda yavaş (ease-out). İlk ayın sonunda %55, ikinci ayın sonunda %88.
  - Bırakmanın en zor dönemi ilk haftalar; Pofi'nin orada hızlı toparlanması motive ediyor.
  - Bu tıbbi bir model değil, bir motivasyon eğrisi.
- **Butonun yeri:** toolbar'da değil; `NavigationStack`'in üstünde `.overlay(alignment: .topTrailing)` ([TodayView.swift:43](Smokeless/Features/Today/TodayView.swift:43)).
  - Toolbar öğeleri 44 pt'ye sıkışıyor; yüzen gölge ve nabız halkası oraya sığmıyor.
  - Alt ekrana geçince (`todayPath` boş değilken) buton kalkıyor.
- **`TimelineView(.everyMinute)`:** iyileşme birkaç saniyede fark edilir biçimde değişmiyor. Sayaç kartı gibi saniyede bir yenilemek gereksiz.

## İstersen düşün (Parça 5, 3 soru)

1. `PulseRing`'i ZStack'te dairenin **önüne** koysaydık, her turun başında ne görürdün? Neden?
2. `markSeen` pencere açılınca ([RecoveryDialog.swift:100](Smokeless/Features/Today/RecoveryDialog.swift:100)) değil de çarpıya basınca çağrılsaydı, pencereyi örtüye dokunarak kapatan kullanıcıda nokta ne olurdu?
3. Faz 15'te Remote Config `recovery_message_week_1` için yeni bir metin gönderdi, kullanıcı ise o sırada 3. gününde. Pencerede hangi metni görür? Hangi iki testi okuyarak emin olabilirsin?

## 5–10 dakikalık Canvas görevi (Parça 5)

[Pofi.swift](Smokeless/DesignSystem/Mascot/Pofi.swift)'i aç, "Pofi — isli" önizlemesini seç.

1. Kaydırıcıyı 0,5 civarına getir; gövdenin rengini aklında tut.
2. `mixed` içindeki `healthy.mix(with: sooty, by: soot)` satırını `healthy.mix(with: sooty, by: soot, in: .device)` yap. Aynı noktada gövde nasıl görünüyor: daha koyu mu, daha çamurlu mu?
3. ⌘Z ile geri al.
4. Bonus: [FloatingPofiButton.swift](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift)'ta ilk `LinearKeyframe(1.5, duration: 1.4, timingCurve: .easeOut)` satırını `SpringKeyframe(1.5, duration: 1.4)` yap ve önizlemede nabzı izle. Sonra ⌘Z.

## UIKit karşılıkları (Parça 5'te eklenenler)

| SwiftUI | UIKit |
|---|---|
| `Color.mix(with:by:in:)` | `UIColor` bileşenleriyle elle ara değer |
| `keyframeAnimator` + `KeyframeTrack` | `CAKeyframeAnimation` + `CAAnimationGroup`, `repeatCount = .infinity` |
| `modalDialog` (katman + örtü) | `.overFullScreen` + `.crossDissolve` ile sunulan view controller |
| `.accessibilityAddTraits(.isModal)` | `accessibilityViewIsModal = true` |
| `.accessibilityAction(.escape)` | `accessibilityPerformEscape()` |
| `AccessibilityNotification.ScreenChanged().post()` | `UIAccessibility.post(notification: .screenChanged, argument:)` |
| `.keyboardShortcut(.cancelAction)` | `UIKeyCommand(input: UIKeyCommand.inputEscape, …)` |
| `.accessibilityHidden(_:isEnabled:)` | `accessibilityElementsHidden` (koşulu kendin yönetirsin) |
| `@Entry` | `UITraitDefinition` (iOS 17) ya da init ile enjeksiyon |
| `RadioGroup` | `UIButton`'lar + `isSelected` + `UISelectionFeedbackGenerator` |

---

# Parça 6: Kilometre taşlarıyla iyileşen Pofi

## Ne yapıldı, nasıl denendi

- **"3 ay" kalktı:** Pofi artık her kilometre taşında (20 dk, 8 saat, … 10 yıl; 11 taş) bir adım açılıyor. İlerleme = geçilen taş / 11; son taşta pembe.
- **Taş başına bir mesaj:** `RecoveryMessage` 12 case (`start` + 11 taş). Her case hangi taşa ait olduğunu `milestoneID` ile söylüyor. Anahtarlar yine Remote Config'e hazır (`recovery_message_day_1`).
- **Kart kendiliğinden açılıyor:** yeni bir taş geçildiyse ve görülmediyse, kullanıcı Bugün'ün kökündeyken 0,7 sn sonra.
- **İlk açılış:** buton aralıklarla büyüyüp sallanıyor, yanında "Bana dokun!" balonu. İlk tanışma her zaman kullanıcının dokunuşuyla.
- **Bildirim:** metne "Pofi biraz daha iyileşti, rengine bir bak!" eklendi. Dokununca yeni `smokeless://recovery` bağlantısı kartı açıyor.
- **Pencere:** başlığın üstünde geçilen taş ("48 SAAT SİGARASIZ"), altta sıradaki taş.
- **Testler:** `RecoveryTests` yeniden yazıldı; router ve bildirim metni için birer test. 37 suite'te 230 test geçiyor.
- **Simülatörde** ("Smokeless Temiz", temiz kurulum): ilk açılışta balon ve zıplama; dokununca başlangıç mesajı. Bırakma tarihini Ayarlar'dan iki gün geri alıp Bugün'e dönünce kart kendiliğinden açıldı; kapatınca bir daha açılmadı. `simctl openurl smokeless://recovery` kartı açtı. Dark'ta okunuyor.

**Açık kalanlar:** gerçek bildirime dokunma (izin verilmedi; aynı yol `openurl` ile denendi), Reduce Motion'da balon, uygulama açıkken yeni taşa geçişi bekleyerek deneme.

## Okuma rotası (Parça 6, ~10 dk)

1. [LungRecovery.swift:59](Smokeless/Core/Recovery/LungRecovery.swift:59): `reachedCount`; ardından [soot](Smokeless/Core/Recovery/LungRecovery.swift:82) ve [opensAutomatically](Smokeless/Core/Recovery/LungRecovery.swift:110).
2. [RecoveryMessage.swift:39](Smokeless/Core/Recovery/RecoveryMessage.swift:39): `milestoneID`; ardından [current(milestoneID:)](Smokeless/Core/Recovery/RecoveryMessage.swift:86).
3. [RecoveryButton.swift:49](Smokeless/Features/Today/RecoveryButton.swift:49): `.task(id:)` tetiği; ardından [wantsAutoOpen](Smokeless/Features/Today/RecoveryButton.swift:68) ve [openIfNeeded](Smokeless/Features/Today/RecoveryButton.swift:78).
4. [FloatingPofiButton.swift:29](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:29): `Attention`; ardından [IntroWiggle](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:170) ve [CalloutNudge](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift:203).
5. [AppRouter.swift:139](Smokeless/Core/Navigation/AppRouter.swift:139): `.recovery` bağlantısı; bildirim tarafı [NotificationPlan.swift:88](Smokeless/Core/Notifications/NotificationPlan.swift:88).
6. [RecoveryDialog.swift:41](Smokeless/Features/Today/RecoveryDialog.swift:41): taş etiketi.

## P6.1 `.task(id:)` bir koşulun tetiği olarak

Faz 10'da `task(id: points.isEmpty)` ile "veri gelince bir kez çalış"ı gördük. Burada aynı araçla bir soruya cevap veriyoruz: **pencere şimdi kendiliğinden açılmalı mı?**

```swift
.task(id: wantsAutoOpen(recovery, now: context.date)) {
    await openIfNeeded(recovery)
}
```

- **id bir `Bool`:** `wantsAutoOpen` beş şartı birleştiriyor: yeni taş, tanıtım bitti, Bugün sekmesi, istek sayfası kapalı, pencere kapalı. Bunlardan biri değişince id değişiyor, eski görev **iptal ediliyor**, yenisi başlıyor.
- **Görev her başladığında yeniden soruyor:** id `false`'a döndüğünde de görev başlıyor ama ilk `guard`'da çıkıyor. Yani id "ne zaman yeniden düşün"ü, gövde ise "ne yap"ı söylüyor.
- **Bekle, sonra yeniden sor:**
  ```swift
  try? await Task.sleep(for: .milliseconds(700))
  guard !Task.isCancelled, wantsAutoOpen(recovery, now: .now) else { return }
  ```
  - İptal edilen bir görevde `Task.sleep` beklemeden `CancellationError` fırlatıyor. `try?` hatayı yutuyor, kod bir sonraki satıra geçiyor. Bu yüzden `Task.isCancelled`'a bakmak şart; bakmasaydık iptal edilmiş görev de pencereyi açardı.
  - 700 ms içinde kullanıcı başka sekmeye geçerse id değişir, görev iptal olur, pencere açılmaz. Böylece kısa süreli dalgalanmaları süzen bir "debounce" elde ediyoruz.
- **Neden `onChange` değil:** `onChange` senkron; içinde beklemek için elle `Task` açıp onu saklamak ve iptal etmek gerekirdi. `.task(id:)` bunu kendisi yapıyor, view ekrandan kalkınca da görevi iptal ediyor.
- **Neden bir sayaç değil:** taş, uygulama kapalıyken de geçilebilir. Ayrı bir "taş geçti" olayı dinlemek yerine durumu her dakika (`TimelineView(.everyMinute)`) baştan hesaplıyoruz; açılışta da, uygulama açıkken de aynı kod.
- **UIKit:** `viewDidAppear`'da ve her durum değişikliğinde bir `DispatchWorkItem` kurup eskisini `cancel()` etmek; ya da Combine'da `debounce` ile birleştirilmiş yayıncılar.

## P6.2 İki `Bool` yerine üç durumlu bir enum

Butonun önce bir `hasNews: Bool`'u vardı. İlk açılış eklenince akla gelen ilk şey ikinci bir `Bool` (`isIntro`). İki `Bool` dört kombinasyon demek, oysa üç anlamlı durum var. "isIntro ama hasNews değil" ne demek? Bu cevabı olmayan bir soru.

```swift
enum Attention: Equatable, Sendable {
    case none, news, intro
}
```

- Olmayan durum yazılamıyor; derleyici `switch`'te üçünü de istiyor.
- Kural çağıranda kalıyor ([RecoveryButton.swift:61](Smokeless/Features/Today/RecoveryButton.swift:61)): `intro`, `news`'ün önüne geçiyor. Buton yalnızca gösteriyor.
- `Equatable`: `.animation(DS.Motion.snappy, value: attention)` için. Durum değişince balonun girişi ve çıkışı canlanıyor.
- **Ne zaman Bool yeter:** gerçekten iki durum varsa (açık/kapalı). Durum üçe çıktığı an enum'a geç.

## P6.3 Aynı ritimde birden çok `keyframeAnimator`

P5.2'de tek bir nabız vardı. Şimdi aynı anda iki şey oynuyor: buton (büyüme + sallanma) ve balon (butona doğru dürtme).

- **İzlerin toplam süresi eşit:** `IntroWiggle`'ın ölçek izi 0,25 + 0,45 + 1,9 = 2,6 sn, açı izi de toplamda 2,6 sn. `repeating: true`'da döngünün uzunluğu **en uzun iz**. Kısa iz bittiğinde son değerinde bekler; toplamlar farklı olsaydı iki hareket her turda birbirinden kayardı.
- **İki ayrı animatör, aynı süre:** `CalloutNudge` da 2,6 sn (0,8 sn dürtme + 1,8 sn bekleme). İkisi aynı anda başladığı için balon, buton sallanırken dürtüyor. Ortak bir saat yok; aynı süre yeterli.
- **Hangi kare türü:**
  - Büyüme `SpringKeyframe(…, spring: .bouncy)`: hedefi biraz aşıp geri geliyor, "zıplama" hissi buradan.
  - Sallanma `CubicKeyframe`: −12° → 12° → −8° → 5° → 0°. Hızlı ve yumuşak geçişler, genliği azalan bir titreşim.
  - Bekleme `LinearKeyframe(aynı değer, duration:)`.
- **Tek değerli kısa yazım:** `CalloutNudge`'da değer bir `Double`; `KeyframeTrack` yazmadan kareler doğrudan `keyframes:` closure'ına yazılabiliyor.
- **Hareket kuralı:** Faz 10'da "ekranda tek yıldız, hareket anlam taşır" demiştik. `intro` bilinçli bir istisna: kullanıcının ilk iş buna dokunması isteniyor. İlk dokunuşta hareket tamamen bitiyor. Reduce Motion'da hiç başlamıyor; balon ve nokta duruyor.

## P6.4 Küçükler

- **`count(where:)`:** `HealthMilestone.all.count { $0.after <= elapsed }` ([LungRecovery.swift:61](Smokeless/Core/Recovery/LungRecovery.swift:61)). `filter { … }.count`'un ara dizi kurmayan hâli (Swift 6).
- **Taşa bağlamak testi de kolaylaştırdı:** eskiden eğri `1 − (1 − t)²` idi ve test ondalık toleranslarla bakıyordu. Şimdi her taşın tam anında "bir saniye önce n, tam anında n+1" diye kesin bakılabiliyor ([RecoveryTests.swift](SmokelessTests/RecoveryTests.swift)).
- **Durumu açan bağlantı:** `open(.recovery)` önce `isShowingRecovery = false`, sonra `true` yazıyor. İkisi aynı senkron fonksiyonda, yani aynı güncellemede. SwiftUI yalnızca son değeri görüyor; pencere kapanıp açılarak titremiyor.
- **`textCase(.uppercase)` ve Türkçe:** "48 saat sigarasız" → "48 SAAT SİGARASIZ". Büyütme ortamın diline göre yapılıyor; "i" → "İ" doğru çıkıyor. Elle `.uppercased()` yazsaydın dil vermediğin için "SIGARASIZ" çıkabilirdi.
- **`Text` içinde `Text`:** `Text("\(Text(latest.title)) sigarasız")`. `title` bir `LocalizedStringResource`; önce kendi başına yerelleşiyor, sonra cümleye giriyor. Katalogda tek bir "%@ sigarasız" kaydı oluşuyor.

## İstersen düşün (Parça 6, 3 soru)

1. `openIfNeeded`'daki `!Task.isCancelled` kontrolünü silsen, 700 ms içinde Günlük sekmesine geçen kullanıcı ne görür?
2. Kullanıcı uygulamayı 3 hafta açmadı. Açtığında kaç kez pencere açılır, hangi mesajla? Hangi test bunu söylüyor?
3. `IntroWiggle`'ın açı izindeki son `LinearKeyframe(0, duration: 1.91)`'i `1.5` yapsan, birkaç tur sonra balonun dürtmesiyle butonun sallanması arasında ne olur?

## 5 dakikalık Canvas görevi (Parça 6)

[FloatingPofiButton.swift](Smokeless/DesignSystem/Mascot/FloatingPofiButton.swift)'ı aç, "Yüzen Pofi butonu" önizlemesini seç.

1. Üstteki (`intro`) butonu birkaç tur izle.
2. `IntroWiggle`'daki ilk `SpringKeyframe(1.15, duration: 0.25, spring: .bouncy)`'yi `CubicKeyframe(1.15, duration: 0.25)` yap. Zıplama hissi ne oldu?
3. ⌘Z ile geri al. Bonus: `CalloutNudge`'daki `4`'leri `10` yap ve balonun daireye çarpıp çarpmadığına bak. Sonra ⌘Z.

## UIKit karşılıkları (Parça 6'da eklenenler)

| SwiftUI | UIKit |
|---|---|
| `.task(id:)` + `Task.sleep` + `Task.isCancelled` | `DispatchWorkItem` + `asyncAfter` + `cancel()`; ya da Combine `debounce` |
| Üç durumlu `enum Attention` | aynı Swift enum'u; `UIButton`'da `configurationUpdateHandler` |
| Eşit süreli `keyframeAnimator`'lar | Aynı `duration`'lı iki `CAKeyframeAnimation`, aynı `beginTime` |
| `SpringKeyframe` | `CASpringAnimation` |
| `textCase(.uppercase)` | `uppercased(with: Locale.current)` |
