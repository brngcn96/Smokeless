# Faz 10 Konu Anlatımı: Tasarım sistemi ve görsel yenileme

Bu belge, Faz 10'un on parçasında verdiğim konu anlatımlarının **tamamını** tek parça hâlinde topluyor. Hiçbir bölüm kısaltılmadı:
- **Bölüm 1–8:** parçaların sonunda verdiğim derslerin kendisi.
- **Bölüm 9:** PLAN.md'deki Faz 10 konu listesinde olup derslerde ayrıca işlenmemiş başlıklar. Yeni yazıldı, öyle işaretli.
- **Bölüm 10:** UIKit karşılıklarının toplu tablosu.

Kod o günden bu yana değişti (özellikle Parça 10'daki Dynamic Type düzeltmeleri). Bu yüzden:
- Bütün satır bağlantıları kodun **bugünkü** hâline göre yeniden hesaplandı.
- Sonradan değişen yerlere **"Güncel not"** eklendi.
- Parça 10 dersindeki bir yanlış düzeltildi (Bölüm 8, başlık 6).

---

## Nasıl çalışıyoruz (kararlaştırdığımız düzen)

Kopyala-yapıştır öğretmiyor, çünkü kodu taşırken göz okumuyor. Bu yüzden Parça 3'ten itibaren şu düzene geçtik:

- **Kodu ben doğrudan projeye yazarım.** Derler, testleri koşar, simülatörde bakarım. Sen bir şey yapıştırmazsın.
- **Sen okursun.** Her parçanın sonunda bir okuma rotası var: tıklanabilir satırlar, her birinde "burada şuna bak" notu. Asıl öğrenme, okurken "neden böyle?" diye sormakta.
- **Kavram dersi.** O parçada ilk kez geçen SwiftUI kavramları, bizim kodumuz üzerinden, UIKit karşılığı ve tuzaklarıyla. Anlatılanı tekrar etmem.
- **İsteğe bağlı pekiştirme:** 3 soru ve 5–10 dakikalık küçük bir görev. Cevaplarsan düzeltirim. Elle yazmanın faydası, düşünerek yapılan küçük değişiklikte; 200 satır yapıştırmakta değil.
- **Canvas'ı laboratuvar gibi kullan.** `#Preview`'da bir sayıyı değiştirip sonucu görmek, bir sayfa anlatımdan hızlı öğretir.

---

## İçindekiler

1. **Parça 1–3: Token'lar, hareket, temel bileşenler.** `some View`, `@ViewBuilder`, generic view, ViewModifier, ButtonStyle, Environment, `@State` ve kimlik, animasyon, çizim ve yerleşim, erişilebilirlik, Swift 6 izolasyonu.
2. **Parça 4: Pofi.** `PhaseAnimator`, `Shape` ve `path(in:)`, `animatableData`, `mask` ve `scaleEffect(anchor:)`, asset catalog'da vektör, associated value'lu enum, saf kural.
3. **Parça 5: Bugün ekranı.** Aptal kart / akıllı ekran, generic `@ViewBuilder` özelliği, `ViewThatFits` ve `minimumScaleFactor`, taşan süs, `if case let`, tek satırlık `@Query`, 0'dan sayma, skeleton.
4. **Parça 6: "İstek geldi" akışı ve Günlük.** `Layout` protokolü, enum ile adım akışı, `@ToolbarContentBuilder`, `.task` içinde döngü, koşullu haptic, bölümlü `List`, yuvarlama.
5. **Parça 7: İstatistik, Hava kalitesi, Ayarlar.** `chartXSelection`, grafik detayları, `scrollTransition`, `symbolEffect`, Form'u boyamak.
6. **Parça 8: Kutlama kartı.** `@AppStorage` + `RawRepresentable`, durumdan türeyen görünüm, olaydan sonra bir kez, parça parça animasyon, `ShareLink` ve `Text` içinde `Text`.
7. **Parça 9: Uygulama ikonu.** `ImageRenderer`, koşullu test, ikonun üç yüzü.
8. **Parça 10: Doğrulama.** `ViewThatFits` (ikinci tur), `AnyLayout`, `dynamicTypeSize`, büyümeyi sınırlamak, `Layout`'ta yeniden ölçme, dekoratif görsel, Reduce Motion'ı merkezde tutmak.
9. **Tamamlayıcı (yeni).** Asset Catalog renkleri ve `ColorResource`, Rounded tipografi ve `@ScaledMetric`'i init'te kurmak, gölge token'ı, yay animasyonları, özel `Transition`, zoom geçişi, `ContentUnavailableView`.
10. **UIKit karşılıkları tablosu.**

---
---

# Bölüm 1: Parça 1–3 üzerinden SwiftUI

**Bu parçalarda ne yapıldı:**
- **Parça 1 (Token'lar):**
  - Figma'daki 49 semantic renk Light/Dark değerleriyle Asset Catalog'a girdi.
  - `DS` ölçüleri (`Space`, `Radius`, `Layout`), Rounded tipografi ve gölge seviyeleri eklendi.
- **Parça 2 (Hareket, haptic, skeleton):**
  - `DS.Motion`, Reduce Motion'a duyarlı `MotionEffect` ve `.rise` / `.pop` geçişleri.
  - Nefes fazları, basma tepkisi, ortak haptic dili, skeleton ve şiddet rengi.
- **Parça 3 (Temel bileşenler):**
  - Ton sistemi, butonlar, IconTile, Badge, Chip, ilerleme çubuğu ve halkası, StatCard, Banner, EmptyState.
  - Yeni kart yüzeyi ve "İstek geldi" butonu.

## 1. View bir tarif, `some View` bir maske

```swift
// IconTile.swift
var body: some View {
    Image(systemName: systemImage)
        .font(.system(size: size.symbolSize))
        .foregroundStyle(tone.default)
        .frame(width: size.side, height: size.side)
        .background(tone.subtle, in: .rect(cornerRadius: size.cornerRadius))
        .accessibilityHidden(true)
}
```

Her modifier, öncekini saran yeni bir tip üretir: `ModifiedContent<ModifiedContent<Image, …>, …>`. Bu tipin tam adı uzun. `some View` şu demek: "gerçek tipi derleyici biliyor, ben yazmak zorunda değilim" (opaque type).

- **`AnyView`'den farkı:** tip silinmez. SwiftUI ağacın şeklini derlerken bilir ve neyin değiştiğini ucuza karşılaştırır.
- **UIKit karşılığı:** `UIImageView` bellekte yaşayan bir nesnedir, sen onu değiştirirsin. `IconTile` ise bir struct: üst view'ın `body`'si her çalıştığında yeniden üretilir ve bu ucuzdur. Ekrandaki asıl şeyi SwiftUI kendi tuttuğu ağaçta saklar.
- **Sıra önemli:** önce `.frame`, sonra `.background` yazınca zemin 36×36'lık kutuyu boyar. Tersini yapsan zemin yalnızca ikon kadar olurdu.

## 2. `@ViewBuilder`: süslü parantezin içindeki derleyici

`@ViewBuilder` bir **result builder**. Süslü parantez içine alt alta yazdığın satırları tek bir değere çeviren bir derleyici dönüşümü. `body` zaten gizlice `@ViewBuilder`; `VStack { … }` de init'inde bunu kullanıyor. Derleyicinin yaptığı (SDK'daki `ViewBuilder`'dan doğruladım):

| Yazdığın | Derleyicinin çağırdığı | Çıkan tip |
|---|---|---|
| `A()` `B()` alt alta | `buildBlock(A(), B())` | `TupleView<(A, B)>` |
| `if koşul { A() }` | `buildIf` | `A?` (false iken `nil`, hiçbir şey çizilmez) |
| `if … { A() } else { B() }` | `buildEither` | `_ConditionalContent<A, B>` |
| `if #available(iOS 26, *) { A() } else { B() }` | `buildLimitedAvailability` + `buildEither` | `_ConditionalContent<AnyView, B>` |

Bizim kodda beş kullanım var, her biri ayrı bir sebeple:

**a) Closure property.** [LightDarkPreview.swift:14](Smokeless/DesignSystem/Components/LightDarkPreview.swift:14):
```swift
@ViewBuilder var content: () -> Content
```
Çağıran parantez içine birden çok view yazabilsin diye. `panel(.light)` ve `panel(.dark)` bu closure'ı iki kez çağırıyor; aynı içerikten iki ayrı kopya çıkıyor.

**b) Modifier closure'ında `if`.** [CravingButton.swift:33](Smokeless/DesignSystem/CravingButton.swift:33):
```swift
.background {
    if showsBackground {
        Capsule().fill(.regularMaterial).elevation(.floating)
    }
}
```
`.background`'un closure'ı da bir ViewBuilder. `showsBackground` false iken sonuç `nil`. ViewBuilder olmasaydı `showsBackground ? Capsule() : nil` gibi tip cambazlığı gerekirdi.

**c) İki dal, iki farklı tip.** [CardSurface.swift:21](Smokeless/DesignSystem/CardSurface.swift:21):
```swift
if #available(iOS 26.0, *) {
    content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
} else {
    content.background { RoundedRectangle(…).fill(.bgGroupedSecondary).elevation(.card) }
}
```
`ViewModifier.body` ViewBuilder olduğu için iki dal farklı tip döndürebiliyor. iOS 26 dalı `AnyView`'e sarılıyor, çünkü eski sistemde o dalın tipi yok. Küçük bir maliyet; standart yol bu.

**d) Init parametresi: closure al, değeri sakla.** [EmptyState.swift:43](Smokeless/DesignSystem/Components/EmptyState.swift:43):
```swift
init(…, @ViewBuilder actions: () -> Actions) {
    self.actions = actions()      // closure burada bir kez çağrılıyor
}
let actions: Actions               // saklanan şey closure değil, view
```
Apple'ın `VStack`'i de içeriğini init'te böyle kurar. Closure saklasaydık iki sorun çıkardı:
- İçerik her `body` çalışmasında yeniden kurulurdu.
- SwiftUI view'ın alanlarına bakıp "değişti mi?" diye karar verir; closure'lar karşılaştırılamaz.

**e) Parametreli closure (render prop).** [Progress.swift:127](Smokeless/DesignSystem/Components/Progress.swift:127):
```swift
@ViewBuilder let content: (Double) -> Content
…
content(shown)
```
Burada closure'ı saklamak zorundayız. Çizim, yalnızca `FillingProgress`'in bildiği ve animasyonla değişen `shown` değerine bağlı; değeri closure'a parametre olarak veriyoruz. `GeometryReader { proxy in … }` da aynı desen. Bu sayede `ProgressBar` ve `ProgressRing` aynı "0'dan dol" mantığını paylaşıyor, ama ikisi farklı çiziyor.

**Tuzaklar:**
- ViewBuilder'da `for` döngüsü yazılamaz (builder'da `buildArray` yok); `ForEach` kullanılır.
- `@ViewBuilder` olmayan normal bir fonksiyon `if/else` ile iki farklı view döndüremez. Çözüm fonksiyonu `@ViewBuilder` ile işaretlemek; `AnyView` değil.

## 3. Generic view ve kısıtlı extension

```swift
// StatCard.swift
struct StatCard<Format: FormatStyle>: View
where Format.FormatInput == Double, Format.FormatOutput == String {
```

Eski `StatTile` değeri hazır bir String olarak alıyordu ("₺217,50"). İki String arasında rakam rakam geçiş yapılamaz. `.numericRoll(value)` ise sayının kendisini istiyor: `.contentTransition(.numericText(value:))` kaydırma yönünü değerden anlıyor (artınca bir yöne, azalınca öbürüne). Bu yüzden kart bir `Double` ve bir biçim alıyor; aynı biçim VoiceOver'a da gidiyor.

`where` satırının anlamı: "her biçim değil, Double'ı String'e çeviren biçim". `.currency(code:)`, `.percent` ve `.number` bu şartı sağlıyor.

```swift
// EmptyState.swift
extension EmptyState where Actions == EmptyView {
    init(_ title: …, message: …, systemImage: …, tone: …) {
        self.init(title, message: message, systemImage: systemImage, tone: tone) { EmptyView() }
    }
}
```

Eylemsiz bir çağrıda derleyici `Actions` tipini çıkaramazdı. Bu extension "eylem yoksa tip `EmptyView`" diyor. Apple da `Button("Kaydet") {}` yazabilmen için aynısını yapar: `extension Button where Label == Text`.

## 4. ViewModifier: "bir view al, sarıp geri ver"

```swift
struct CardSurface: ViewModifier {
    func body(content: Content) -> some View { … }
}
extension View {
    func cardSurface(cornerRadius: CGFloat = DS.Radius.lg) -> some View {
        modifier(CardSurface(cornerRadius: cornerRadius))
    }
}
```

Modifier'ın kendi `@Environment`'ı ve `@State`'i olabilir; düz bir `extension View` fonksiyonunda olamaz. Bu yüzden `MotionEffect` bir ViewModifier: Reduce Motion'ı kendisi okuyor ve kaymayı opaklığa çeviriyor. `.cardSurface()` ise sadece okunur bir kısayol.

**UIKit karşılığı:** `func applyCardStyle(to view: UIView)` gibi bir yardımcı içinde `layer.cornerRadius` ve gölge ayarı. Fark şu: UIKit'te Dark moda geçince gölgeyi `traitCollectionDidChange` içinde elle güncellerdin; burada modifier yeniden değerlendirilir.

## 5. ButtonStyle ve `.filled` yazabilmek

```swift
// Buttons.swift
func makeBody(configuration: Configuration) -> some View {
    let colors = Self.colors(kind, isDestructive: configuration.role == .destructive)
    configuration.label
        …
        .modifier(MotionEffect(isApplied: configuration.isPressed, scale: 0.97, …))
}

extension ButtonStyle where Self == DSButtonStyle {
    static var filled: DSButtonStyle { DSButtonStyle(kind: .filled) }
}
```

**Neden `DSButton` diye bir view değil de stil?** Butonun davranışı sistemde kalıyor:
- dokunma, parmağı kaydırınca iptal,
- VoiceOver'ın "düğme" demesi,
- `.disabled`, `role`.

Biz yalnızca görünümü veriyoruz. Her `Button` biçimi kendiliğinden çalışıyor: `Button("x", systemImage:)`, `Button(role: .destructive)`, label closure'lı olan.

**`configuration` içindekiler:**
- `label`: çağıranın verdiği etiket (Text, Label…).
- `isPressed`: parmak basılıyken true. UIKit'teki `isHighlighted`.

**`.buttonStyle(.filled)` neden çalışıyor?** Protocol extension'da `where Self == DSButtonStyle` ile tanımlanan statik üye sayesinde (Swift 5.5, SE-0299). `.capsule`, `.rect(cornerRadius:)` ve `.borderless` de aynı mekanizma.

**UIKit karşılığı:** iOS 15'in `UIButton.Configuration.filled() / .tinted() / .gray() / .plain()`. Figma'daki stil isimleri birebir bunlar. Basılı hâli orada `configurationUpdateHandler` ile verirdin.

## 6. Environment: yukarıdan aşağı akan ayarlar

```swift
@Environment(\.controlSize) private var controlSize               // Buttons.swift
@Environment(\.isEnabled) private var isEnabled
@Environment(\.accessibilityReduceMotion) private var reduceMotion // Progress.swift
```

Environment, ağaçta yukarıdan aşağı akan bir değerler sözlüğü:
- Üstteki bir view `.controlSize(.large)` der; altındaki her buton stili bu değeri okur.
- `.disabled(true)` aslında `isEnabled = false` yazar; stilimiz de griye döner.

En güzel örnek [EmptyState](Smokeless/DesignSystem/Components/EmptyState.swift:60):
```swift
actions
    .buttonStyle(.tinted)
    .controlSize(.regular)
```
Çağıranın yazdığı `Button("İlk kaydı ekle")` hiçbir stilden haberdar değil; stil de environment'tan geliyor. Kural: yakındaki değer kazanır, yani çağıran isterse butona kendi stilini verebilir.

**Renk ve mod:**
- `LightDarkPreview`'daki `.environment(\.colorScheme, scheme)` yüzünden asset renkleri (`.bgGrouped`, `.accentDefault`) her panelde farklı çözülüyor; aynı kod iki ayrı renk veriyor.
- Testlerde bunu tersinden kullanıyoruz: [ColorContrast.swift](SmokelessTests/ColorContrast.swift:13) elle bir `EnvironmentValues` kuruyor, modu dark yapıyor ve `Color.resolve(in:)` ile rengin Dark değerini alıyor.

**UIKit karşılığı:** genelleştirilmiş bir `traitCollection` (`userInterfaceStyle`, `preferredContentSizeCategory`) artı `tintColor`'ın alt view'lara miras kalması.

## 7. `@State` ve kimlik (identity)

```swift
@State private var shown: Double = 0     // FillingProgress
```

Struct'lar sürekli yeniden üretiliyor. `@State` ise struct'ın içinde durmaz; SwiftUI onu view'ın **kimliğine**, yani ağaçtaki yerine bağlı bir kutuda saklar. Üst view'ın `body`'si 100 kez çalışsa da `shown` korunur. Bu yüzden:
- `shown` yalnızca ilk görünüşte 0'dan başlar.
- Sonraki değişimlerde eski değerden yenisine gider.

**Kimlik değişirse state sıfırlanır.** Demo ekranında halkalara `.id(ringID)` ile yeni kimlik verip "baştan doldur"u böyle denedim. `if/else`'in iki dalındaki view'lar da farklı kimliktir (2. bölümdeki `_ConditionalContent`).

**`private` olması bir kural.** State'in sahibi o view; dışarıdan değer gelecekse `let` ya da `@Binding` kullanılır.

**Chip'teki ayrı sayaç:** `.symbolEffect(.bounce, value: bounces)` değer her değiştiğinde zıplatır. `isSelected`'a bağlasaydık seçim kaldırılınca da zıplardı. O yüzden yalnızca seçilince artan bir `bounces` sayacı var ([Chip.swift:75](Smokeless/DesignSystem/Components/Chip.swift:75)).

> **Güncel not (Parça 10):** sayaç artık yalnızca Reduce Motion kapalıyken artıyor: `if selected && !reduceMotion { bounces += 1 }`. Ayrıntısı Bölüm 8, başlık 7'de.

**Yaşam döngüsü:** `onAppear` ≈ `viewDidAppear`; `onChange(of:)` ≈ bir property'nin `didSet`'i.

**UIKit karşılığı:** state, bir `UIView` örneğinin property'si gibi; `.id` değişimi ise eski view'ı kaldırıp yenisini eklemek.

