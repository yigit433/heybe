<div align="center">

<img src="docs/images/banner-tr.jpg" alt="Heybe: kopyaladığın her şey için bir heybe. Görseller, metinler ve linkler askılarda, önde metin dönüştürme menüsü." width="100%">

<h1>Heybe</h1>

**Mac menü çubuğu için açık kaynaklı pano askısı.**

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-1D2B3A)
![Swift 5 dil kipi](https://img.shields.io/badge/Swift-5-F05138)
![Lisans: MIT](https://img.shields.io/badge/lisans-MIT-B23A34)
![Dil sayısı: 9](https://img.shields.io/badge/dil-9-E3A33B)

[English](README.md) · **Türkçe**

</div>

*Heybe*, uzun yolda eyere atılan, iki gözlü dokuma torbadır. Bu heybe ise menü çubuğunda asılı: kopyaladığınız görseller,
metinler ve linkler ekranın üstündeki askılarda bekler, saklamaya değer olanlar yerel Kütüphane'ye girer.

Heybe, [ClipBoardLine](https://github.com/orkunisitmak/clipboardline) projesinin çatallamasıdır; o da Alejandro Buján'ın
[Tendedero](https://github.com/alejandrobujan/tendedero) uygulamasına dayanır.

## Bu sayfada
- [Özellikler](#özellikler)
- [Gereksinimler](#gereksinimler)
- [Kurulum](#kurulum)
- [Başlarken](#başlarken)
- [Klavye kısayolları](#klavye-kısayolları)
- [Gizlilik ve güvenlik](#gizlilik-ve-güvenlik)
- [Mimari](#mimari)
- [Geliştirme](#geliştirme)
- [Sık sorulan sorular](#sık-sorulan-sorular)
- [Lisans ve emeği geçenler](#lisans-ve-emeği-geçenler)

## Özellikler
<img src="docs/images/shelves-tr.jpg" alt="Mandallarla asılmış örnek görseller, metinler ve linkler; üç ayrı askı" width="100%">

### Heybe'nin ekledikleri
- **Sıralı yapıştırma:** Öğeleri seçip `Q` ile sıraya ekleyin, sonra istediğiniz uygulamada `⌃⌥V`'ye basın. Her basış
  sıradakini yapıştırır; öğe ancak yapıştırılınca sıradan çıkar.
- **Metin dönüştürme:** Bir metin veya link üzerinde `⇧D` ile JSON'u biçimlendirin, büyük/küçük harfe çevirin, slug üretin,
  Base64 ve URL kodlayın ya da çözün. Sonuç kopyalanır ve yeni öğe olarak eklenir, asıl metin kalır. Türkçedeki i/İ ve ı/I
  doğru çevrilir.
- **Hazır metinler:** Sık yazdıklarınızı **Ayarlar → Hazır metinler**'de saklayın, istediğiniz uygulamada `⌃⌥H` ile seçin.
  `{tarih}`, `{saat}` ve `{pano}` kendiliğinden dolar.
- **Uygulama kara listesi:** **Ayarlar → Kaynaklar**'da seçtiğiniz uygulamalarda kopyaladıklarınız kaydedilmez.

<img src="docs/images/tools-tr.jpg" alt="Her sonucun önizlemesini gösteren metin dönüştürme menüsü ve hazır metinler menüsü" width="100%">

### ClipBoardLine'dan gelenler
- **Askılar:** Görseller, metinler ve linkler için ayrı askılar, hepsinde birden arama.
- **Kütüphane:** Klasör, etiket, ad, not ve geri alınabilen Çöp. Hepsi Mac'inizde.
- **Görseller:** Görseldeki yazıyı tanıma (OCR), işaretleme ve aslını koruyan kırpma.
- **Linkler ve video:** Link kartları ve video kırpma.
- **Saklama süresi:** Kaydedilmemiş kopyalar, içerik türüne göre 1 ile 30 gün arasında tutulur.
- **Diller:** Türkçe, İngilizce, Azerbaycanca, İspanyolca, Fransızca, Japonca, Korece, Brezilya Portekizcesi ve
  Basitleştirilmiş Çince.

Heybe'nin ayrıca kendi ikonu ve "Kilim" renkleri vardır, yalnızca Mac'te çalışır ve link önizlemeleri siz açana kadar
kapalıdır.

## Gereksinimler
- macOS 14 veya üzeri
- Derlemek için Swift araç zinciri (Xcode Komut Satırı Araçları yeterli) ve Python 3

## Kurulum
1. [Son sürümün](https://github.com/yigit433/heybe/releases/latest) zip dosyasını indirip açın. Hazır indirme, Apple silicon
   işlemcili Mac'ler içindir.
2. `Heybe.app` dosyasını Uygulamalar klasörüne taşıyıp açın.
3. Uygulama Apple tarafından onaylanmadığı (notarize edilmediği) için macOS ilk açılışı engeller. **Sistem Ayarları → Gizlilik
   ve Güvenlik → Yine de Aç** ile izin verin.

### Kaynaktan derleme

```bash
git clone https://github.com/yigit433/heybe.git
cd heybe
bash scripts/build-app.sh
open build/Heybe.app
```

İlk derleme, sürümü sabitlenmiş [Sparkle](https://sparkle-project.org/) paketini indirir. Uygulamayı kalıcı olarak kullanmak
için `build/Heybe.app` dosyasını Uygulamalar klasörüne taşıyın.

### Güncelleme
Heybe güncelleme denetimi yapmaz. Yeni sürümü indirin ya da `git pull` çalıştırıp yeniden derleyin. Uygulama geçici (ad hoc)
imzalıdır; bu yüzden güncellemeden sonra macOS, Erişilebilirlik iznini tekrar isteyebilir.

## Başlarken
1. Heybe'yi açın. Menü çubuğunda durur ve ekran görüntülerinizi yönetip yönetmeyeceğini bir kez sorar. İstediğinizi
   seçebilir, sonra değiştirebilirsiniz.
2. Menü çubuğundaki menüden kopyalanan görselleri ve metinleri asmayı işaretleyin. İkisi de kapalı gelir; açtığınızın askısı
   da görünür. Aynı yerden tek başına kopyalanan web linklerinin askısını da açabilirsiniz.
3. Bir şey kopyalayın ve askıları görmek için `⌃⌥T`'ye basın. Yeni ekran görüntüleri yapıştırmaya hazır olarak panoya da
   kopyalanır; bunu **Ayarlar → Kaynaklar**'dan kapatabilirsiniz.
4. Başka uygulamalara yapıştırmak için **Sistem Ayarları → Gizlilik ve Güvenlik → Erişilebilirlik**'te Heybe'ye izin verin.
   İzin olmadan da kopyalayabilirsiniz.

## Klavye kısayolları
| Tuşlar | İşlem | Nerede |
|---|---|---|
| `⌃⌥T` | Askıları göster veya gizle | Her uygulamada |
| `⌃⌥S` | Askılarda ara | Her uygulamada |
| `⌃⌥V` | Sıradakini yapıştır | Her uygulamada, sırada öğe varken |
| `⌃⌥H` | Hazır metin seç | Her uygulamada, en az bir hazır metin varken |
| `Q` | Yapıştırma sırasına ekle | Askılar, Kütüphane, önizleme |
| `⇧D` | Metni dönüştür | Askılar, Kütüphane, önizleme |
| `Enter` / `⌘Enter` | Kopyala / önceki uygulamaya yapıştır | Askılar, Kütüphane, önizleme |
| `Space` | Önizle | Askılar, Kütüphane |
| `⌘K` | Bütün işlemler | Askılar, Kütüphane |
| `P` / `⇧P` / `⌥P` | Sabitle / klasöre sabitle / ad verip sabitle | Askılar, Kütüphane |
| `S` / `⌫` | Askıdan indir / geri al | Askılar |

Kısayolları **Ayarlar → Klavye kısayolları**'nda değiştirebilir veya kapatabilirsiniz; tam liste de oradadır. Kütüphane için
[klavye rehberine](docs/library-keyboard.md) bakın.

## Gizlilik ve güvenlik
- **Yerel:** Kopyaladıklarınız Mac'inizde kalır, hiçbir yere yüklenmez. Hesap yok, kullanım takibi yok.
- **Ağ:** Link önizlemelerini açarsanız Heybe ilgili siteye, videolar için de YouTube'a bağlanır.
- **Parola kasası değildir:** Geçmiş şifrelenmez. Parolalarınızı bir parola yöneticisinde tutun ve onu kara listeye ekleyin.
- **Kara listenin sınırları:** macOS panoya hangi uygulamanın yazdığını söylemez, bu yüzden Heybe öndeki uygulamaya bakar. Bir
  tarayıcıyı eklemek içindeki bütün siteleri kapsar. Ekran görüntüleri etkilenmez.

Ayrıntılar [PRIVACY.md](PRIVACY.md) dosyasında. Güvenlik açığı bildirmek için [SECURITY.md](SECURITY.md) dosyasına bakın.

## Mimari
```mermaid
flowchart TD
    Delegate["AppDelegate<br/>menü çubuğu, pencereler, yapıştırma"] --> Line
    Delegate -. "HeybeToolsHost" .- Tools
    Line["Line<br/>askılar"] --> Store["LibraryStore<br/>yerel Kütüphane"]
    Tools["HeybeTools"] --> Queue["PasteQueue"]
    Tools --> Transform["TextTransform"]
    Tools --> Snippets["Snippets"]
    Tools --> Exclusions["AppExclusions"]
```

Heybe'nin kendi özellikleri, `HeybeTools`'un birleştirdiği ayrı türlerdir. Panoya, menülere ve diğer uygulamalara yalnızca
`HeybeToolsHost` protokolü üzerinden ulaşırlar; böylece testler gerçek panoya dokunmaz.

```text
Sources/Heybe   Uygulama kodu ve çeviriler
Tests           Birim testleri, bağımsız test çalıştırıcı ve arayüz test ortamı
contracts       Testlerin okuduğu davranış örnekleri
scripts         Derleme, test ve ikon betikleri
docs            Klavye rehberi, görseller ve ClipBoardLine'dan kalan belgeler
```

## Geliştirme
```bash
bash scripts/test-clipboard.sh
bash scripts/test-history.sh
swift scripts/check-strings.swift
swift test                          # Xcode gerekir
```

İlk üçü için Komut Satırı Araçları yeterlidir. Testler yapay veri kullanır, panonuzu ve Kütüphanenizi okumaz. Değişiklik ve
çeviri kuralları [CONTRIBUTING.md](CONTRIBUTING.md) dosyasında.

## Sık sorulan sorular
**Kısayol çalışmıyor, neden?**
`⌃⌥V` yalnızca sırada öğe varken, `⌃⌥H` ise en az bir hazır metin kayıtlıyken çalışır. Aynı tuşları başka bir uygulama
kullanıyorsa **Ayarlar → Klavye kısayolları**'nda başka bir kısayol kaydedin.

**Metin kopyalanıyor ama yapıştırılmıyor, ne yapmalıyım?**
Yapıştırmak için Erişilebilirlik izni gerekir. Uygulamayı yeniden derlediyseniz Sistem Ayarları'ndaki listeden Heybe'yi kaldırıp
yeniden ekleyin.

**Yeniden başlatınca sıra neden boşalıyor?**
Yapıştırma sırası yalnızca bellekte tutulur. Öğelerin kendisi askılarda ve Kütüphane'de kalır.

**Windows sürümü var mı?**
Hayır. ClipBoardLine'ın Windows sürümü var; Heybe yalnızca Mac içindir.

## Lisans ve emeği geçenler
Heybe [MIT Lisansı](LICENSE) ile sunulur.

- Alejandro Buján, [Tendedero](https://github.com/alejandrobujan/tendedero): özgün uygulama
- [ClipBoardLine](https://github.com/orkunisitmak/clipboardline): Heybe'nin temel aldığı Kütüphane, arama, işaretleme ve klavye
  çalışması
- [Sparkle](https://sparkle-project.org/) ve [Apple MobileCLIP](https://github.com/apple-aiml-research/ml-mobileclip): bkz.
  [üçüncü taraf bildirimleri](THIRD_PARTY_NOTICES.md)

Heybe ayrı bir projedir ve bu projelerin hiçbiri tarafından onaylanmış değildir.