## 8. Animasyon: örtük, açık ve "neyin değiştiği"

```swift
// Örtük (Chip): isSelected değişince olan her şeyi bu eğriyle canlandır
.animation(DS.Motion.snappy, value: isSelected)

// Açık (FillingProgress): bu atamanın yol açtığı değişiklikleri canlandır
withAnimation(DS.Motion.smooth) { shown = target }
```

SwiftUI'da animasyon, eski ve yeni tarifin arasını doldurmaktır. `trim(to: 0.42)` ile `trim(to: 0.62)` arasında her karede bir ara değer çizilir; çubukta da genişlik için aynısı olur. Neyin canlanacağını "hangi değer değişti" belirler; `value:` parametresinin olmasının sebebi bu.

**Butonda asimetrik süre:** `isPressed ? .snappy(duration: tapMax) : DS.Motion.snappy`. Basış hızlı (150 ms, parmağın altında anında tepki), bırakış biraz daha yumuşak.

**Hazır geçişler ve haptic:**
- `.contentTransition(.numericText(value:))` (`numericRoll`'un içinde) rakamları kaydırır.
- `.sensoryFeedback(.chipToggle, trigger: isSelected)` haptic'i bildirimsel yapar. UIKit'te `UIImpactFeedbackGenerator().impactOccurred()` çağırırdın.

**Reduce Motion:** hareket opaklığa dönüşüyor (`MotionEffect`), ilerleme ise animasyonsuz yerine oturuyor.

**UIKit karşılığı:** `UIView.animate { … }` açık animasyon; CALayer'ın implicit animasyonları örtüğe yakın.

## 9. Çizim ve yerleşim

**a) `stroke` mu `strokeBorder` mı?** [Progress.swift:83](Smokeless/DesignSystem/Components/Progress.swift:83):
```swift
Circle().strokeBorder(.fillSecondary, lineWidth: size.lineWidth)        // ray
Circle()
    .inset(by: size.lineWidth / 2)
    .trim(from: 0, to: shown)
    .stroke(tone.vivid, style: StrokeStyle(lineWidth: size.lineWidth, lineCap: .round))
    .rotationEffect(.degrees(-90))
```
- `stroke` çizgiyi yolun ortasına çizer, yarısı çerçevenin dışına taşar. `strokeBorder` çizgiyi içeri alır.
- Ama SDK'da `strokeBorder` bir View döndürüyor, `trim` ise bir Shape'e uygulanıyor. Yani iki tarafta da `strokeBorder`'dan sonra `trim` olmaz.
- Çözüm: daireyi kalınlığın yarısı kadar içeri al (`inset`), sonra `trim` + `stroke`.
- Çember saat 3'ten başlar; −90° döndürünce 12'den başlıyor.

**b) GeometryReader** (`ProgressBar`): dolgunun genişliği, rayın genişliği × oran. Rayın genişliğini bilmek için kullanıyoruz. GeometryReader kendisine önerilen bütün alanı kaplar; `overlay` içine koyduk ki alanı rayın boyu olsun ve düzeni bozmasın. UIKit'te `layoutSubviews` içinde `bounds.width` okumak gibi.

**c) `overlay` / `background` mı, `ZStack` mi?** `overlay` ve `background`, uygulandıkları view'ın boyunu alır ve düzene katılmaz. `ZStack`'te ise en büyük çocuk boyu belirler. Chip'in kenarlığı bir overlay; chip'i büyütmüyor.

**d) Görünmeyen dokunma alanı.** [Banner.swift:119](Smokeless/DesignSystem/Components/Banner.swift:119):
```swift
Image(systemName: "xmark")
    .frame(width: DS.Size.hitTarget, height: DS.Size.hitTarget)   // 44×44 dokunulur
    .contentShape(.rect)
…
.padding(-Self.closeInset)   // düzende yine ikon kadar yer
```
44 pt'lik alan dokunmaya açık; negatif padding ise düzende ikon kadar yer kaplatıyor. UIKit karşılığı `point(inside:with:)` override etmek.

**e) Dynamic Type:**
- `frame(minHeight:)`, `height:` değil: yazı büyüyünce buton uzayabilsin.
- `@ScaledMetric(relativeTo: .title2) var iconWidth = 28`: sabit bir sayı da yazı boyutuyla ölçekleniyor. UIKit'te `UIFontMetrics(forTextStyle:).scaledValue(for:)`.
- `lineLimit(1).minimumScaleFactor(0.6)` ≈ `adjustsFontSizeToFitWidth`.

## 10. Erişilebilirlik

```swift
// StatCard.swift
.accessibilityElement(children: .ignore)
.accessibilityLabel(Text(title))
.accessibilityValue(Text(value, format: format))
```

- **StatCard:** kart tek bir öğe; VoiceOver ikonu ve iki metni ayrı ayrı okumak yerine "Biriken, ₺1.240" der. `.ignore` çocukları yok sayar, etiketi biz veririz.
- **Banner:** `.combine` çocukların etiketlerini birleştirir. Başlık ve mesaj tek cümle oluyor, eylem ayrı bir düğme olarak kalıyor.
- **IconTile:** `accessibilityHidden(true)`, çünkü süs.
- **Chip:** `.accessibilityAddTraits(.isSelected)` sayesinde VoiceOver "seçili" der.

**UIKit karşılığı:** `isAccessibilityElement`, `accessibilityLabel` / `accessibilityValue`, `accessibilityTraits.insert(.selected)`.

## 11. Küçük bir Swift 6 notu

Projede varsayılan izolasyon MainActor: işaretsiz her tip ana thread'e bağlı. `DS.Tone` ve `ProgressFraction` saf hesap yapıyor ve `nonisolated` işaretli. Test hedefinin varsayılan izolasyonu yok, bu yüzden testler onları serbestçe çağırabiliyor. View tiplerine dokunan testler (`IconTile.Size`, `DSButtonStyle.colors`) ise `@MainActor` ile işaretli.

## Okuma rotası (~10 dk)

1. [Progress.swift:125](Smokeless/DesignSystem/Components/Progress.swift:125): `FillingProgress`. Parametreli `@ViewBuilder`, `@State`, `withAnimation` ve Reduce Motion, 25 satırda bir arada.
2. [Buttons.swift:35](Smokeless/DesignSystem/Components/Buttons.swift:35) ve [Buttons.swift:94](Smokeless/DesignSystem/Components/Buttons.swift:94): `makeBody` ile `.filled` statik üyesi.
3. [EmptyState.swift:43](Smokeless/DesignSystem/Components/EmptyState.swift:43) ve [EmptyState.swift:96](Smokeless/DesignSystem/Components/EmptyState.swift:96): closure al, değeri sakla; kısıtlı extension.
4. [Chip.swift:49](Smokeless/DesignSystem/Components/Chip.swift:49): `bounces` sayacı ve örtük animasyon.
5. [CardSurface.swift:17](Smokeless/DesignSystem/CardSurface.swift:17): `if #available` bir modifier'ın içinde.

## Pekiştirme (isteğe bağlı)

1. `CravingButton`'daki `.background { if showsBackground { … } }`, `showsBackground` false iken hangi tipi üretir? Ekrana ne çizilir?
2. Chip'te `.symbolEffect(.bounce, value: isSelected)` yazsaydık ne değişirdi?
3. `FillingProgress`'teki `@State shown`'ı silip doğrudan `value`'yu çizseydik ilk açılışta ne kaybederdik?

**Mini görev (5–10 dk):** [StatCard.swift](Smokeless/DesignSystem/Components/StatCard.swift) önizlemesine bir "Ort. şiddet" kartı ekle:
- değer `@Previewable @State var severity = 5.4`,
- biçim `.number.precision(.fractionLength(1))`,
- ikon `flame.fill`, ton `.craving`.

Altına `severity`'yi artıran bir `Button` koy ve Canvas'ta rakamların kaymasını izle. İstersen sonra geri alırız.

---
---

# Bölüm 2: Parça 4 üzerinden SwiftUI (Pofi)

**Bu parçada ne yapıldı:**
- **Kaynak:** Pofi'nin 12 varyantının (4 duygu × 3 nefes fazı) SVG'leri son Figma betiğinden çıkarıldı. Sayılar Figma'dakiyle birebir aynı.
- **Nefes döngüsü:** kabarcıklar soluk borusundan iniyor, loblar doluyor, ağız "o" oluyor, sonra şişip veriyor.
- **Spot illüstrasyonlar:** 6 tane (filiz, fidan, çiçek, kumbara, temiz hava, günlük). Asset catalog'a SVG olarak girdi.
- **`EmptyState`:** artık `artwork: .spot(.journal)`, `.pofi(.support)` ya da `.symbol(...)` alıyor.
- **Duygu kuralı:**
  - Yeni kilometre taşı varsa Celebrate.
  - Bugünün son kaydı "İçtim" ise Support (ertesi güne ya da bir sonraki "Direndim"e kadar).
  - "Direndim"den sonraki ilk 10 dakika Calm.
  - Geri kalan her durumda Happy.

## Okuma rotası (~10 dk)

1. [Pofi.swift:32](Smokeless/DesignSystem/Mascot/Pofi.swift:32): `body`. `PhaseAnimator` ve Reduce Motion dalı.
2. [PofiPose.swift:161](Smokeless/DesignSystem/Mascot/PofiPose.swift:161): üç pozun sayıları ve `pose(for:)`. Görünümün çizdiği her şey bu dosyada tanımlı.
3. [Pofi.swift:274](Smokeless/DesignSystem/Mascot/Pofi.swift:274): `PofiEllipse` ve `animatableData`. "Ağız nasıl yumuşakça büyüyor?" sorusunun cevabı.
4. [Pofi.swift:185](Smokeless/DesignSystem/Mascot/Pofi.swift:185): `lobe(_:airX:dx:)` ve `.mask`. Hava neden lobun dışına taşmıyor?
5. [SVGPath.swift](Smokeless/DesignSystem/Mascot/SVGPath.swift): Figma'nın SVG yolu, `Path` komutlarına nasıl dönüşüyor.

Parça 1–3'te anlatılanları (`@ViewBuilder`, `@State`, örtük/açık animasyon) tekrar etmiyorum; burada yeni olan kavramlar var.

## 1. `PhaseAnimator`: sırayla dönen durumlar

```swift
PhaseAnimator(BreathPhase.allCases) { phase in
    PofiFigure(mood: mood, pose: .pose(for: phase), size: size)
} animation: { phase in
    phase.animation
}
```

`PhaseAnimator`'a bir faz listesi verirsin; o da şunu yapar:

- Listedeki her faz için içeriği yeniden kurar.
- O faza `animation:` closure'ının döndürdüğü eğriyle geçer.
- Animasyon bitince sıradaki faza geçer; son fazdan sonra başa döner.

Bizim fazlar: bekle (0.8 sn) → dol (0.8) → şiş (0.9) → tut (0.5) → ver (2.0).

**Önemli incelik:** "bekle" ve "tut" fazlarında poz değişmiyor (`.rest` → `.exhale`, `.hold` → `.inhale`). Değişecek bir şey olmadığı için `.linear(duration: 0.5)` görünürde hiçbir şey yapmıyor, sadece süre kadar bekletiyor. Ayrı bir zamanlayıcıya gerek kalmıyor.

**UIKit karşılığı:** `UIView.animateKeyframes` ya da `CAKeyframeAnimation` ile `repeatCount = .infinity`. Fark şu: orada her karede neyin değişeceğini sen tarif edersin. Burada sadece "bu fazda poz bu" dersin, ara kareleri SwiftUI üretir.

**Neden `TimelineView` ya da `Timer` değil?** Fazlar arası bekleme ve döngü hazır geliyor. Reduce Motion açıkken de `PhaseAnimator`'ı hiç kurmuyoruz; durağan `PofiFigure` gösteriliyor.

> **Güncel not (Parça 6):** Pofi'ye dışarıdan `phase:` parametresi eklendi ([Pofi.swift:28](Smokeless/DesignSystem/Mascot/Pofi.swift:28)). Faz verilirse `PhaseAnimator` kurulmuyor, verilen faz `.animation(phase.animation, value: phase)` ile çiziliyor. Gerekçesi Bölüm 4, başlık 4'te.

## 2. `Shape` ve `path(in:)`: çizimi çerçeveye uydurmak

```swift
nonisolated private struct PofiPath: Shape {
    let path: Path
    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / 160
        return path.applying(CGAffineTransform(scaleX: k, y: k))
    }
}
```

`Shape` bir protokol ve tek bir şey ister: "sana ayrılan dikdörtgende yolun ne?" Figma'daki her sayı 160×160'lık bir alanda tanımlı. `path(in:)` o sayıları gelen çerçeveye ölçekliyor. Pofi 64, 120 ya da 200 pt olsa da yol yeniden hesaplanıyor; resim büyütülmediği için hep keskin kalıyor.

`Shape`, `View`'dan da türüyor: `.fill(...)` ve `.stroke(...)` ile doğrudan ekrana konuyor. Çizgi kalınlığı da boyutla ölçeklensin diye `line(_:)` fonksiyonu ([Pofi.swift:241](Smokeless/DesignSystem/Mascot/Pofi.swift:241)) `width * k` hesaplıyor.

**UIKit karşılığı:** `UIBezierPath` + `CAShapeLayer`, ya da `draw(_ rect:)` içinde `context.addPath`. Orada boyut değişince yolu `layoutSubviews`'da elle yeniden kurardın. `path(in:)` tam da o fonksiyon; SwiftUI onu gerektiğinde kendisi çağırıyor.

**`nonisolated` neden?** Projede varsayılan izolasyon MainActor. `Shape`'in `path(in:)`'i ise herhangi bir thread'den çağrılabilen bir gereksinim. `nonisolated` demezsek derleyici "main actor'a bağlı bir metot bu gereksinimi karşılayamaz" diye itiraz ediyor.

## 3. `animatableData`: SwiftUI'a "bu sayıyı ara değerlerle çiz" demek

```swift
nonisolated private struct PofiEllipse: Shape {
    var cx, cy, rx, ry: CGFloat
    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(cx, cy), AnimatablePair(rx, ry)) }
        set { cx = newValue.first.first; … }
    }
}
```

Parça 3'te `trim(to:)` ve `frame(width:)` kendiliğinden animasyonlanıyordu, çünkü SwiftUI onların sayılarını tanıyor. Kendi `Shape`'imizin `rx` alanını ise tanımaz. `animatableData` bunun kapısı. Animasyon sırasında SwiftUI eski ve yeni değer arasındaki ara değeri her karede `set` ile yazar, sonra `path(in:)`'i çağırır.

- Birden fazla sayı varsa `AnimatablePair` iç içe geçiyor (ikili, ikilinin ikilisi…).
- `animatableData` olmasaydı nefes ağzı 1 pt'den 4.7 pt'ye **zıplardı**. Şimdi 0.8 saniyede büyüyor.
- `PofiRect` aynı şeyi lobu dolduran havanın yüksekliği için yapıyor.

**UIKit karşılığı:** `CABasicAnimation(keyPath: "path")`. Orada iki yol arasında Core Animation ara değer üretir. Burada ara değeri biz tanımladık: "elipsin dört sayısı".

## 4. `mask` ve `scaleEffect(anchor:)`

```swift
ZStack {
    PofiPath(shape).fill(C.pink)
    PofiRect(…).fill(LinearGradient(…))      // yukarıdan inen hava
}
.mask { PofiPath(shape) }
```

`mask`, altındaki içeriği yalnızca maskenin dolu olduğu yerde gösterir. Hava dikdörtgen bir şerit, ama lobun biçimiyle kırpıldığı için lobun içinde "dolan sıvı" gibi görünüyor ([Pofi.swift:207](Smokeless/DesignSystem/Mascot/Pofi.swift:207)). Figma'da da aynı yöntem kullanılmış ("Mask" katmanı).

UIKit karşılığı: `layer.mask = shapeLayer`.

```swift
content.scaleEffect(x: pose.bodyScale.width, y: pose.bodyScale.height,
                    anchor: PofiGeometry.anchor(80, 136))
```

`anchor` büyümenin nereden olacağını söyler ([Pofi.swift:253](Smokeless/DesignSystem/Mascot/Pofi.swift:253)). Varsayılan merkezdir. Biz ayak hizasını (y = 136) seçtik, yoksa Pofi şişerken ayakları yerden kalkardı. `UnitPoint(x: 80/160, y: 136/160)` 0…1 arası bir oran, piksel değil. UIKit'teki `layer.anchorPoint`'in aynısı.

**Dikkat:** `scaleEffect` düzeni (layout) değiştirmez, yalnızca çizimi büyütür. Pofi şişince yanındaki view'ları itmiyor; istediğimiz de bu.

> **Güncel not (Parça 10):** Dark modda iki lobun arasında siyah bir çatlak görünüyordu. Lobların arkasına, yatayda %8 genişletilmiş koyu pembe bir dolgu kondu: `scaleEffect(x: 1.08, y: 1, anchor: …)` ([Pofi.swift:138](Smokeless/DesignSystem/Mascot/Pofi.swift:138)). `anchor`'ın burada da işi var: sol lobda `x: 0.1`, sağ lobda `x: 0.9`, yani dış kenarlara yakın. Dış kenar yerinde kalıyor, genişleme ortaya doğru oluyor ve aradaki boşluğu dolduruyor. Dolgu lobların arkasında, `accessibilityHidden`.

## 5. Asset catalog'da vektör ve `Image(decorative:)`

`Illustrations/spotJournal.imageset` içinde bir `.svg` dosyası ve `"preserves-vector-representation": true` ayarı var (Xcode'daki karşılığı "Preserve Vector Data"). Uygulama bu SVG'yi hangi boyutta çizilirse o boyutta keskin render ediyor; @2x/@3x PNG gerekmiyor.

```swift
extension Image {
    init(_ spot: SpotIllustration) { self.init(decorative: spot.assetName) }
}
```

`decorative:` VoiceOver'a "bu süs, okuma" der ([SpotIllustration.swift:37](Smokeless/DesignSystem/Mascot/SpotIllustration.swift:37)). Pofi'deki `.accessibilityHidden(true)` ile aynı fikir. UIKit'te `imageView.isAccessibilityElement = false`.

> **Güncel not (Parça 10):** spot setlerine bir de Dark görünüm eklendi (`<ad>-dark.svg`, `Contents.json`'da `luminosity: dark`). Pastel zemin daireleri koyu zeminde parlıyordu; Dark dosyalarda daireler koyu tona boyandı. Asset catalog, renklerde olduğu gibi görsellerde de Any/Dark çifti tutabiliyor.

## 6. Associated value'lu enum + `switch` ile view seçmek

```swift
enum Artwork {
    case spot(SpotIllustration)
    case pofi(PofiMood)
    case symbol(String, tone: DS.Tone)
}

@ViewBuilder private var artworkView: some View {
    switch artwork {
    case .spot(let spot):  Image(spot).resizable().scaledToFit().frame(…)
    case .pofi(let mood):  Pofi(mood: mood, size: Self.artworkSide)
    case .symbol(let name, let tone): IconTile(name, tone: tone, size: .large)
    }
}
```

"Bu üçünden biri, ve her birinin kendi verisi var" demenin Swift yolu bu. Üç ayrı opsiyonel parametre (`spot: Spot?`, `mood: PofiMood?`…) olsaydı "ikisi birden verilirse ne olur?" sorusu doğardı; enum bunu imkânsız kılıyor.

`switch` bir `@ViewBuilder` içinde de çalışıyor ([EmptyState.swift:65](Smokeless/DesignSystem/Components/EmptyState.swift:65)). Parça 3'teki tabloya bir satır ekleyelim: üç dallı `switch`, iç içe `_ConditionalContent` tipine dönüşür.

## 7. Saf kural: tarihi dışarıdan almak

```swift
static func current(hasNewMilestone: Bool, latestLog: RecentLog?, now: Date,
                    calendar: Calendar = .current) -> PofiMood
```

Kural `Date()` çağırmıyor; "şimdi"yi ve takvimi parametre olarak alıyor ([PofiPose.swift:31](Smokeless/DesignSystem/Mascot/PofiPose.swift:31)). Testte saati 8 Aralık 15:00'e, saat dilimini İstanbul'a sabitledim ve "9 dakika önce direndi → Calm, 10 dakika → Happy" sınırını kesin olarak denedim. `Date()` içeride olsaydı test, çalıştığı saate göre bazen geçer bazen kalırdı.

`RecentLog`, `CravingLog` yerine kullanılan iki alanlı küçük bir struct. Böylece kural SwiftData'ya bağımlı değil ve test bir veritabanı kurmak zorunda kalmıyor. Bu, Faz 4'ten beri kullandığımız "saf kural + ince görünüm" düzeninin aynısı.

## Pekiştirme (isteğe bağlı)

1. "Tut" fazında `.linear` yerine `.bouncy` yazsaydık ekranda bir şey değişir miydi? Neden?
2. `scaleEffect`'teki `anchor: (80, 136)`'yı silseydik Pofi nefes alırken ne olurdu?
3. `PofiEllipse`'ten `animatableData`'yı silersen derleme hatası alır mısın, yoksa sadece görüntü mü değişir?

**Mini görev (5 dk, Canvas):** [Pofi.swift](Smokeless/DesignSystem/Mascot/Pofi.swift) dosyasının en altındaki "Pofi — duygular" önizlemesini Live modda aç. `BreathPhase.animation` ([Pofi.swift:59](Smokeless/DesignSystem/Mascot/Pofi.swift:59)) içinde `.exhale` için `.easeInOut` yerine `.spring(duration: duration, bounce: 0.4)` yaz ve Pofi'nin nefes verişindeki farkı izle. Sonra ⌘Z ile geri al.

---
---

# Bölüm 3: Parça 5 üzerinden SwiftUI (Bugün ekranı)

**Bu parçada ne yapıldı:**
- **Sayaç kartı (hero):** yeşil-açık zeminde iki süs dairesi, "SİGARASIZ", büyük gün sayısı, saat/dakika/saniye, sağda duyguya göre Pofi, altta sıradaki kilometre taşı kutusu ve son sigara tarihi.
- **Biriken / İçilmeyen:** artık `StatCard`; ilk açılışta 0'dan gerçek değerine kayıyorlar.
- **Kilometre taşları:** üç satır (son geçilen, sıradaki, ondan sonraki). "Tümü" listesi aynı satırı kullanıyor.
- **Günün sözü:** yüklenirken aynı yerleşimde iskelet, söz gelince kart zıplamadan beliriyor.
- **Hava kalitesi** ikonlu ve oklu bir satır oldu; **fotoğraf kartı** boşken filiz illüstrasyonu gösteriyor.
- **Bulunan hata:** biçimlendirici kalan süreyi en yakına yuvarlıyordu ("1 gün 23 sa 40 dk" → "2 gün 0 sa"). Aşağı yuvarlamaya çevrildi.

## Okuma rotası (~15 dk)

1. [TodaySummary.swift:71](Smokeless/Core/TodaySummary.swift:71): `summary(elapsed:)`. Üç satırlık pencerenin kuralı ve uç durumlar.
2. [CounterCard.swift:28](Smokeless/Features/Today/CounterCard.swift:28): `ViewThatFits` ile Pofi'nin yan yana ya da üstte durması.
3. [CounterCard.swift:140](Smokeless/Features/Today/CounterCard.swift:140): süs daireleri: `overlay(alignment:)`, `offset` ve `clipShape`.
4. [MilestonesCard.swift:10](Smokeless/Features/Today/MilestonesCard.swift:10): generic kart ve `@ViewBuilder let allButton`.
5. [MilestonesCard.swift:65](Smokeless/Features/Today/MilestonesCard.swift:65): `if case let .next(progress, remaining)`.
6. [TodayView.swift:295](Smokeless/Features/Today/TodayView.swift:295): `fetchLimit: 1`'li `@Query`. Ardından [TodayView.swift:287](Smokeless/Features/Today/TodayView.swift:287)'ta 0'dan sayma.
7. [MotivationCard.swift:48](Smokeless/Features/Today/MotivationCard.swift:48): yer tutucu sözle `.skeleton`.

## 1. View'ı veriden ayırmak: "aptal" kart, akıllı ekran

`CounterCard` hiçbir şey hesaplamıyor. Neyi göstereceği parametre olarak geliyor:

```swift
struct CounterCard: View {
    let elapsed: TimeInterval
    var countsUp = true
    let mood: PofiMood
    let next: HealthMilestone?
    let progress: Double
    let lastCigarette: Date?
```

Veritabanı (`@Query`), ayarlar (`@AppStorage`) ve hesap (`QuitCalculator`) `TodayView`'da kalıyor; kart sadece çiziyor. Bunun iki faydası var:

- **Önizleme bedava.** `#Preview("Destek, ilk dakikalar")` içinde `elapsed: 95, mood: .support` yazınca o durum hazır. Veritabanı kurman, saati ileri alman gerekmiyor.
- **Yeniden kullanım.** Yarın bir widget aynı kartı isterse veriyi kendisi verir.

UIKit karşılığı: `configure(with: ViewModel)` alan bir `UITableViewCell`. Fark şu: SwiftUI'da kart bir değer tipi ve her `body` turunda yeniden kuruluyor. O yüzden "configure" ayrı bir adım değil, init'in kendisi.

## 2. Generic view ve `@ViewBuilder` özelliği

```swift
struct MilestonesCard<Destination: View>: View {
    let elapsed: TimeInterval
    @ViewBuilder let allButton: () -> Destination
```

Kart "Tümü"ye basınca ne olacağını bilmemeli: router'ı, zoom geçişinin kaynağını, namespace'i. Bu yüzden butonu parent veriyor:

```swift
MilestonesCard(elapsed: …) {
    Button("Tümü") { router.show(.allMilestones) }
        .matchedTransitionSource(id: TodayRoute.allMilestones, in: namespace)
}
```

- **`<Destination: View>` neden?** Closure'ın döndürdüğü tipi derleyici bilsin diye. `AnyView` döndürseydik tip silinirdi ve SwiftUI'ın farkları hızlı bulma yeteneği zayıflardı.
- **Özellikteki `@ViewBuilder`:** Parça 1'de `@ViewBuilder`'ı bir fonksiyonun üstünde görmüştük. Burada bir closure özelliğinin üstünde. Etkisi şu: struct'ın otomatik init'i bu closure'ı result builder olarak alıyor. Çağıran tarafta closure içine `if` ya da birden fazla view yazabilirsin.

`VStack { … }` de tam olarak böyle tanımlı: `init(@ViewBuilder content: () -> Content)`. Artık kendi "container"ını yazabiliyorsun.

## 3. `ViewThatFits` ile ideal boyut ve `minimumScaleFactor` arasındaki fark

```swift
ViewThatFits(in: .horizontal) {
    HStack { elapsedText; Spacer(); pofi }
    VStack(alignment: .leading) { pofi; elapsedText }
}
```

`ViewThatFits` her seçeneğe "**ideal** genişliğin ne?" diye sorar, yani sıkıştırılmamış hâlini. Bu yüzden "2 gün" metnindeki `.minimumScaleFactor(0.5)` kararı etkilemiyor. Metin küçülebilse bile ideal genişliği tam boyutudur. Sonuç olarak en büyük yazı boyutunda HStack sığmıyor ve Pofi metnin üstüne çıkıyor.

`minimumScaleFactor` ise seçilen yerleşimin içinde son çare: 1.234 güne çıkınca uzun "1.234 gün" metni küçülüp tek satırda kalıyor.

Kural: **yerleşim kararını `ViewThatFits`, ince ayarı `minimumScaleFactor` veriyor.**

> **Güncel not (Parça 10):** aynı kartta ikinci bir `ViewThatFits` var: "Sıradaki: 20 dakika" başlığıyla yüzde, sığmazsa alt alta geçiyor ([ikinci ViewThatFits](Smokeless/Features/Today/CounterCard.swift:92)). Bölüm 8, başlık 1.

## 4. `overlay(alignment:)` + `offset` + `clipShape`: taşan süs

```swift
shape.fill(.accentSubtle)
    .overlay(alignment: .topTrailing) {
        Circle().frame(width: 180, height: 180).offset(x: 60, y: -50)
    }
    .clipShape(shape)
```

- `overlay(alignment: .topTrailing)` daireyi kartın sağ üst köşesine hizalıyor. Kartın boyu metne göre değişse de daire köşede kalıyor. Figma'daki mutlak `x: 250` gibi bir sayıya bağlı değil.
- `offset` daireyi yerleşimi etkilemeden kaydırıyor: köşeden 60 pt dışarı, 50 pt yukarı.
- `clipShape(shape)` taşan kısmı kartın yuvarlak biçimiyle kesiyor.

**Neden `background` içinde?** Daireler yerleşime girmesin, kartın boyunu metin belirlesin diye. `.background { … }` içindeki view'a parent'ın boyutu verilir; kendisi boyut talep etmez.

UIKit karşılığı: `layer.masksToBounds = true` ve köşeye sabitlenmiş bir alt katman.

## 5. `if case let` ile enum'un içinden veri almak

```swift
enum MilestoneState: Equatable { case reached, next(progress: Double, remaining: TimeInterval), locked }

if case let .next(progress, remaining) = state {
    ProgressBar(value: progress, tone: .milestone)
    Text("\(Self.remainingText(remaining)) kaldı")
}
```

Parça 4'teki `Artwork` enum'unu `switch` ile açmıştık. Tek bir case'i önemsiyorsan `if case let` daha kısa. Bu yazım hem eşleşip eşleşmediğini kontrol ediyor hem de associated value'ları değişkene alıyor.

"Sıradaki" hâlinin verisi (ilerleme, kalan süre) yalnızca o case'te var ([TodaySummary.swift:46](Smokeless/Core/TodaySummary.swift:46)). `progress: Double?` gibi opsiyonellerle "kilitli ama ilerlemesi 0.4" diye anlamsız bir durum kurulamıyor. Enum'u `Equatable` yaptığımız için `state == .locked` karşılaştırması da çalışıyor.

## 6. `@Query` ile tek satır çekmek

```swift
@Query(Self.latestLogDescriptor) private var latestLogs: [CravingLog]

private static var latestLogDescriptor: FetchDescriptor<CravingLog> {
    var d = FetchDescriptor<CravingLog>(sortBy: [SortDescriptor(\.date, order: .reverse)])
    d.fetchLimit = 1
    return d
}
```

Faz 3'ten beri `@Query(sort:)` kullanıyoruz. `@Query`'nin bir de `FetchDescriptor` alan init'i var. `fetchLimit` gibi sıralama dışı ayarlar ancak bu yolla verilebiliyor.

Pofi'nin duygusu için yalnızca **son** kayıt lazım. Bu yüzden veritabanından tek satır geliyor. Günlükte 2.000 kayıt olsa da bellek ve hız aynı. Değer canlı: yeni bir kayıt eklenince `@Query` kendini günceller, Pofi'nin yüzü değişir.

UIKit/Core Data karşılığı: `NSFetchRequest.fetchLimit = 1` ve bir `NSFetchedResultsController`.

## 7. İlk açılışta 0'dan saymak: "önceki değer" olmadan animasyon olmaz

```swift
@State private var hasCountedUp = false
value: hasCountedUp ? calculator.moneySaved(at: now) : 0

private func countUp() async {
    guard !hasCountedUp else { return }
    if !reduceMotion { try? await Task.sleep(for: .milliseconds(250)) }
    hasCountedUp = true
}
```

`.contentTransition(.numericText(value:))` (yani bizim `numericRoll`) iki değer arasında kayar. **Önce 0'ın ekrana çizilmiş olması** gerekiyor. Değeri `onAppear` içinde hemen değiştirseydik bu değişiklik ilk kareden önce olurdu: SwiftUI 0'ı hiç çizmez, kayma da görünmez. 250 ms bekleme 0'ın ekrana gelmesini garantiliyor.

**`.task` neden?** View kaybolunca iptal ediliyor, `@State` de view yaşadıkça duruyor. Sekmeler arasında gidip gelince sayılar yeniden 0'dan başlamıyor.

## 8. Skeleton'a gerçek yerleşimi vermek

```swift
quote(store.state.quote ?? .placeholder)
    .skeleton(store.state.quote == nil)
```

Yüklenirken boş bir spinner yerine **aynı görünüm** çiziliyor, içine söz uzunluğunda bir yer tutucu konuyor. `.redacted(reason: .placeholder)` metinleri gri bloklara çeviriyor.

Söz gelince yalnızca içerik değişiyor; kartın yüksekliği hemen hemen aynı kaldığı için alttaki kartlar zıplamıyor. Figma'daki "yükleme iskeleti içerik yerleşimini korur" notu tam olarak bu.

## Pekiştirme (isteğe bağlı)

1. `countUp()`'taki `Task.sleep`'i silseydik ilk açılışta ne görürdün? Neden?
2. `MilestonesCard`'ı generic yapmak yerine `let allButton: AnyView` alsaydık ne kaybederdik?
3. Süs dairelerini `.background` yerine bir `ZStack`'in içine, metinlerle kardeş olarak koysaydık kartın boyu neye göre belirlenirdi?

**Mini görev (5 dk, Canvas):** [CounterCard.swift](Smokeless/Features/Today/CounterCard.swift) içindeki "Sayaç kartı" önizlemesinde `elapsed`'i `1234 * 86_400` yap. Önce normal boyutta, sonra Canvas'ın alt çubuğundaki Dynamic Type ayarıyla en büyük boyutta bak. `minimumScaleFactor`'ün ve `ViewThatFits`'in ne zaman devreye girdiğini gözle, sonra ⌘Z ile geri al.

---
---

# Bölüm 4: Parça 6 üzerinden SwiftUI ("İstek geldi" akışı ve Günlük)

**Bu parçada ne yapıldı:**
- **"İstek geldi" tek sheet'te üç adım:**
  1. **Benimle nefes al:** Pofi üç nefes alıyor, ekrandaki "Nefes al / Tut / Yavaşça ver" yazısıyla aynı anda ilerliyor. "Atla" ile forma geçilebiliyor.
  2. **Form:** şiddet kartı (Pofi şiddete göre yüz değiştiriyor, slider rengi nane → mandalina → kiraz), satıra sığmayınca alta geçen tetikleyici chip'leri, "Direndim" / "İçtim" butonları, not alanı. Bir şey değiştirdiysen sheet aşağı çekilince kapanmıyor.
  3. **Tepki:** "Direndim"de Pofi kutluyor ve başarı titreşimi geliyor; "İçtim"de Pofi destek veriyor, titreşim yok.
- **Günlük:** kayıtlar güne göre bölümlü ("Bugün", "Dün", "5 Ara Cuma"). Satırda ikon, tetikleyici, saat ve şiddet, sonuç rozeti var. Boş günlükte Pofi davet ediyor.
- **Bulunan hata:** sayaç kartı, sıradaki taşa 2 dakika kalmışken "%100" yazıyordu. Hedefe ilerleme yüzdeleri artık aşağı yuvarlanıyor.

## Okuma rotası (~15 dk)

1. [FlowLayout.swift:20](Smokeless/DesignSystem/Components/FlowLayout.swift:20): kendi `Layout`'umuz: `sizeThatFits` ve `placeSubviews`. Ardından [FlowLayout.swift:56](Smokeless/DesignSystem/Components/FlowLayout.swift:56)'daki saf satır hesabı.
2. [CravingLoggerView.swift:18](Smokeless/Features/Journal/CravingLoggerView.swift:18): adım enum'u ve [CravingLoggerView.swift:38](Smokeless/Features/Journal/CravingLoggerView.swift:38)'deki `switch` + `transition`.
3. [CravingLoggerView.swift:61](Smokeless/Features/Journal/CravingLoggerView.swift:61): `@ToolbarContentBuilder` ve koşullu toolbar.
4. [BreathingStep.swift:60](Smokeless/Features/Journal/BreathingStep.swift:60): `.task` içinde döngü ve iptal. Ardından [Pofi.swift:28](Smokeless/DesignSystem/Mascot/Pofi.swift:28)'te dışarıdan faz.
5. [CravingResultView.swift:45](Smokeless/Features/Journal/CravingResultView.swift:45) ve [JournalView.swift:99](Smokeless/Features/Journal/JournalView.swift:99): koşullu `sensoryFeedback`.
6. [JournalView.swift:76](Smokeless/Features/Journal/JournalView.swift:76): bölümlü `List` ve bölüm başına `onDelete`.

## 1. `Layout` protokolü: kendi düzenini yazmak

`HStack` taşınca sarmalamıyor, `ViewThatFits` ise ya hepsini yan yana ya hepsini alt alta koyuyor. Chip'ler için "satır dolunca alta geç" lazımdı. SwiftUI'ın buna hazır bir view'ı yok ama iOS 16'dan beri `Layout` protokolüyle kendi container'ını yazabiliyorsun:

```swift
struct FlowLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void)
}
```

SwiftUI'da yerleşim bir pazarlık, iki soruyla yürüyor:

1. **`sizeThatFits`:** parent "sana genişlik olarak şu kadar öneriyorum (`proposal`), ne kadar yer istersin?" diye soruyor. Biz her çocuğa `sizeThatFits(.unspecified)` ile ideal boyutunu soruyoruz, satırları hesaplıyoruz, toplam boyutu söylüyoruz.
2. **`placeSubviews`:** parent "işte sana ayrılan dikdörtgen" diyor. Biz her çocuğu `place(at:proposal:)` ile yerine koyuyoruz.

`subviews` gerçek view'lar değil, onlara soru sorup yer gösterdiğin **vekiller** (proxy). Kullanım `VStack` ile aynı: `FlowLayout { ForEach(…) { Chip(…) } }`. `Layout`'a uyan her tip otomatik olarak bir view container'ı oluyor.

**Satır hesabı neden ayrı bir struct (`FlowRows`)?** İki fonksiyon aynı hesabı yapıyor, ve hesap saf: boyut dizisi girip konum dizisi çıkıyor. O yüzden ekransız test edebildim ("150 pt'lik öğe 100 pt'lik satıra sığmasa da kendi satırında kalıyor" gibi).

UIKit karşılığı: `UICollectionViewFlowLayout` ya da `UICollectionViewCompositionalLayout`. Orada bir collection view, hücre kaydı ve data source kurman gerekirdi; burada 40 satır.

> **Güncel not (Parça 10):** "her çocuğa `.unspecified` ile sor" kuralı en büyük yazı boyutunda bozuldu. Satırdan geniş bir chip olduğu gibi raporlanınca form ekrandan taşıyordu. Artık taşan çocuk satır genişliğiyle yeniden ölçülüyor: [FlowLayout.swift:46](Smokeless/DesignSystem/Components/FlowLayout.swift:46). Bölüm 8, başlık 5.

## 2. Bir enum ile adım adım akış

```swift
enum Step: Equatable { case breathing, form, done(CravingOutcome) }
@State private var step: Step = .breathing

ZStack {
    switch step {
    case .breathing: BreathingStep { show(.form) }.transition(.opacity)
    case .form:      form.transition(.rise)
    case .done(let outcome): CravingResultView(outcome: outcome) { dismiss() }.transition(.opacity)
    }
}
```

UIKit'te bu akış üç view controller ve bir navigation stack olurdu. Burada tek bir değer: `step` değişince `switch` başka bir dal seçiyor. SwiftUI eski dalın kaybolduğunu, yenisinin geldiğini görüyor ve her dalın kendi `transition`'ını oynatıyor.

- **`ZStack` neden?** Geçiş sırasında eski ve yeni view kısa bir süre birlikte duruyor. `ZStack` onları üst üste koyuyor; `VStack` olsaydı biri diğerini aşağı iterdi.
- **`withAnimation` şart.** `show(_:)` içindeki `withAnimation(DS.Motion.smooth) { step = next }` olmasa geçiş animasyonsuz olur ([CravingLoggerView.swift:77](Smokeless/Features/Journal/CravingLoggerView.swift:77)). `transition` neyin oynatılacağını söyler, animasyon ise ne zaman ve nasıl.
- **`.done(CravingOutcome)`:** sonuç verisi o adımın içinde taşınıyor. "Bitti ama sonuç yok" diye bir durum kurulamıyor (Parça 5'teki `MilestoneState` ile aynı fikir).

## 3. `@ToolbarContentBuilder`: toolbar için result builder

```swift
@ToolbarContentBuilder
private var toolbar: some ToolbarContent {
    if !step.isDone {
        ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
    }
    if step == .form {
        ToolbarItem(placement: .confirmationAction) { Button("Kaydet", action: save) }
    }
}
```

`@ViewBuilder`'ın kardeşi. `.toolbar { }` closure'ı zaten bu builder'la çalışıyor; içeriği ayrı bir özelliğe taşıyınca etiketi elle koymak gerekiyor.

Tıpkı `@ViewBuilder` gibi `if` destekliyor: "Kaydet" yalnızca formda var, son adımda "Vazgeç" de kayboluyor. Dönüş tipi `some View` değil, `some ToolbarContent`. Toolbar öğeleri view değil, yerleşimini sistemin seçtiği tarifler.

## 4. `.task` içinde döngü: iptal ücretsiz geliyor

```swift
.task { await breathe() }

private func breathe() async {
    for step in BreathingSession.steps {
        cycle = step.cycle
        phase = step.phase
        do { try await Task.sleep(for: .seconds(step.phase.duration)) }
        catch { return }   // iptal
    }
    onFinish()
}
```

Parça 5'te `.task`'ı bir kez beklemek için kullanmıştık. Burada 15 saniyelik bir döngü yürütüyor.

- **İptal:** kullanıcı "Atla"ya basınca `step` değişiyor, `BreathingStep` ekrandan kalkıyor ve SwiftUI görevi **iptal ediyor**. `Task.sleep` iptal edilince hata fırlatıyor, `catch` ile çıkıyoruz. Böylece `onFinish()` ikinci kez çağrılmıyor. Ayrıca bir `Timer` tutup `invalidate()` etmek gerekmiyor.
- **Neden `PhaseAnimator` değil?** `PhaseAnimator` fazları kendi içinde tutuyor; dışarıdan "şu an hangi fazdasın?" diye soramıyorsun. Yazının Pofi ile aynı anda değişmesi için fazın **sahibi** biz olmalıydık. Bu yüzden Pofi'ye `phase:` parametresi ekledim: faz verilirse kendi ritmini bırakıp verilen fazı çiziyor (`.animation(phase.animation, value: phase)`).

Genel ilke: **bir durumu iki yer okuyacaksa, sahibi ortak parent olmalı.** "State'i yukarı taşı" (lifting state up).

## 5. Koşullu haptic: `sensoryFeedback(trigger:_:)`

```swift
// Yalnızca "Direndim"de
.sensoryFeedback(trigger: appeared) { _, isVisible in
    isVisible ? .cravingSaved(resisted: outcome.resisted) : nil
}

// Yalnızca sayı azalınca
.sensoryFeedback(.entryDeleted, trigger: logs.count) { old, new in new < old }
```

Parça 3'teki chip'te `.sensoryFeedback(.chipToggle, trigger: isSelected)` kullanmıştık: değer her değiştiğinde titreşir. İki koşullu biçimi daha var:

- **Closure `SensoryFeedback?` döndürür:** hangi titreşimin çalacağına sen karar verirsin; `nil` sessiz demek. "İçtim"de `cravingSaved` `nil` döndürüyor.
- **Sabit titreşim + `Bool` closure:** titreşim belli, sadece ne zaman çalacağına karar verirsin. Günlükte kayıt eklenince değil, yalnızca silinince.

UIKit karşılığı: `UINotificationFeedbackGenerator().notificationOccurred(.success)` ve elle `if`. SwiftUI'da bu kural view'ın tarifinin içinde, ayrı bir olay işleyicide değil.

## 6. Bölümlü `List` ve bölüm başına silme

```swift
ForEach(JournalSections.group(logs, date: \.date), id: \.day) { section in
    Section(JournalSections.title(for: section.day, now: context.date)) {
        ForEach(section.items) { log in … }
            .onDelete { offsets in delete(offsets, from: section.items) }
    }
}
```

**Tuzak:** `onDelete` **o `ForEach`'in** indekslerini verir. "Dün" bölümündeki ilk satırı sildiğinde `offsets` `[0]` gelir; bunu tüm `logs` dizisinde kullanırsan bugünün ilk kaydını silersin. Bu yüzden her bölümün `onDelete`'i kendi dizisini (`section.items`) kullanıyor ([JournalView.swift:85](Smokeless/Features/Journal/JournalView.swift:85)).

Gruplama saf bir fonksiyon (`group(_:date:calendar:)`, [JournalSections.swift:12](Smokeless/Core/JournalSections.swift:12)), takvimi parametre olarak alıyor. Testte saat dilimini İstanbul'a sabitleyip "23:59 dün, 00:01 bugün" sınırını kesin olarak denedim. `TimelineView(.everyMinute)` da gece yarısı geçince "Bugün" başlığının kendiliğinden "Dün"e dönmesini sağlıyor.

## 7. Yuvarlama da bir tasarım kararı

```swift
static let format = FloatingPointFormatStyle<Double>.Percent.percent
    .precision(.fractionLength(0))
    .rounded(rule: .down)
```

Biçimlendiricinin varsayılanı en yakına yuvarlamak: %99,6 → "%100". Ama "hedefe vardın" demek yanlış bir söz ([Progress.swift:115](Smokeless/DesignSystem/Components/Progress.swift:115)). Parça 5'teki "kalan süre" hatası da aynı türdendi.

Kural: **hedefe ilerleme aşağı yuvarlanır.** Ortalama gibi istatistikler (Direnme oranı) en yakına yuvarlanmaya devam ediyor, çünkü orada hedef yok.

## Pekiştirme (isteğe bağlı)

1. `BreathingStep`'teki `catch { return }`'ü silip yerine `try?` yazsaydık, "Atla"ya basınca ne olurdu?
2. Adım `switch`'ini `ZStack` yerine `Group` içine koysaydık geçişte ne değişirdi?
3. `FlowLayout`'ta çocuklara `.unspecified` yerine `proposal`'ı (önerilen genişliği) iletseydik uzun bir chip nasıl davranırdı? *(Parça 10'daki düzeltme bu sorunun cevabının bir kısmını kullanıyor; önce kendin düşün, sonra Bölüm 8, başlık 5'e bak.)*

**Mini görev (5 dk, Canvas):** [FlowLayout.swift](Smokeless/DesignSystem/Components/FlowLayout.swift) dosyasının altındaki "Akış düzeni" önizlemesinde önce `FlowLayout {` yerine `FlowLayout(spacing: 24, lineSpacing: 24) {` yaz, chip'lerin nasıl yeniden dizildiğine bak. Sonra `HStack {` yazıp farkı gör ve ⌘Z ile geri al.

---
---

# Bölüm 5: Parça 7 üzerinden SwiftUI (İstatistik, Hava kalitesi, Ayarlar)

**Bu parçada ne yapıldı:**
- İstatistik, Hava kalitesi ve Ayarlar yeni tasarım diline geçti.
- **Testler iki renk sorununu yakaladı:**
  - Hava kartını bandın rengiyle boyamak "Çok kötü" bandında ikincil yazıyı 4.38:1'e düşürüyordu. Kart nötr yapıldı; bant rengini yalnızca ikon karosu taşıyor.
  - Figma'nın `chart/1` ve `chart/5` renkleri açık modda beyaz kartta 2.85 ve 2.91:1 veriyor; grafik öğeleri için kural 3:1. Test 2.5 alt sınırla kilitlendi, karar sende.
- **Eski bir hata düzeldi:** özet kartları aralık seçicisine (7 gün / 30 gün / Tümü) tepki vermiyordu.
- **Grafikte gün seçmek uzun basış istiyor**, çünkü grafik bir ScrollView içinde. Alt başlık "basılı tut" diye düzeltildi. Seçim parmak kalkınca da duruyor, aynı güne tekrar basınca kalkıyor.

## Okuma rotası

1. [InsightsRules.swift:16](Smokeless/Core/InsightsRules.swift:16): `ChartSelection.day`: ham tarihi güne oturtan saf fonksiyon.
2. [InsightsRules.swift:33](Smokeless/Core/InsightsRules.swift:33): `PinnedSelection`: parmak kalkınca da duran seçim. [update](Smokeless/Core/InsightsRules.swift:41) içindeki kurala dikkat et: her hareketin **ilk** değeri karar veriyor.
3. [Motion.swift:146](Smokeless/DesignSystem/Motion/Motion.swift:146): `CardScrollTransition` ve [Motion.swift:152](Smokeless/DesignSystem/Motion/Motion.swift:152)'deki yerel kopya.
4. [InsightsView.swift:38](Smokeless/Features/Insights/InsightsView.swift:38): üç state: `chartsAppeared`, `rawSelection`, `pinned`.
5. [InsightsView.swift:116](Smokeless/Features/Insights/InsightsView.swift:116): `onChange(of: rawSelection)`, ham değeri saf tipe veriyor.
6. [InsightsView.swift:209](Smokeless/Features/Insights/InsightsView.swift:209) → [InsightsView.swift:216](Smokeless/Features/Insights/InsightsView.swift:216) → [InsightsView.swift:221](Smokeless/Features/Insights/InsightsView.swift:221): balon, seri renkleri, seçim ve titreşim.
7. [InsightsView.swift:272](Smokeless/Features/Insights/InsightsView.swift:272) ve [InsightsView.swift:286](Smokeless/Features/Insights/InsightsView.swift:286): sabit eksen ve `growCharts`.
8. [AirQualityView.swift:46](Smokeless/Features/AirQuality/AirQualityView.swift:46): skeleton ile yükleme; ardından [symbolEffect](Smokeless/Features/AirQuality/AirQualityView.swift:79), [AreaMark](Smokeless/Features/AirQuality/AirQualityView.swift:116), [task(id:)](Smokeless/Features/AirQuality/AirQualityView.swift:150).
9. [SettingsView.swift:70](Smokeless/Features/Settings/SettingsView.swift:70)–[SettingsView.swift:79](Smokeless/Features/Settings/SettingsView.swift:79): Form'u boyamak; [RowLabel](Smokeless/Features/Settings/SettingsView.swift:400) ve [stepperLabel](Smokeless/Features/Settings/SettingsView.swift:148).
10. [InsightsRulesTests.swift](SmokelessTests/InsightsRulesTests.swift:92): özellikle 2.5 sınırının gerekçesini yazan yorum.

## 1. `chartXSelection`: Charts dokunuşu senin yerine çeviriyor

UIKit'te bir grafikte parmağı izlemek için şunları yapardın: `UIPanGestureRecognizer` eklemek, `location(in:)` ile noktayı almak, sonra eksen ölçeğini tersine çevirip pikselden tarihe kendin hesaplamak. Swift Charts bunun tamamını tek modifier'a indiriyor:

```swift
.chartXSelection(value: $rawSelection)
```

Parmak nereye değerse Charts o x konumunu **veri biriminde** (burada `Date`) binding'e yazıyor. Bizim tarafta piksel hesabı yok.

Üç tuzak var, üçüne de bu parçada çarptık:

- **Değer ham geliyor.** 2 Aralık 12:04 gibi bir saat geliyor, "2 Aralık" gelmiyor. Çubuklar gün gün olduğu için [ChartSelection.day](Smokeless/Core/InsightsRules.swift:16) ile güne oturtuyoruz. Bunu ölçerek doğruladım: x=96 pt'de 3 Ara 00:09 geldi, gün sınırına tam oturuyor.
- **Parmak kalkınca değer `nil` oluyor.** Bu Apple'ın tasarımı: "sürüklerken göster" davranışı. Tek dokunuşla bilgi görmek isteyen kullanıcı için seçimi `@State` içinde ayrıca tutmak gerekiyor; [PinnedSelection](Smokeless/Core/InsightsRules.swift:33) bunu yapıyor. `onChange(of:) { old, new in }` iki değeri birden verdiği için hareketin başladığını `old == nil` ile anlıyoruz. UIKit'teki karşılığı `gesture.state == .began`.
- **ScrollView içinde seçim uzun basışla başlıyor.** Charts aksi hâlde dikey kaydırmayı yutardı. Bu yüzden UI metni "dokun" değil "basılı tut" demeli. Metin davranışı doğru anlatmalı.

Neden kuralı view'da değil, ayrı bir struct'ta yazdım? Çünkü "aynı güne tekrar basınca kalk, ama aynı hareket içinde parmak kayarsa geri gelme" gibi bir kenar durumu ekranda denemek zordu. Testte üç satır sürdü. Saf mantığı test edip view'ı ince tutmak, Parça 5'ten beri izlediğimiz desen.

## 2. Grafik detayları: seri renkleri, balon, sabit eksen

**`chartForegroundStyleScale`:** `foregroundStyle(by: .value("Sonuç", "Direndim"))` bir seri kimliği veriyor. Scale ise o kimliği renge eşliyor. Legend'ı Charts bu eşlemeden kendisi üretiyor. Tuzak: sözlükteki anahtar, mark'taki metinle **birebir** aynı olmalı. Bu yüzden [resistedLabel](Smokeless/Features/Insights/InsightsView.swift:170) tek yerde çözülüp iki yerde kullanılıyor. Biri `String(localized:)` olup diğeri ham metin kalırsa renk sessizce varsayılana döner, derleyici de uyarmaz.

**`annotation(overflowResolution:)`:** Bir mark'ın üstüne SwiftUI view'ı iliştiriyor. Bizde bu seçim balonu. `y: .disabled` balonun grafikten taşmasına izin veriyordu; ekranda kartın başlığının üstüne bindi. `.fit(to: .chart)` onu çizim alanının içinde tutuyor. UIKit'te bunun karşılığı popover'ın ekrana sığması için `permittedArrowDirections` ile uğraşmaktı.

**Büyüyerek gelme:** Fikir basit: `y: chartsAppeared ? değer : 0`, sonra `withAnimation`. Charts mark değerlerini kendisi interpolate ediyor. Asıl tuzak eksende:

- Veri 0'dayken Charts y eksenini veriye uydurur, yani 0…1 yapar.
- Değerler büyüdükçe eksen etiketleri de koşar.
- Sonuç olarak çubuk yerinde duruyormuş gibi görünür, büyüme hissi kaybolur.

Çözüm, domain'i gerçek veriden önceden sabitlemek: [chartXScale(domain:)](Smokeless/Features/Insights/InsightsView.swift:272) ve Hava kalitesinde [chartYScale](Smokeless/Features/AirQuality/AirQualityView.swift:140). Genel kural: **bir şeyi animasyonla değiştirirken referans çerçevesini sabit tut.**

> **Güncel not (Parça 10):** tetikleyici grafiğinin domain'ine %15 pay eklendi (`* 1.15`), çünkü en uzun çubuğun sağındaki sayı etiketi kartın dışına taşıyordu. Domain'i sabitlemek yalnızca animasyon için değil, etiketlere yer bırakmak için de işe yarıyor.

**`task(id:)`:** Hava kalitesinde grafik önce boş (skeleton) çiziliyor, veri sonra geliyor. Düz `.task` view ilk göründüğünde bir kez çalışır; o anda veri yoktu. `task(id: points.isEmpty)` ise id değişince görevi iptal edip yeniden başlatıyor. Böylece büyüme veri geldiği an tetikleniyor. Bunu "değeri izleyen async onChange" diye düşünebilirsin.

## 3. `scrollTransition`: kaydırma konumuna bağlı görünüm

```swift
content.scrollTransition(.interactive, axis: .vertical) { view, phase in
    view.opacity(phase.isIdentity ? 1 : 0.7)
}
```

- `phase` görünümün ekrandaki yerini söylüyor: `.topLeading` (üstten çıkıyor), `.identity` (tam görünür), `.bottomTrailing` (alttan giriyor).
- `.interactive`, efektin parmakla birlikte ilerlemesi demek. `.animated` ise eşiği geçince animasyonla zıplar.
- UIKit'te bunun için `scrollViewDidScroll` içinde her hücrenin `convert(_:to:)` ile konumunu hesaplayıp `transform` vermen gerekirdi.

**Tuzak:** Bu closure `@Sendable` ve SwiftUI onu ana thread dışında da çağırabilir. İçinde `reduceMotion`'ı (MainActor'a bağlı bir `@Environment` property'si) okuyunca Swift 6 uyardı. Çözüm: değeri closure'dan **önce** yerel bir sabite kopyalamak ([Motion.swift:152](Smokeless/DesignSystem/Motion/Motion.swift:152)). Closure artık `self`'i değil, sıradan bir `Bool` yakalıyor. Bu desen her `@Sendable` closure'da işine yarar.

Bir sınırlama: `scrollTransition`'ın closure'ı yalnızca görsel efekt alıyor (`VisualEffect`: opaklık, ölçek, ofset, blur). Layout'u değiştiremezsin. Bu iyi bir şey: kaydırırken düzen hiç zıplamıyor.

## 4. `symbolEffect`: SF Symbol'ün kendi animasyonları

`.symbolEffect(.breathe, options: .repeat(.continuous))` iOS 18 ile geldi. Sembol katmanlarıyla yavaşça "nefes alıyor". UIKit karşılığı `imageView.addSymbolEffect(.breathe)`. Bilmen gerekenler:

- **Yalnızca SF Symbol'lerde çalışır.** Bizim `IconTile` içi `Image(systemName:)` olduğu için efekt dışarıdan uygulanınca içeriye ulaşıyor. Environment gibi aşağı yayılıyor.
- **Reduce Motion'da sistem tekrar eden efektleri kendisi durduruyor.** Pofi'de elle `reduceMotion` kontrolü yapmıştık. Burada gerekmedi, çünkü bu sistemin kendi efekti.
- **Efekt türleri farklı işler için.** Parça 6'da chip için `.bounce` kullanmıştık: tek seferlik, "bir şey oldu". `.breathe` sürekli, "bu canlı veri". `.pulse` ve `.variableColor` "bekleniyor / yükleniyor" anlamına gelir. Efekti anlamına göre seç.

> **Güncel not (Parça 10):** Chip'teki tek seferlik `.bounce` artık Reduce Motion'da tetiklenmiyor; sayaç orada artmıyor. Sistemin tekrar eden efektleri kendisinin durdurmasına güvenmek bir şey; kendi tetiklediğimiz anlık hareketin kararını tasarım sisteminde vermek ayrı bir şey.

## 5. Form'u boyamak

Form (UIKit'te `UITableView(style: .insetGrouped)`) kendi gri zeminini getiriyor. Değiştirmek için üç modifier birlikte gerekiyor:

| Modifier | Ne yapar | UIKit karşılığı |
|---|---|---|
| `.scrollContentBackground(.hidden)` + `.background(.bgGrouped)` | Sistemin zeminini gizleyip bizimkini koyar | `tableView.backgroundColor` |
| `.listRowBackground(...)` | Satır kartının rengi | `cell.backgroundColor` |
| `.tint(.accentDefault)` | Toggle, Stepper, DatePicker ve butonların rengi | `window.tintColor` |

**`Group` hilesi:** `listRowBackground` satıra uygulanmalı, Form'a uygulanınca etkisi yok. Her section'a ayrı ayrı yazmak yerine hepsini bir `Group` içine aldım. `Group` görünür bir şey çizmiyor; modifier'ı içindeki her çocuğa dağıtıyor ([SettingsView.swift:70](Smokeless/Features/Settings/SettingsView.swift:70)).

**`Label` ile satır etiketi:** `Label { Text } icon: { IconTile }` kullandım, çünkü Form `Label`'ı tanıyor: ikon sütununu hizalıyor, separator'ı başlığın hizasından başlatıyor, VoiceOver yalnızca başlığı okuyor. Kendi HStack'imi kursaydım bunları elle yapmam gerekirdi.

**Tuzak:** Aynı `Label`'ı Stepper içindeki `LabeledContent`'e koyunca dikey dizildi; ikon başlığın üstüne çıktı. Kontrollerin etiketleri bağlama göre farklı stil alıyor. Orada düz bir HStack'e döndüm ([stepperLabel](Smokeless/Features/Settings/SettingsView.swift:148)). Ders: Form içinde bir bileşen beklenmedik görünüyorsa, üstündeki konteynerin stil verdiğini düşün.

> **Güncel not (Parça 10):** o HStack en büyük yazı boyutunda "Pak/ette" diye bölünüyordu. Şimdi `ViewThatFits(in: .horizontal)` içinde: yan yana sığmazsa değer başlığın altına iniyor. Bölüm 8, başlık 1.

## İstersen düşün

1. `PinnedSelection.update`'te `old == nil` yerine "`snapped` önceki günden farklı mı?" diye baksaydık, aynı güne ikinci basışta ne olurdu? Sürüklerken ne olurdu?
2. Tetikleyici grafiğinde `chartXScale(domain:)` satırını silsen, büyüme animasyonunda tam olarak ne görürdün? Neden?
3. Hava kartının zeminini bant tonuyla boyamak yerine yalnızca karoyu boyamak erişilebilirlik dışında hangi tasarım avantajını getiriyor? İpucu: altı bandın altısının da yan yana durduğunu düşün.

## 5 dakikalık Canvas görevi

[InsightsView.swift](Smokeless/Features/Insights/InsightsView.swift)'in önizlemesini Canvas'ta aç (Live mode).

1. [chartXScale satırını](Smokeless/Features/Insights/InsightsView.swift:272) geçici olarak yoruma al ve ekranı yeniden aç. Tetikleyici çubuklarının büyüyüşünü önceki hâliyle karşılaştır.
2. Haftalık grafikte `.opacity(... ? 1 : 0.35)` değerini 0.1 yap ve bir güne basılı tut. Vurgu daha güçlü mü, yoksa veri kayboluyor mu?
3. İkisini de geri al.

---
---

# Bölüm 6: Parça 8 üzerinden SwiftUI (Kutlama kartı)

**Bu parçada ne yapıldı:**
- Yeni bir kilometre taşına ulaşılınca Bugün'ün en üstünde **bir kez** kutlama kartı çıkıyor.
- **Hangi taş kutlanıyor?** En son geçilen taş, aynı bırakma için henüz kutlanmadıysa. Kullanıcı uygulamayı günlerce açmayıp arada birkaç taş geçtiyse yalnızca sonuncusu kutlanıyor; üst üste üç kart kutlamayı değersizleştirirdi.
- **Bırakma tarihi değişirse taşlar yeniden kutlanıyor.** Bu, yeniden başlamayı ve "Tüm ayarları sıfırla"yı da kapsıyor.
- **Kart:** Pofi / Celebrate, konfeti ve somut kazanç metni ("3 gün dumansız! … 60 sigara içmedin ve ₺225 biriktirdin."). 20 dakikalık taşta içilmeyen sigara 0 olduğu için orada yalnızca bedendeki değişim yazıyor.
- **Butonlar:** "Devam et" kartı kapatıyor, "Paylaş" sistemin paylaşım sayfasını açıyor.
- **Sayaçtaki Pofi de kutluyor:** Parça 5'ten beri eksik olan "yeni kilometre taşı" sinyali artık gerçekten geliyor.
- **Bildirim davranışı değişti:** kilometre taşı bildirimi eskiden tüm taşların listesini açıyordu, artık Bugün'e açılıyor ve kart orada bekliyor. Liste "Tümü"den bir dokunuş uzakta.

## Okuma rotası

1. [MilestoneCelebration.swift:14](Smokeless/Core/MilestoneCelebration.swift:14): `CelebrationRecord`: neden `RawRepresentable`? Ardından [matches](Smokeless/Core/MilestoneCelebration.swift:34).
2. [MilestoneCelebration.swift:51](Smokeless/Core/MilestoneCelebration.swift:51): `pending`: kuralın tamamı birkaç satır.
3. [Confetti.swift:24](Smokeless/DesignSystem/Components/Confetti.swift:24): Figma verisi; [delay](Smokeless/DesignSystem/Components/Confetti.swift:42); [position + parça başına animation](Smokeless/DesignSystem/Components/Confetti.swift:63).
4. [CelebrationCard.swift:67](Smokeless/Features/Today/CelebrationCard.swift:67): konfetinin `background`'da olması; [haptic](Smokeless/Features/Today/CelebrationCard.swift:72); [ShareLink](Smokeless/Features/Today/CelebrationCard.swift:53); [metin bileşimi](Smokeless/Features/Today/CelebrationCard.swift:32); [patlamayı başlatan görev](Smokeless/Features/Today/CelebrationCard.swift:92).
5. [TodayView.swift:74](Smokeless/Features/Today/TodayView.swift:74): opsiyonel `@AppStorage`; [kartın yeri](Smokeless/Features/Today/TodayView.swift:98); [kartı kapatan animasyonlu yazım](Smokeless/Features/Today/TodayView.swift:193).
6. [AppRouter.swift:128](Smokeless/Core/Navigation/AppRouter.swift:128): bildirimin yeni hedefi.
7. [CelebrationTests.swift](SmokelessTests/CelebrationTests.swift): en çok kural testleri kısmını oku.

## 1. `@AppStorage` + `RawRepresentable`: kendi tipini UserDefaults'a koymak

`@AppStorage` yalnızca `Bool`, `Int`, `Double`, `String`, `URL`, `Data` saklıyor. Ama bir kapı daha var: ham değeri `String` (ya da `Int`) olan **`RawRepresentable`** tipler. Tipin metne dönüşmeyi (`rawValue`) ve metinden geri gelmeyi (`init?(rawValue:)`) biliyorsa `@AppStorage` onu doğrudan saklıyor.

```swift
@AppStorage(StorageKey.celebratedMilestone) private var celebrationRecord: CelebrationRecord?
```

Neden iki ayrı anahtar (`celebratedQuitDate`, `celebratedID`) tutmadım?
- İki anahtar **iki ayrı yazım** demek. Biri yazılıp diğeri yazılmadan uygulama kapanırsa birbirine uymayan bir çift kalır.
- Tek metin (`"786574800|4"`) ya tamamen yazılır ya hiç yazılmaz.

UIKit'te bunu `UserDefaults.standard.set(record.rawValue, forKey:)` ile yazıp okurken elle `init?(rawValue:)` çağırırdın. Ayrıca değişikliği ekrana yansıtmak için `NotificationCenter` dinlerdin. `@AppStorage` ikisini de yapıyor: değer değişince view yeniden çiziliyor.

Üç tuzak var:
- **Opsiyonel tip:** "hiç kutlanmadı" durumunu `nil` ile ifade etmek, `-1` gibi sihirli sayılardan temiz. `@AppStorage`'ın opsiyonel `RawRepresentable` desteği var.
- **Bozuk veri:** `init?(rawValue:)` `nil` dönerse `@AppStorage` varsayılana, yani `nil`'e düşüyor. Uygulama çökmüyor, en kötü ihtimalle bir kutlama tekrar gösteriliyor. Testte `"abc|4"` bu yüzden var.
- **Kayan nokta karşılaştırması:** Tarihi `Double` saniye olarak saklasaydık, aynı tarih yuvarlama farkıyla "farklı" görünebilirdi. Tam sayıya yuvarlayıp öyle karşılaştırıyoruz ([matches](Smokeless/Core/MilestoneCelebration.swift:34)).

**Ne zaman `@AppStorage`, ne zaman SwiftData?** Burada "son kutlanan taş" tek bir değer ve geçmişi yok. Geçmişini sorgulamak isteseydik (hangi taş ne zaman kutlandı) SwiftData modeli olurdu. Faz 2'deki "tercih mi, kayıt mı?" ayrımının aynısı.

## 2. Durumdan türeyen görünüm: "kart ne zaman var?"

Kartı göstermek için `@State var showCelebration` **yok**. Kart şu ifadenin sonucu:

```swift
if let milestone = pendingCelebration(now: context.date) { CelebrationCard(...) }
```

Bu ifade üç girdiden türüyor: geçen süre, bırakma tarihi ve kayıt. "Devam et" kartı kapatmıyor; yalnızca **kaydı yazıyor**. Kayıt yazılınca `pending` `nil` dönüyor ve kart kendiliğinden kalkıyor. Bu SwiftUI'ın temel fikri: ekran durumun fonksiyonu, durumu değiştir, ekran takip etsin.

UIKit'te aynı işi `viewWillAppear`'da kontrol edip kartı `addSubview` ile eklemek, "Devam et"te `removeFromSuperview` çağırıp ayrıca UserDefaults'a yazmak şeklinde yapardın. Bunlar iki ayrı işlem ve unutulmaya açık. Taş uygulama açıkken geçilirse kartı göstermek için ayrıca bir timer gerekirdi. Bizde kart saniyelik `TimelineView` içinde olduğu için o saniye geldiğinde kendiliğinden beliriyor.

**Animasyonlu kaldırma:** Kartın kalkması bir durum değişikliğinin sonucu. Bu yüzden animasyonu durumu yazdığımız yerde, `withAnimation { celebrationRecord = ... }` ile veriyoruz ([TodayView.swift:193](Smokeless/Features/Today/TodayView.swift:193)). Karttaki `.transition(.pop)` "kalkarken nasıl kalkacağını" söylüyor, `withAnimation` ise "şimdi animasyonla değişiyor". İkisi birlikte çalışıyor: yalnız `.transition` animasyonsuz bir değişiklikte hiçbir şey yapmaz. Bu, yeni başlayanların en sık takıldığı noktalardan biri.

## 3. Olaydan sonra bir kez: `.task` + `sensoryFeedback(trigger:condition:)`

Kart açılınca konfeti bir kez patlamalı ve bir kez titreşim gelmeli. "Açılınca" SwiftUI'da bir olay değil, bir yaşam döngüsü. Bunu bir durum değişikliğine çevirdik:

1. `.task` kart göründüğünde çalışıyor ve kısa bekleyip `burst = true` yapıyor. `guard !burst` ikinci kez çalışmayı engelliyor.
2. Konfeti `burst` değerine bakıyor (`false` → merkezde ve görünmez, `true` → yerinde).
3. Titreşim de aynı değeri izliyor: `.sensoryFeedback(.milestone, trigger: burst) { _, new in new }`. Koşul closure'ı yalnızca `false → true` geçişinde titretiyor.

Bekleme neden var? Kart `.pop` geçişiyle büyürken konfeti de patlarsa iki animasyon birbirine karışıyor. Önce kart yerine oturuyor, sonra kutlama başlıyor. Reduce Motion'da beklemeye gerek yok.

UIKit karşılığı: `viewDidAppear` içinde `UINotificationFeedbackGenerator().notificationOccurred(.success)` çağırmak. Fark şu: SwiftUI'da haptic bir **değer değişikliğine** bağlı, bir çağrıya değil. Bu yüzden ekran yeniden çizilince tekrar titretmiyor; yalnızca değer değişince titretiyor.

## 4. Parça parça animasyon: `.animation(_, value:)` + `.delay`

Konfetide her parçanın kendi gecikmesi var:

```swift
.animation(.bouncy(duration: 0.5).delay(piece.delay), value: isBursting)
```

`.animation(_:value:)` yalnızca **kendisinden önce gelen** modifier'ları ve yalnızca `value` değişince animasyonla oynatıyor. `ForEach` içinde her parçaya farklı `delay` verince, tek bir `isBursting` değişikliği 10 ayrı zamanlamaya bölünüyor. UIKit'te bunu `UIView.animate(withDuration:delay:...)` ile 10 kez çağırarak yapardın.

İki önemli nokta:
- **Sıra önemli.** `.animation`, `.position`, `.scaleEffect` ve `.rotationEffect`'ten sonra geliyor, yani üçünü de kapsıyor. Ondan sonra eklenen bir modifier animasyonsuz değişirdi.
- **Bütçe testli.** Figma "kutlama ≤ 1,2 sn" diyor. Son parçanın gecikmesi + yay süresi = 0,36 + 0,5 = 0,86 sn. Biri ileride parça ekleyip bütçeyi aşarsa [confettiBudget](SmokelessTests/CelebrationTests.swift:72) testi kırılır. Bir tasarım kuralını teste çevirmenin güzel bir örneği.

Konfeti neden `Canvas` ya da `TimelineView` ile değil? 10 parça için düz view'lar yeterince hafif ve SwiftUI'ın animasyon sistemini (yay, gecikme, Reduce Motion) bedavaya kullanıyoruz. Yüzlerce parçalık sürekli bir yağmur isteseydik `Canvas` + `TimelineView(.animation)` doğru araç olurdu.

## 5. `ShareLink` ve `Text` içinde `Text`

- **`ShareLink(item: String)`** sistem paylaşım sayfasını açıyor; UIKit'teki `UIActivityViewController`'ı sunmanın tek satırlık karşılığı. `item` `Transferable` olan her şey olabilir: metin, URL, görsel. Parça 10'dan sonra kartın görüntüsünü paylaşmak istersek `ImageRenderer` ile view'ı görsele çevirip aynı `ShareLink`'e verebiliriz.
- **`Text("\(Text(milestone.title)) dumansız!")`:** `milestone.title` bir `LocalizedStringResource`. Onu `Text` içine `Text` olarak gömünce iki parça da yerelleştirilmiş kalıyor ve String Catalog'da tek anahtar oluyor: `"%@ dumansız!"`. Düz `String(localized:)` ile birleştirseydim çevirmen cümlenin yarısını görürdü. Kelime sırası dile göre değiştiği için **cümleler parça parça değil, yer tutucularla bütün olarak çevrilmeli.**

## İstersen düşün

1. Kullanıcı 2 hafta taşını kutlamadan uygulamayı silip yeniden yüklerse ne olur? Kayıt nerede kalır, kart yeniden gelir mi? Sence doğru davranış hangisi?
2. `CelebrationCard` içindeki `.task`'tan `guard !burst` satırını silseydik hangi durumda konfeti iki kez patlardı? İpucu: kart her saniye yeniden çiziliyor ama `.task` ne zaman yeniden çalışır?
3. Kartı Bugün'ün içine değil `.sheet` olarak gösterseydik hangi iyi ve kötü sonuçları olurdu? (Figma ikisine de izin veriyor.)

## 5 dakikalık Canvas görevi

[Confetti.swift](Smokeless/DesignSystem/Components/Confetti.swift)'in önizlemesini Live mode'da aç ve karta dokunarak patlatıp geri topla.

1. [stagger](Smokeless/DesignSystem/Components/Confetti.swift:39)'ı `0.04`'ten `0.15`'e çıkar ve tekrar patlat. Neyin değiştiğini hisset, sonra testi çalıştırıp bütçe testinin kırıldığını gör.
2. Geri al. Bu kez `.bouncy(...)` yerine `.easeOut(duration: 0.5)` yaz ve iki hissi karşılaştır.
3. İkisini de geri al.

---
---

# Bölüm 7: Parça 9 üzerinden SwiftUI (Uygulama ikonu)

**Bu parçada ne yapıldı:**
- Pofi'den üç ikon görünümü üretildi (Light, Dark, Tinted); her biri 1024 px ve saydamlık yok. Hepsi `AppIcon.appiconset`'e kondu.
- **İkon Figma'da değil, koddan çizildi** (Figma MCP limiti dolu). SwiftUI view'ı `AppIconArtwork`'ten PNG olarak üretiliyor. "Aday" ikon; Figma'ya aktarılması Faz 18'e kadar yapılabilir.
- **İki ayar yapıldı:**
  - Pofi ana ekranda küçük kaldığı için büyütüldü; şimdi karenin yaklaşık üçte ikisini kaplıyor.
  - Tinted'da Pofi'nin yer gölgesi bembeyaz bir leke oluyordu; o görünüm koyu şemada üretilerek düzeltildi.
- **Ana ekranda Dark ve Tinted ayrıca seçiliyor:** iOS 18'den beri bu iki ikon ana ekranın "Özelleştir" menüsünden seçiliyor; sistemi Dark'a almak yetmiyor. Bu yüzden ana ekranda yalnızca Light denendi, diğer iki PNG dosya olarak kontrol edildi.
- PLAN.md'deki Bakım listesinden "Uygulama ikonu yok" maddesi kapandı.

İkonu yeniden üretmek gerekirse (örneğin Pofi değişirse):

```bash
TEST_RUNNER_RENDER_APP_ICON="$PWD/Smokeless/Assets.xcassets/AppIcon.appiconset" xcodebuild test -project Smokeless.xcodeproj -scheme Smokeless -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:SmokelessTests/AppIconRenderTests
```

## Okuma rotası

1. [AppIconArtwork.swift:21](Smokeless/DesignSystem/Mascot/AppIconArtwork.swift:21): dosya başındaki yorum ve [satır](Smokeless/DesignSystem/Mascot/AppIconArtwork.swift:42)'daki boyut kararı.
2. [AppIconArtwork.swift:60](Smokeless/DesignSystem/Mascot/AppIconArtwork.swift:60) ve [AppIconArtwork.swift:68](Smokeless/DesignSystem/Mascot/AppIconArtwork.swift:68): Tinted zemin ve `TintedFigure`.
3. [AppIconRenderTests.swift:24](SmokelessTests/AppIconRenderTests.swift:24) → [AppIconRenderTests.swift:35](SmokelessTests/AppIconRenderTests.swift:35): ortam değişkeni ve koşullu test.
4. [AppIconRenderTests.swift:62](SmokelessTests/AppIconRenderTests.swift:62) → [AppIconRenderTests.swift:67](SmokelessTests/AppIconRenderTests.swift:67): şema seçimi, `scale`, `isOpaque`.
5. [AppIcon.appiconset/Contents.json](Smokeless/Assets.xcassets/AppIcon.appiconset/Contents.json): üç görünümün dosyalara bağlanışı.

## 1. `ImageRenderer`: SwiftUI view'ından piksel

`ImageRenderer(content: view)` bir view'ı ekrana koymadan çiziyor ve `uiImage` ya da `cgImage` olarak veriyor. UIKit'teki karşılığı `UIGraphicsImageRenderer` ile `view.drawHierarchy(in:afterScreenUpdates:)`; ama orada view'ın bir pencerede, layout'u yapılmış olması gerekirdi. Burada view hiçbir hiyerarşiye girmiyor.

Bilmen gereken ayarlar:
- **`scale`:** Varsayılan değer ekranın ölçeği (iPhone'da 3). Bizim 1024 pt'lik view'ımız 3072 px çıkardı. İkon tam 1024 px olmalı, bu yüzden `scale = 1`. Testin ilk kontrolü (`size == 1024`, `scale == 1`) bu hatayı yakalamak için var.
- **`isOpaque`:** App Store ikonunda alfa kanalı istemiyor; alfa varsa yükleme reddediliyor. `isOpaque = true` PNG'yi alfasız üretiyor (`sips` ile "hasAlpha: no" diye doğruladım).
- **Environment:** Çizilen view, uygulamanın environment'ını almıyor; ne verirsen o. `.environment(\.colorScheme, .dark)` diyerek aynı view'dan Dark ikonu ürettik. Asset kataloğundaki renkler ("Any / Dark" çiftleri) buna göre kendiliğinden çözülüyor. Sabit `Color(red:…)` kullansaydık iki ayrı çizim gerekirdi.
- **Neler çalışmaz:** `ImageRenderer` tek bir kare çiziyor: animasyon, `TimelineView` ilerlemesi ve `.task` yok. O yüzden `Pofi(breathes: false)` verdik. `UIViewRepresentable` ile sarılmış UIKit view'ları (harita, web view) da boş çıkar.

İkonu neden elle çizip PNG olarak saklamadık da koddan ürettik? Tek doğruluk kaynağı: Pofi'nin çizimi değişirse ikon da aynı koddan yeniden üretilir, iki kopya birbirinden ayrışmaz. Aynı fikirle ileride kutlama kartını `ImageRenderer` ile görsele çevirip `ShareLink`'e verebiliriz.

> **Güncel not (Parça 10):** bu "tek doğruluk kaynağı" kararı gerçekten işe yaradı. Pofi'nin Dark'taki lob çatlağı düzeltilince ikonlar aynı komutla yeniden üretildi; elle düzeltilecek ayrı bir PNG yoktu.

## 2. Koşullu test: `.enabled(if:)` ve `TEST_RUNNER_`

PNG'yi diske yazan bir test her koşuda çalışsa, dosyaları sürekli yeniden yazar ve git'te gereksiz değişiklik gösterirdi. Swift Testing'in trait'i bunu çözüyor:

```swift
@Test("…", .enabled(if: outputDirectory != nil))
```

Koşul sağlanmazsa test **atlanıyor**; çıktıda `➜ … skipped` diye görünüyor, başarısız sayılmıyor. Değeri ortam değişkeninden aldık. `xcodebuild`'e verilen değişkenler test sürecine kendiliğinden geçmiyor; `TEST_RUNNER_` öneki geçirme yolu. Süreç değişkeni öneksiz `RENDER_APP_ICON` olarak görüyor.

**Tuzak:** Trait'teki koşul `@Sendable` bir closure'da değerlendiriliyor. Suite `@MainActor` olduğu için `static let` de MainActor'a bağlı sayıldı ve derleyici reddetti. `nonisolated static let` ile çözdük. Bu, Parça 7'deki `scrollTransition` uyarısıyla aynı aile: **`@Sendable` closure'lar MainActor'daki şeyleri doğrudan okuyamaz.**

## 3. İkonun üç yüzü (iOS 18+)

`Contents.json`'da tek 1024 px yuvası üç görünümle tanımlı:

| Görünüm | Ne bekleniyor | Bizim çözüm |
|---|---|---|
| Any (Light) | Opak, tam dolu kare | Nane degrade + dekor dairesi + Pofi |
| Dark | Koyu zemin; parlak ikonların gece göz yormaması için | Aynı view, `colorScheme = .dark` |
| Tinted | Sistem **parlaklığı** okuyup kullanıcının rengine boyuyor | Siyah zemin, gri tonlu ve aydınlatılmış Pofi |

Tinted'da renk bilgisi atılıyor, yalnızca açıklık kalıyor. Bu yüzden:
- Arka plan siyah olmalı; parlak bir zemin bütün ikonu tek renk bir kareye çevirir.
- Önemli şekil en parlak yer olmalı. Pembe tonlar gri tona çevrilince orta griye düştüğü için `.brightness` ve `.contrast` ekledik.
- İstenmeyen parlak yerler en çok dikkat çeken yer olur. Yer gölgesi tam bu yüzden düzeltildi.

**Köşeler:** Kare çizdik, yuvarlatmayı sistem yapıyor. Squircle maskesi köşeleri kestiği için önemli öğeler kenardan uzak durmalı. Önizlemede `clipShape(.rect(cornerRadius:style: .continuous))` ile maskeyi taklit ettik; `.continuous` Apple'ın yumuşak köşesi.

**İleride:** iOS 26 ile Xcode, Icon Composer'ın `.icon` biçimini destekliyor. İkonu katmanlara ayırıyorsun (zemin, Pofi, parıltı) ve sistem Liquid Glass ışığını, Dark/Tinted türetmeyi kendisi yapıyor. Bunun için katmanların ayrı çizilmesi gerekiyor; Figma tarafı açılınca, Faz 18'den önce değerlendirmeye değer.

## İstersen düşün

1. `renderer.scale = 1` satırını silseydik test ne derdi, App Store ne derdi?
2. Dark ikonu ayrı bir view olarak değil de aynı view'a `colorScheme` vererek üretmenin, ileride renk token'ları değişirse sağladığı avantaj ne?
3. Tinted'da Pofi'nin göz bebekleri siyah, zemin de siyah. Kullanıcı ikonu turuncuya boyadığında gözler görünür mü? Neden?

## 5 dakikalık Canvas görevi

[AppIconArtwork.swift](Smokeless/DesignSystem/Mascot/AppIconArtwork.swift)'in "Light · Dark · Tinted" önizlemesini aç.

1. [Bu satırdaki](Smokeless/DesignSystem/Mascot/AppIconArtwork.swift:42) `860`'ı önce `700`, sonra `980` yap. Üç boyutun 180 pt'lik karede nasıl durduğunu karşılaştır; 980'de squircle köşelerinin neyi kestiğine bak.
2. `TintedFigure`'daki `.brightness(0.18)` değerini `0` yap ve Tinted önizlemesinde farkı gör.
3. İkisini de geri al.

---
---

# Bölüm 8: Parça 10 üzerinden SwiftUI (Doğrulama: büyük yazı, Reduce Motion, VoiceOver)

**Bu parçada ne yapıldı:**
- Simülatörde en büyük yazı boyutu (AX5), Reduce Motion ve VoiceOver kontrolleri yapıldı; bulunan sorunlar düzeltildi.
- **Logger formu ekrandan taşıyordu:** "Yemek sonrası" chip'i ekrandan genişti, form kenar boşluğunu kaybedip ekran kenarına dayanıyordu. Sebep `FlowLayout`'taydı; artık taşan chip satır genişliğinde yeniden ölçülüyor ve yazısı alt satıra iniyor.
- **Kelimeler harf harf bölünüyordu:** "Şidde/t", "Dire/nd/im", "Pak/ette". Günlük satırı, Direndim/İçtim butonları ve Ayarlar'daki stepper satırı artık büyük yazıda alt alta diziliyor.
- **Grafik etiketleri üst üste biniyordu:** gün adları birbirine giriyor, "80" gibi değerler kartın dışına çıkıyordu. Grafik içindeki yazılar artık belli bir boyutta duruyor.
- **Chip'teki ikon zıplaması Reduce Motion'da da oynuyordu:** artık kapalı.
- **Reduce Motion simülatörde denendi:** nefes ekranında Pofi durağan kalıyor, yazı sayacı çalışmaya devam ediyor.
- **Düzeltilen bir yanlışım:** Parça 10'da "VoiceOver boş durumdaki illüstrasyonun dosya adını okuyabiliyordu" deyip `EmptyState`'e `.accessibilityHidden(true)` eklemiştim. Bu yanlıştı: spot illüstrasyonlar zaten `Image(decorative:)` init'inden geçiyor ve VoiceOver'da okunmuyordu. Gereksiz modifier'ı ve yorumu geri aldım, PLAN.md'deki notu düzelttim. Ayrıntısı başlık 6'da; oradaki ders, bu hatanın kendisi.

## Okuma rotası

1. [FlowLayout.swift:46](Smokeless/DesignSystem/Components/FlowLayout.swift:46): taşan chip'i yeniden ölçen `measure`.
2. [JournalView.swift:213](Smokeless/Features/Journal/JournalView.swift:213): `AnyLayout` ile yan yana / alt alta geçen satır.
3. [CravingLoggerView.swift:90](Smokeless/Features/Journal/CravingLoggerView.swift:90): büyük yazıda Pofi'nin gizlenmesi. [CravingLoggerView.swift:112](Smokeless/Features/Journal/CravingLoggerView.swift:112): sonuç butonlarının düzeni.
4. [CounterCard.swift:28](Smokeless/Features/Today/CounterCard.swift:28) ve [SettingsView.swift:153](Smokeless/Features/Settings/SettingsView.swift:153): `ViewThatFits`.
5. [DS.swift:104](Smokeless/DesignSystem/Tokens/DS.swift:104): `chartTextMax` token'ı. [CravingButton.swift:29](Smokeless/DesignSystem/CravingButton.swift:29): aynı sınırlama, başka bir eşikle.
6. [SpotIllustration.swift:37](Smokeless/DesignSystem/Mascot/SpotIllustration.swift:37): spot illüstrasyonları baştan süs yapan init (başlık 6). [Chip.swift:75](Smokeless/DesignSystem/Components/Chip.swift:75): Reduce Motion kontrolü.
7. [Pofi.swift:138](Smokeless/DesignSystem/Mascot/Pofi.swift:138): Dark moddaki çatlağı kapatan arka dolgu.

Bu parçanın konusu: **büyük yazıya uyum sağlayan düzen** ve erişilebilirliği tek yerde tutmak.

## 1. `ViewThatFits`: "sığan ilkini göster" (ikinci tur)

`ViewThatFits`'i Bölüm 3, başlık 3'te ideal boyut ve `minimumScaleFactor` farkıyla görmüştük. Burada aynı araç, en büyük yazı boyutunda ortaya çıkan yeni tuzaklarla geri geliyor.

Ona birkaç alternatif verirsin; SwiftUI sırayla dener ve verilen genişliğe sığan **ilkini** gösterir. Sayaç kartındaki "Sıradaki" başlığı önce yan yana deneniyor, sığmazsa alt alta düzene geçiyor. Ayarlar'daki stepper satırı da aynı yolla çözüldü: önce "etiket + boşluk + sayı" yan yana deneniyor, sığmazsa sayı etiketin altına iniyor ([stepperLabel](Smokeless/Features/Settings/SettingsView.swift:153)).

- **UIKit karşılığı:** `traitCollectionDidChange` içinde `UIStackView.axis`'i elle değiştirmek, ya da metni ölçüp karar vermek. Burada ölçümü framework yapıyor.
- **Tuzak 1:** `ViewThatFits` her seçeneğin *ideal* boyutuna bakar. Satır sarabilen bir `Text` ideal hâlinde tek satırdır; bu yüzden "sığmıyor" kararı doğru verilir. Ama seçeneklerin hiçbiri sığmazsa `ViewThatFits` **son seçeneği yine de gösterir**. Yani son seçenek "her zaman sığan" seçenek gibi davranır ve ne olursa olsun kabul edilebilir olmalı. Metni `lineLimit` ile tek satıra kilitleyip sona koyarsan, sığmadığında kırpılmış hâliyle görünür. Son seçeneğe, satır sarabilen en güvenli düzeni koy.
- **Tuzak 2:** `in: .horizontal` vermezsen dikey sığmayı da kontrol eder; ScrollView içinde beklenmedik sonuçlar çıkar.

## 2. `AnyLayout`: aynı çocuklar, farklı düzen

`ViewThatFits` *farklı görünümler* arasında seçer. `AnyLayout` ise **aynı görünümleri** farklı bir `Layout`'a (`HStackLayout` / `VStackLayout`) verir:

```swift
private var layout: AnyLayout {
    dynamicTypeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
        : AnyLayout(HStackLayout(spacing: DS.Space.sm))
}

var body: some View {
    layout { … }
}
```

Bunun iki önemli sonucu var:
- Görünümlerin kimliği korunur: Chip'in `@State`'i, ikonun zıplama sayacı sıfırlanmaz.
- Düzen değişimi animasyonla olur; görünümler yerlerine kayar.

`if büyükYazı { VStack {…} } else { HStack {…} }` yazsaydık, SwiftUI bunları iki ayrı görünüm ağacı sayardı. State sıfırlanır, geçiş de bir solup belirme olurdu. Bu, Bölüm 1, başlık 7'deki "kimlik" konusunun düzen tarafındaki yansıması.

- **UIKit karşılığı:** `UIStackView.axis = .vertical` (aynı arranged subview'lar, farklı eksen). `AnyLayout` bunun SwiftUI hâli.
- **Ne zaman hangisi?** Kararı bir koşul veriyorsa (`isAccessibilitySize`) `AnyLayout` kullan. Karar "sığıyor mu?" ise `ViewThatFits` kullan.

## 3. `@Environment(\.dynamicTypeSize)` ve `isAccessibilitySize`

Kullanıcının yazı boyutu bir environment değeri. `isAccessibilitySize`, değer AX1–AX5 aralığındaysa `true` döner. Logger'da bunu "süs Pofi'yi gizle" kararı için kullandık. Apple'ın önerisi de bu: büyük yazıda dekoru çıkar, yeri içeriğe ver.

- **UIKit karşılığı:** `traitCollection.preferredContentSizeCategory.isAccessibilityCategory`.

## 4. `.dynamicTypeSize(...üstSınır)`: büyümeyi sınırlamak

Bu modifier alt ağaçtaki yazının belli bir boyutun üstüne çıkmasını engeller; aralık (`...xxxLarge`) parametresi alır. İki yerde, iki farklı gerekçeyle kullandık:
- **Grafikler (`chartTextMax`):** eksen etiketleri sabit genişlikteki sütunlara sıkışık. Veri kaybolmuyor, çünkü VoiceOver her çubuğu `accessibilityLabel` / `accessibilityValue` ile ayrıca okuyor.
- **"İstek geldi" kapsülü:** sistem bar'ına gömülü, yüksekliği sabit.

**Tuzak:** bu bir kaçış yolu, varsayılan değil. Okunması gereken metinde (başlık, açıklama) kullanma; yalnızca boyutu fiziksel olarak sınırlı yerlerde kullan. Değeri bir token'a bağladık ki her yerde aynı sınır geçerli olsun.

Küçük bir derleme notu: `DynamicTypeSize` SwiftUI'da tanımlı. `DS.swift` önceden yalnızca `CoreGraphics` import ediyordu; token'ı eklemek için import'u `SwiftUI` yapmak gerekti.

## 5. `Layout` protokolünde yeniden ölçme (`ProposedViewSize`)

Bölüm 4, başlık 1'de `FlowLayout`'u "çocuğa ne kadar istersin diye sor" mantığıyla yazmıştık (`.unspecified`). Bu yöntem, çocuk satırdan genişse bozuluyordu: layout o genişliği olduğu gibi raporlayınca üstteki VStack ekrandan genişledi ve kenar boşlukları "kayboldu". Çözüm iki aşamalı soru:

1. Önce `.unspecified` ile sor: "rahat hâlinde ne kadar istersin?"
2. Cevap satırdan genişse `ProposedViewSize(width: maxWidth, height: nil)` ile tekrar sor: "bu genişlikte kalırsan ne kadar yükseklik istersin?"

```swift
private func measure(_ subviews: Subviews, maxWidth: CGFloat) -> [CGSize] {
    subviews.map { subview in
        let ideal = subview.sizeThatFits(.unspecified)
        guard ideal.width > maxWidth else { return ideal }
        return subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
    }
}
```

`Text` ikinci soruya satırı sararak cevap verir. `sizeThatFits` ve `placeSubviews` ikisi de aynı `measure`'ı kullanıyor; iki fonksiyon farklı ölçseydi hesaplanan yükseklik ile yerleşim birbirini tutmazdı.

- **UIKit karşılığı:** `systemLayoutSizeFitting(_:withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)`.
- **Ders:** özel bir `Layout` yazdığında, verilen öneriden büyük bir boyut raporlamak bütün ebeveyn zincirini bozar.

## 6. Dekoratif görsel: `Image(decorative:)` ve `accessibilityHidden` (düzeltilmiş)

**Parça 10'da yanlış anlattığım kısım.** `EmptyState` içindeki spot illüstrasyonun VoiceOver'da asset adını okuduğunu sanıp `.accessibilityHidden(true)` ekledim. Kontrol edince yanlış olduğu çıktı: `EmptyState`, `Image(spot)` diyor ve bu bizim yazdığımız init'e gidiyor:

```swift
extension Image {
    init(_ spot: SpotIllustration) {
        self.init(decorative: spot.assetName)
    }
}
```

Görsel daha oluşturulurken süs olarak işaretli ([SpotIllustration.swift:37](Smokeless/DesignSystem/Mascot/SpotIllustration.swift:37)). Bunu Bölüm 2, başlık 5'te zaten görmüştük. Eklediğim modifier zararsızdı ama gereksizdi; yorumu da yanlış bilgi veriyordu. İkisini geri aldım.

Doğru tablo şu:
- **Ada göre oluşturulan görsel** (`Image("spotJournal")` ya da asset sembolüyle `Image(.spotJournal)`) varsayılan olarak VoiceOver'a açıktır ve etiket olarak asset adını okuyabilir.
- **`Image(decorative:)`** görseli oluşturulduğu anda süs yapar. VoiceOver onu hiç görmez. Görselin kendisi süsse en temiz yol bu: kararı görselin doğduğu yerde verir, kullanan her ekran bedavaya alır.
- **`.accessibilityHidden(true)`** bir view'ı ve **bütün alt ağacını** VoiceOver'dan gizler. Görsel olmayan ya da birden çok parçadan oluşan süsler için: Pofi bir `Image` değil, `Shape`'lerden oluşan bir view, bu yüzden onda bu modifier var. IconTile'daki ikon da öyle.
- **UIKit karşılığı:** ikisi de `isAccessibilityElement = false`; alt ağacı gizlemek için `accessibilityElementsHidden = true`.

**Asıl ders:** bir sorunu "düzeltmeden" önce, view'ın nasıl oluşturulduğuna bak. `Image(spot)` gibi bir çağrı, sistemin init'i değil bizim extension'ımız olabilir. Xcode'da çağrının üstüne ⌘ tıklayıp "Jump to Definition" demek, burada beş saniyede doğru cevabı verirdi. VoiceOver'ı simülatörde gerçekten açıp dinlemek de bu tür varsayımları yakalar; açık kalanlar listesinde bu yüzden var.

## 7. Reduce Motion'ı merkezde tutmak

Denetimde Reduce Motion'ı okumayan dosyalar çıktı, ama çoğu sorun değildi. Hareket `MotionEffect`, `MotionTransition` ve `NumericRoll` içinde tanımlı ve hepsi `accessibilityReduceMotion` okuyor ([Motion.swift:58](Smokeless/DesignSystem/Motion/Motion.swift:58)). Ekranlar yalnızca `.rise` / `.pop` diyor, sade hâli otomatik geliyor. Tek dağınık nokta Chip'teki `symbolEffect` idi:

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
…
if selected && !reduceMotion { bounces += 1 }
```

- **Ders:** erişilebilirlik kuralını her ekrana ayrı ayrı yazma; bir kez, tasarım sisteminde yaz.

## Faz 10'un özeti (Parça 1–10)

- **Token'lar:** renk (Any/Dark), Typography, `DS.Space` / `Radius` / `Layout` / `Motion`, Elevation, Tone, IntensityColor.
- **Bileşenler:** IconTile, StatCard, Badge, Chip, Banner, EmptyState, Progress, IntensitySlider, FlowLayout, Confetti, Skeleton, Pressable.
- **Maskot:** Pofi (`Shape`/`Path`, nefes fazları, ruh hâlleri), spot illüstrasyonlar, koddan üretilen uygulama ikonu (Light/Dark/Tinted).
- **Ekranlar:** Bugün (sayaç kartı, kutlama kartı, foto, motivasyon), İstek akışı (nefes → form → sonuç), Günlük, İstatistik (Charts, basılı tutarak seçim), Hava kalitesi, Ayarlar.
- **Doğrulama:** Light/Dark, AX5, Reduce Motion, VoiceOver (kod üzerinden), kontrast testleri.

## Açık kalanlar

**Simülatörde yapılamayanlar:**
- **Haptic'ler:** gerçek cihaz gerekiyor.
- **iOS 18 görünümü:** simülatörde iOS 18 runtime yok. İndirmesi birkaç GB; istersen indiririm.
- **Skeleton'ın 300 ms kuralı:** yavaş ağ koşulunda (Network Link Conditioner) görülmesi gerekiyor.
- **Ana ekranda Dark/Tinted ikon:** ikonlar dosya olarak kontrol edildi, ana ekranda denenmedi.
- **VoiceOver ile elle gezinme:** yalnızca kod üzerinden incelendi. Başlık 6'daki yanlış alarm, bunun neden gerekli olduğunu gösteriyor.

**Senin kararın:** chart1/chart5 renklerinin Light moddaki kontrastı 2.85 ve 2.91; grafikler için hedef 3:1. Figma'daki token'ları biraz koyulaştırmak bunu çözer.

## İstersen düşün

1. Günlük satırında `AnyLayout` yerine `if/else` ile iki ayrı stack yazsaydık, AX boyutuna geçerken satırdaki hangi state'ler sıfırlanırdı ve geçiş nasıl görünürdü?
2. `ViewThatFits`'in son seçeneği neden her zaman "sığan" seçenek olarak kabul edilir? Bu bizim stepper satırında bir risk mi?
3. `FlowLayout` içinde `sizeThatFits` önerilen genişlikten büyük bir boyut döndürseydi, ScrollView'daki VStack ve onun `.padding(.horizontal)`'ı neden "kaybolmuş" gibi görünürdü?

## 5 dakikalık Canvas görevi

[JournalView.swift](Smokeless/Features/Journal/JournalView.swift:249)'in en altındaki `#Preview`'a `.environment(\.dynamicTypeSize, .accessibility3)` ekle ve Canvas'ta satırın alt alta dizildiğini gör. Sonra değeri `.xxxLarge` yap: satır tekrar yan yana dönmeli, çünkü `isAccessibilitySize` yalnızca AX1–AX5 için `true`. İstersen Canvas'ın alt çubuğundaki "Variants → Dynamic Type Variants" ile tüm boyutları yan yana karşılaştır.

---
---

# Bölüm 9: Tamamlayıcı (yeni yazıldı)

Bu bölüm parça derslerinde yoktu. PLAN.md'deki Faz 10 konu listesinde olup derslerde yalnızca geçerken anılan ya da hiç işlenmeyen yedi başlığı topluyor. Hepsi kodda zaten var ve çalışıyor; burada "neden böyle?" sorusunu cevaplıyoruz. Önceki bölümlerde anlatılanı tekrar etmiyorum, yalnızca bağlantı veriyorum.

## Okuma rotası (~15 dk)

1. [accentDefault.colorset/Contents.json](Smokeless/Assets.xcassets/DesignSystem/accentDefault.colorset/Contents.json): bir rengin Any/Dark çifti.
2. [Typography.swift:19](Smokeless/DesignSystem/Tokens/Typography.swift:19): Rounded stiller; ardından [`_size` ile kurulan `@ScaledMetric`](Smokeless/DesignSystem/Tokens/Typography.swift:64).
3. [Elevation.swift:32](Smokeless/DesignSystem/Tokens/Elevation.swift:32): iki gölgeli seviye; [Dark'ta gölgenin kapanışı](Smokeless/DesignSystem/Tokens/Elevation.swift:69).
4. [Motion.swift:20](Smokeless/DesignSystem/Motion/Motion.swift:20): üç yay ve kullanım kuralları.
5. [Motion.swift:95](Smokeless/DesignSystem/Motion/Motion.swift:95) → [static üye extension'ı](Smokeless/DesignSystem/Motion/Motion.swift:108).
6. [TodayView.swift:20](Smokeless/Features/Today/TodayView.swift:20) → [TodayView.swift:253](Smokeless/Features/Today/TodayView.swift:253) → [TodayView.swift:319](Smokeless/Features/Today/TodayView.swift:319): zoom geçişinin üç parçası.
7. [EmptyState.swift:47](Smokeless/DesignSystem/Components/EmptyState.swift:47) ve [JournalView.swift:189](Smokeless/Features/Journal/JournalView.swift:189): `ContentUnavailableView`'ın iki kullanımı.

## A) Asset Catalog renkleri ve üretilen renk sembolleri

Figma'daki 49 semantic renk, Asset Catalog'da birer `.colorset` olarak duruyor. Her birinin `Contents.json`'ında iki kayıt var:

```json
{ "color": { "components": { "red": "0x0B", "green": "0x84", "blue": "0x59" } }, "idiom": "universal" },
{ "appearances": [ { "appearance": "luminosity", "value": "dark" } ],
  "color": { "components": { "red": "0x3C", "green": "0xC8", "blue": "0x91" } }, "idiom": "universal" }
```

İlki "Any" (Light), ikincisi Dark. Kodda tek bir isim var, hangi değerin çizileceğine sistem karar veriyor.

**Sembolleri kim üretiyor?** Projede `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES` ayarı açık. Xcode, kataloğdaki her renk için bir `ColorResource` sabiti ve `Color` / `ShapeStyle` uzantıları üretiyor. Bu yüzden şunları yazabiliyoruz:

```swift
Color.accentDefault
.foregroundStyle(.labelSecondary)
.fill(.bgGroupedSecondary)
```

- **Neden string değil?** `Color("accentDefalt")` gibi bir yazım hatası derlenir; çalışırken renk bulunamaz ve konsola bir uyarı düşer. Sembolde aynı hata **derleme hatasıdır**. Figma'da bir token silinip kataloğdan da kalkarsa, onu kullanan her satır kırmızıya döner.
- **`Color` bir RGB değeri değil, bir tarif.** `Color.accentDefault` henüz hiçbir renk değil; çizileceği environment'a bakıp çözülüyor. Bölüm 1, başlık 6'daki `Color.resolve(in:)` ve Bölüm 7, başlık 1'deki "Dark ikonu aynı view'dan üretmek" bu yüzden mümkün.
- **Görsellerde de aynısı:** spot illüstrasyonların Dark SVG'leri de aynı `luminosity: dark` kaydıyla bağlı (Bölüm 2, başlık 5'teki güncel not).

**UIKit karşılığı:** `UIColor(named:)` ya da üretilen `UIColor.accentDefault`. Dark değeri `traitCollection`'a göre çözülür; elle çözmek için `resolvedColor(with:)`. Koddan dinamik renk yazmak için `UIColor { traits in … }`.

**Tuzaklar:**
- **Tek bir sabit renk bile Dark'ı bozar.** Kodun bir yerinde `Color(red:…)` ile token dışı renk kullanırsan o yer Dark'ta değişmez. Gölgedeki `ink` rengi bilinçli bir istisna, yorumuyla birlikte (bkz. C).
- **Kataloğun bir de "High Contrast" görünümü var** (`appearance: contrast`). Şu an kullanmıyoruz; "Kontrastı Artır" açık kullanıcılar için ileride eklenebilir.

## B) Rounded tipografi ve `@ScaledMetric`'i init'te kurmak

İki ayrı yol kullanıyoruz:

**1. Bir sistem text style'ına bağlı Rounded fontlar:**

```swift
static let roundedTitle = Font.system(.title, design: .rounded, weight: .heavy)
```

`.title` gibi bir text style'a bağlı olduğu için Dynamic Type ile kendiliğinden büyüyor. Figma'daki "Rounded/Title · 28" bu.

**2. Sistemde karşılığı olmayan iki büyük boyut (sayaç 64, ekran başlığı 40):** Bunlar için text style yok. `.system(size: 64)` ise sabit bir boyut ve Dynamic Type'ı yok sayar. Çözüm `@ScaledMetric`: Bölüm 1, başlık 9e'de gördüğümüz gibi sabit bir sayıyı yazı boyutu ayarıyla ölçekliyor. Burada yeni olan, onun **init'te** kurulması:

```swift
private struct RoundedDisplayFont: ViewModifier {
    let style: RoundedDisplayStyle
    @ScaledMetric private var size: CGFloat

    init(style: RoundedDisplayStyle) {
        self.style = style
        _size = ScaledMetric(wrappedValue: style.baseSize, relativeTo: .largeTitle)
    }
}
```

- **Neden `_size`?** `@ScaledMetric(relativeTo: .largeTitle) var size = 64` yazınca başlangıç değeri sabit olmak zorunda. Bizde değer `style`'a bağlı (64 ya da 40) ve `style` ancak init'te belli. Property wrapper'ın asıl deposu alt çizgili `_size`; init içinde onu doğrudan kurmak, "değeri çalışma zamanında seç" demenin yolu. Bu kural bütün property wrapper'lar için geçerli: `_state = State(initialValue:)` da aynı kalıp.
- **`relativeTo: .largeTitle`:** hangi text style'ın büyüme eğrisini izleyeceğini söylüyor. Büyük boyutlar küçüklerden daha yavaş büyür; `.largeTitle` eğrisi 64 pt'yi en büyük boyutta makul tutuyor.
- **`.monospacedDigit()`:** saniye değişince rakamların genişliği oynamasın, metin zıplamasın. Saniyelik sayaçta bunu unutursan sayı her saniye sağa sola kayar.
- **`.tracking(-0.5)`:** Figma'daki harf aralığı. `kerning` yalnızca harf çiftleri arasını değiştirir; `tracking` bütün metne uygulanır ve ligatürleri bozmaz.

**UIKit karşılığı:** `UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: UIFont.systemFont(ofSize: 64, weight: .heavy))` ve label'da `adjustsFontForContentSizeCategory = true`. Rounded için `UIFontDescriptor.withDesign(.rounded)`.

**Tuzak:** `@ScaledMetric`'li 64 pt'lik sayaç, AX5'te ekrana sığmayacak kadar büyür. Bunu fontla değil yerleşimle çözdük: `ViewThatFits` ve `minimumScaleFactor` (Bölüm 3, başlık 3). Fontu `.dynamicTypeSize(...)` ile sınırlamak (Bölüm 8, başlık 4) okunması gereken bir metinde doğru değil.

> **Küçük bir not:** `Typography.swift`'in başlık yorumu hâlâ "Untitled.swift" diyor; dosya Xcode'da isimsiz oluşturulup sonra adlandırılmış. Derlemeye etkisi yok, istersen bir sonraki dokunuşta düzeltirim.

## C) Gölge token'ı: iki gölge, Dark'ta hiç

Figma'daki "Elevation/1–3" efektlerinin her biri **iki gölge**:

```swift
var near: Shadow {   // yakında keskin ve hafif
    case .card: Shadow(opacity: 0.04, radius: 1, y: 1)
    …
}
var far: Shadow {    // uzakta geniş ve yumuşak
    case .card: Shadow(opacity: 0.06, radius: 8, y: 4)
    …
}
```

Gerçek dünyada bir nesnenin iki gölgesi olur: dibinde keskin bir temas gölgesi, etrafında geniş bir dağınık gölge. Tek gölgeyle ya kart havada süzülür ya da kirli görünür.

- **`radius` Figma'nın "blur" değerinin yarısı.** İki araç aynı sayıyı farklı yorumluyor. Figma'dan değeri olduğu gibi kopyalarsan gölge iki kat yayvan çıkar.
- **Gölge yüzeye uygulanır, içeriğe değil.** `.elevation(.card)` kartın zemin şekline (`RoundedRectangle(...).fill(...)`) uygulanıyor. İçeriğe uygulasaydın her metnin ve ikonun ayrı gölgesi düşerdi.
- **Zincirlenen gölge birikir.** İkinci `.shadow`, içeriğin **ve ilk gölgenin** gölgesini çizer. Bizde ilk gölge çok soluk (%4) olduğu için fark görünmez; ama koyu iki gölgeyi zincirlersen beklediğinden koyu bir sonuç alırsın.
- **Dark'ta gölge yok.** Koyu zeminde gölge görünmez; yüzeyleri zemin rengi farkı ayırıyor (`bgGrouped` ile `bgGroupedSecondary`).

Dark'ta gölgeyi `if` ile kaldırmak yerine opaklığını 0 yapıyoruz:

```swift
let isVisible = colorScheme != .dark
content.shadow(color: Self.ink.opacity(isVisible ? level.near.opacity : 0), …)
```

Neden? Bölüm 1, başlık 7'deki kimlik konusu: `if isVisible { content.shadow(…) } else { content }` iki farklı dal demek. Mod değişince SwiftUI kartı yeni bir view sayar, içindeki `@State` sıfırlanabilir. Opaklıkla, view ağacı aynı kalıyor, yalnızca bir sayı değişiyor.

**UIKit karşılığı:** `layer.shadowOpacity`, `shadowRadius`, `shadowOffset`. Bir `CALayer`'ın tek gölgesi olduğu için iki gölge, iki katman demek. Performans için `layer.shadowPath` vermek gerekir; yoksa Core Animation gölgenin şeklini her karede saydamlıktan hesaplar. SwiftUI'da şekil zaten belli olduğu için bu ayrı bir adım değil, ama uzun listelerde çok sayıda gölge yine de maliyetlidir.

## D) Yay animasyonları: `.snappy`, `.smooth`, `.bouncy`

`DS.Motion`'daki üç animasyon, iOS 17'nin yay (spring) hazır ayarları:

| Token | Değer | Ne için |
|---|---|---|
| `snappy` | `.snappy(duration: 0.25)` | Buton, chip, toggle, kayan sayı |
| `smooth` | `.smooth(duration: 0.35)` | Kart girişi, crossfade, skeleton → içerik, dolan ilerleme |
| `bouncy` | `.bouncy(duration: 0.5, extraBounce: 0.1)` | **Yalnızca kutlama:** "Direndim" onayı, rozet, kilometre taşı kartı |

Üçü de aynı fizik motoru; fark sekmede (bounce). `smooth` hiç sekmez, `snappy` çok az seker, `bouncy` belirgin seker. `extraBounce: 0.1` hazır ayarın sekmesine biraz daha ekliyor.

**Neden `.easeInOut` değil de yay?**
- **Yaylar hızı korur.** Kullanıcı bir chip'e art arda dokunursa, animasyon yarıda yeni hedefe döner ve o anki hızıyla devam eder. `.easeInOut` ise yarıda kesilince hızı sıfırdan başlatır; hareket "takılır". Parmağın altındaki her şeyde bu fark hissedilir.
- **Süre tanımı farklı.** Bir yayın kesin bir bitiş anı yok; `duration` "algılanan süre". Hareketin büyük kısmı bu sürede biter, son milimetreler biraz daha sürebilir. Bölüm 6, başlık 4'teki konfeti bütçesi bu yüzden süreleri yaklaşık hesaplıyor ve bütçenin altında pay bırakıyor.

**Kural: anlamı olan hareket.** `bouncy`'yi sıradan bir geçişte kullanmak, her şeyi kutlama gibi gösterir ve kutlamanın değerini düşürür. Tokenın yorumunda bu yüzden "Sıradan geçişlerde kullanılmaz" yazıyor.

**UIKit karşılığı:** iOS 17'den beri `UIView.animate(springDuration:bounce:)` ve `UISpringTimingParameters(duration:bounce:)` ile `UIViewPropertyAnimator`. Daha eskisi `usingSpringWithDamping:initialSpringVelocity:`; orada sönümleme oranını tahmin etmek gerekirdi, `duration` + `bounce` çok daha okunur.

## E) Özel `Transition`: `.rise` ve `.pop`

Bölüm 1, başlık 4'te `MotionEffect`'i bir ViewModifier olarak görmüştük. `.transition(.pop)` yazabilmek için onu bir **geçişe** sarmak gerekiyordu. iOS 17'nin `Transition` protokolü bunu tek fonksiyonla yapıyor:

```swift
struct MotionTransition: Transition {
    let style: Style

    func body(content: Content, phase: TransitionPhase) -> some View {
        let isHidden = !phase.isIdentity
        content.modifier(style == .rise ? MotionEffect.rise(isHidden) : MotionEffect.pop(isHidden))
    }
}
```

- **`TransitionPhase` üç değer alır:** `.willAppear` (eklenmeden hemen önce), `.identity` (ekranda, normal hâl), `.didDisappear` (kaldırıldıktan sonra). Biz ikisini aynı sayıyoruz (`!phase.isIdentity`); yani `.rise` alttan gelip yine alta gidiyor. Girişle çıkışı farklı yapmak isteseydik (alttan gel, üste git) `phase`'e bakmak yeterdi.
- **Reduce Motion bedava:** geçiş `MotionEffect`'i kullandığı için kayma ve büyüme Reduce Motion'da otomatik olarak crossfade'e dönüyor.
- **Nokta sözdizimi:** `.transition(.pop)` yazabilmek, Bölüm 1, başlık 5'teki `.buttonStyle(.filled)` ile aynı hile:

```swift
extension Transition where Self == MotionTransition {
    static var rise: MotionTransition { MotionTransition(style: .rise) }
    static var pop: MotionTransition { MotionTransition(style: .pop) }
}
```

**iOS 17 öncesi:** `AnyTransition.modifier(active:identity:)` ile iki ayrı modifier verirdin. `Transition` protokolü tip bilgisini koruyor ve okunması daha kolay.

**UIKit karşılığı:** `addSubview`'dan önce `alpha = 0` ve `transform = CGAffineTransform(translationX: 0, y: 16)` verip `UIView.animate` içinde sıfırlamak; kaldırırken tersini yapıp `completion`'da `removeFromSuperview` çağırmak.

**Tuzaklar:**
- **Geçiş yalnızca ekleme ve kaldırmada çalışır.** View `if` ile ağaçtan girip çıkmalı. Opaklığını 0 yapmak ya da `.hidden()` demek bir geçiş tetiklemez.
- **Animasyonsuz değişiklikte geçiş oynamaz.** Bölüm 6, başlık 2'de gördüğümüz gibi: `.transition` "nasıl", `withAnimation` "şimdi".

## F) Zoom geçişi: `matchedTransitionSource` + `navigationTransition(.zoom)`

Bugün'de "Tümü"ye ya da hava kalitesi kartına dokununca yeni ekran, dokunduğun yerden büyüyerek açılıyor ve geri giderken oraya küçülüyor. iOS 18'in zoom geçişi üç parça:

1. **Ortak namespace:** `@Namespace private var milestoneTransition` ([TodayView.swift:20](Smokeless/Features/Today/TodayView.swift:20)).
2. **Kaynak:** `.matchedTransitionSource(id: TodayRoute.allMilestones, in: namespace)`. Dokunulan view'a.
3. **Hedef:** `.navigationTransition(.zoom(sourceID: TodayRoute.allMilestones, in: namespace))`. Açılan ekranın köküne.

**Namespace neden `TodayTab`'da?** Kaynak `TodayView`'da, hedef `MilestonesView`'da ve ikisi kardeş. İkisinin de aynı namespace'i görmesi lazım. `@Namespace` her view örneği için benzersiz bir kimlik ürettiği için ortak parent'ta tanımlanıyor ve ikisine `Namespace.ID` olarak veriliyor. `Namespace.ID` bir değer; kopyalanınca aynı kimliği taşıyor. Kodda bunu anlatan yorum [TodayView.swift](Smokeless/Features/Today/TodayView.swift:50)'te.

**ID olarak route'un kendisi:** `TodayRoute.allMilestones` hem navigasyon hedefi hem geçiş kimliği. Ayrı bir `"milestonesZoom"` string'i tutmuyoruz; yeni bir route eklenince geçiş kimliği de hazır.

- **Geçiş etkileşimli:** kullanıcı açılan ekranı aşağı sürükleyerek de kapatabiliyor; ekran parmağı takip edip kaynağına küçülüyor. Bunu bedavaya alıyoruz.
- **`sheet` ve `fullScreenCover` ile de çalışır;** yalnızca `NavigationStack` push'una özel değil.

**UIKit karşılığı:** iOS 18'den beri `viewController.preferredTransition = .zoom { _ in sourceView }`. Öncesinde `UIViewControllerAnimatedTransitioning` ve bir etkileşimli geçiş nesnesi yazmak gerekiyordu; yüzlerce satır.

**Tuzaklar:**
- **İki uçtaki ID ve namespace birebir aynı olmalı.** Biri farklıysa hata da uyarı da yok; geçiş sessizce normal kaymaya düşer.
- **Kaynak geri dönüşte ekranda olmalı.** Kaynak view kaydırılıp ekrandan çıktıysa ya da kaldırıldıysa, sistem küçülecek bir yer bulamaz ve sade bir geçiş yapar.

## G) `ContentUnavailableView`: sistemin boş durum view'ı

iOS 17'den beri "burada henüz bir şey yok" ekranları için hazır bir view var. İki biçimde kullanıyoruz:

**1. Hazır biçim** (Günlük'te açılmak istenen kayıt artık yoksa, örneğin silinmişse):

```swift
ContentUnavailableView(
    "Kayıt bulunamadı",
    systemImage: "questionmark.folder",
    description: Text("Bu kayıt silinmiş olabilir.")
)
```

**2. Builder biçimi, kendi bileşenimizin içinde** (`EmptyState`):

```swift
ContentUnavailableView {
    VStack(spacing: DS.Space.md) { artworkView; Text(title) }
} description: {
    Text(message)
} actions: {
    actions.buttonStyle(.tinted).controlSize(.regular)
}
```

`EmptyState` görünüşü (spot illüstrasyon, Pofi, renkler) bizden, düzeni sistemden alıyor. Sistem ortalamayı, boşlukları, metin hizasını ve VoiceOver gruplamasını standart hâle getiriyor. `actions`'daki butonlar stillerini environment'tan alıyor (Bölüm 1, başlık 6).

- **Arama için hazır ayar:** `ContentUnavailableView.search` ya da `.search(text:)` "… için sonuç yok" ekranını tek satırda verir. Günlük'e arama eklenirse bunu kullanırız.
- **Bir tür içeriği temsil eder, kontrolü değil.** Boş durum ekranında asıl iş yapan şey `actions`'daki buton ("İlk kaydı ekle"); `ContentUnavailableView` onu sistemin alıştığımız yerine koyuyor.

**UIKit karşılığı:** iOS 17'nin `UIContentUnavailableConfiguration`'ı; view controller'da `contentUnavailableConfiguration` özelliğine verilir. Öncesinde ortalanmış bir `UIStackView`'ı `tableView.backgroundView` yapmak klasikti.

**Tuzak:** `ContentUnavailableView` kendisine verilen bütün alanı kaplamaya çalışır. Bir `List`'in **içine** satır olarak koyma; liste boşken listenin **yerine** göster ya da `.overlay { if items.isEmpty { … } }` ile üstüne koy.

## İstersen düşün

1. `Elevation`'daki `isVisible ? opacity : 0` yerine `if colorScheme != .dark { content.shadow(…) } else { content }` yazsaydık, kullanıcı uygulama açıkken Dark'a geçtiğinde kartın içindeki hangi şey bozulabilirdi?
2. `RoundedDisplayFont`'ta `relativeTo: .largeTitle` yerine `.body` yazsaydık, sayaç AX5'te daha mı büyük olurdu, daha mı küçük? Neden?
3. Zoom geçişinde kaynak ID olarak `TodayRoute.allMilestones` yerine `"zoom"` string'i kullansaydık ve hava kalitesi kartı da aynı string'i alsaydı ne olurdu?

## 5 dakikalık Canvas görevi

[Motion.swift](Smokeless/DesignSystem/Motion/Motion.swift:182)'in "Geçişler ve kayan sayı" önizlemesini Live mode'da aç.

1. "Rozeti göster"e birkaç kez **art arda hızlıca** bas: rozet yarıda dönüp akıcı devam ediyor (yay hızı koruyor).
2. Butondaki `DS.Motion.bouncy`'yi `.easeInOut(duration: 0.5)` yap ve aynı hızlı basışları tekrarla. Yarıda kesilen hareketteki "takılma"yı hisset.
3. Geri al. Bu kez `.transition(.pop)`'u `.transition(.rise)` yap ve iki geçişi karşılaştır.
4. İkisini de geri al.

---
---

# Bölüm 10: UIKit karşılıkları tablosu

Faz 10 boyunca geçen her kavramın UIKit'teki karşılığı, tek yerde. "Bölüm" sütunu kavramın anlatıldığı yeri gösteriyor.

| SwiftUI | UIKit karşılığı | Bölüm |
|---|---|---|
| View (struct, tarif) | `UIView` (bellekte yaşayan nesne) | 1.1 |
| `@ViewBuilder` / container init | `addSubview` / `addArrangedSubview` ile hiyerarşi kurmak | 1.2, 3.2 |
| ViewModifier (`.cardSurface()`) | `applyCardStyle(to:)` yardımcısı + `traitCollectionDidChange` | 1.4 |
| ButtonStyle (`.filled`, `.tinted`) | `UIButton.Configuration.filled() / .tinted()`, `configurationUpdateHandler` | 1.5 |
| `configuration.isPressed` | `isHighlighted` | 1.5 |
| Environment | `traitCollection` + `tintColor` mirası | 1.6 |
| `@State` + kimlik, `.id` | View örneğinin property'si; `.id` değişimi = kaldırıp yeniden eklemek | 1.7 |
| `withAnimation` / `.animation(_:value:)` | `UIView.animate { … }` / CALayer implicit animasyonları | 1.8 |
| `.sensoryFeedback` | `UIImpactFeedbackGenerator` / `UINotificationFeedbackGenerator` | 1.8, 4.5, 6.3 |
| Dokunma alanı (`contentShape` + negatif padding) | `point(inside:with:)` override | 1.9 |
| `@ScaledMetric` | `UIFontMetrics(forTextStyle:).scaledValue(for:)` | 1.9, 9.B |
| `lineLimit(1).minimumScaleFactor` | `adjustsFontSizeToFitWidth` | 1.9 |
| `accessibilityLabel` / `Value` / `Traits` | Aynı isimli `UIAccessibility` özellikleri | 1.10 |
| `PhaseAnimator` | `UIView.animateKeyframes` / `CAKeyframeAnimation` | 2.1 |
| `Shape` + `path(in:)` | `UIBezierPath` + `CAShapeLayer`, `layoutSubviews`'da yeniden kurmak | 2.2 |
| `animatableData` | `CABasicAnimation(keyPath: "path")` | 2.3 |
| `.mask` | `layer.mask` | 2.4 |
| `Image(decorative:)` / `accessibilityHidden` | `isAccessibilityElement = false` / `accessibilityElementsHidden = true` | 2.5, 8.6 |
| "Aptal" kart, veri init'te | `configure(with:)` alan hücre | 3.1 |
| `ViewThatFits` | `traitCollectionDidChange`'de `axis` değiştirmek, metni ölçmek | 3.3, 8.1 |
| `overlay` + `clipShape` | `masksToBounds` + köşeye sabit alt katman | 3.4 |
| `@Query` (`fetchLimit = 1`) | `NSFetchRequest.fetchLimit` + `NSFetchedResultsController` | 3.6 |
| `Layout` protokolü | `UICollectionViewFlowLayout` / Compositional Layout | 4.1 |
| Enum ile adım akışı | Üç view controller + navigation stack | 4.2 |
| `@ToolbarContentBuilder` | `navigationItem.rightBarButtonItems` | 4.3 |
| `.task` içinde döngü (iptal bedava) | `Timer` + `viewWillDisappear`'da `invalidate()` | 4.4 |
| Bölümlü `List` + `onDelete` | `UITableView` + `trailingSwipeActionsConfigurationForRowAt` | 4.6 |
| `chartXSelection` | `UIPanGestureRecognizer` + pikselden tarihe elle çeviri | 5.1 |
| `scrollTransition` | `scrollViewDidScroll` + her hücreye `convert(_:to:)` ve `transform` | 5.3 |
| `symbolEffect` | `imageView.addSymbolEffect(_:)` | 5.4 |
| Form + `scrollContentBackground(.hidden)` | `UITableView(style: .insetGrouped)` + `tableView.backgroundColor` | 5.5 |
| `@AppStorage` (+ `RawRepresentable`) | `UserDefaults` + `NotificationCenter` ile ekranı güncellemek | 6.1 |
| Durumdan türeyen görünüm | `viewWillAppear`'da kontrol, `addSubview` / `removeFromSuperview` | 6.2 |
| Parça başına `.animation(...).delay` | `UIView.animate(withDuration:delay:...)` × N | 6.4 |
| `ShareLink` | `UIActivityViewController` | 6.5 |
| `ImageRenderer` | `UIGraphicsImageRenderer` + `drawHierarchy(in:afterScreenUpdates:)` | 7.1 |
| `AnyLayout` (`HStackLayout` ↔ `VStackLayout`) | `UIStackView.axis` | 8.2 |
| `dynamicTypeSize.isAccessibilitySize` | `preferredContentSizeCategory.isAccessibilityCategory` | 8.3 |
| `Layout`'ta `ProposedViewSize(width:height: nil)` | `systemLayoutSizeFitting(_:withHorizontalFittingPriority:verticalFittingPriority:)` | 8.5 |
| `accessibilityReduceMotion` | `UIAccessibility.isReduceMotionEnabled` + bildirimini dinlemek | 8.7 |
| Asset rengi + `ColorResource` | `UIColor(named:)` / `UIColor.accentDefault`, `resolvedColor(with:)` | 9.A |
| `Font.system(.title, design: .rounded)` | `UIFontDescriptor.withDesign(.rounded)` + `UIFontMetrics` | 9.B |
| İki `.shadow` | İki `CALayer`, `shadowPath` | 9.C |
| `.snappy` / `.smooth` / `.bouncy` | `UIView.animate(springDuration:bounce:)`, `UISpringTimingParameters` | 9.D |
| Özel `Transition` | `addSubview` öncesi `alpha`/`transform` + `animate` + `completion` | 9.E |
| `navigationTransition(.zoom)` | `preferredTransition = .zoom { … }` (iOS 18) | 9.F |
| `ContentUnavailableView` | `UIContentUnavailableConfiguration` | 9.G |

---

*Belge sonu. Bağlantılar kodun bugünkü hâline göre hesaplandı; kod değişirse satır numaraları kayabilir, dosya adları kalır.*
