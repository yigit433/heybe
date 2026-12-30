# Privacy / Gizlilik

## English

Heybe keeps the clipboard items it captures and the library you organize on your computer. There is no Heybe cloud account or cross-device history synchronization. Text, image OCR and semantic image queries are processed locally. The source does not include analytics or a service that uploads your history.

### What is stored

History and library records can include copied text, image files, URLs, custom names, pins, folders, tags, link titles/thumbnails, OCR text and derived search vectors. Images may refer to original files you selected or to private copies made by the app. Search indexes are derived data but can still reveal the content of your history. Trash and recovery copies may remain after an item leaves a shelf; deleting a history row is not a secure erase of every original, export or backup.

The macOS library uses a local SQLite database and files restricted to the current user. These files are not encrypted by Heybe. Your operating system's account permissions, disk encryption and backup settings remain relevant. Avoid treating the app as a secret manager. A saved API key is still a key, even when you give its card a friendly name.

Heybe keeps its files in `~/Library/Application Support/Heybe/Screenshots/` and its preferences under `io.github.yigit433.heybe`. It does not read or change the history of ClipBoardLine or Tendedero. Snippets are stored as plain text in `Snippets/snippets.json` in the same folder; the paste queue is never written to disk.

### Capture and network choices

- Image and text clipboard capture are separate controls and are opt-in in the macOS implementation. Recognized private clipboard markers are skipped; not every application marks confidential data. A copy consisting only of a checksum-valid payment card number or IBAN is skipped; the same value inside longer text is kept. Beyond that, the watcher cannot infer that an arbitrary value is a password or token.
- Apps listed under Settings → Sources → Never save copies from are skipped before the clipboard data is read. macOS does not report which app wrote the clipboard, so Heybe goes by the app that was in front, plus the source marker some apps add. A browser is one app: single websites cannot be excluded. Screenshots are not covered.
- New screenshots are put on the clipboard, replacing what was there, unless you turn this off under Settings → Sources.
- A snippet with `{pano}` or `{clipboard}` reads the current clipboard text when you insert it, unless its app marked it as private.
- Standalone URL capture and link enrichment are separate settings. Link enrichment is off until you turn it on. If you enable it, enrichment can request the saved URL from its website. YouTube previews use YouTube's public oEmbed/thumbnail services. Those services can see the request and your network address. Disable link previews to avoid these requests.
- macOS automatic metadata requests require HTTPS and reject credentials, known secret query parameters and private/reserved network destinations. Each DNS result and redirect is checked; connections use the checked IP with the original hostname for TLS validation. Preview HTML is not executed. A blocked or unsupported preview leaves the saved link available to open yourself.
- Text recognition uses Apple Vision on your Mac. Semantic image search models are optional and are downloaded only at build time, if you ask for them; their use is local.
- Heybe has no update channel and makes no update checks.
- Installing the application or building its source does not itself send clipboard contents to the project maintainers. Opening a URL or pasting/exporting content explicitly gives that content to the chosen application or service.

## Türkçe

Heybe yakaladığı pano öğelerini ve düzenlediğiniz kütüphaneyi bilgisayarınızda saklar. Heybe bulut hesabı veya cihazlar arasında geçmiş senkronizasyonu yoktur. Metin, görsellerde OCR ve anlamsal görsel arama sorguları yerelde işlenir. Kaynakta geçmişinizi yükleyen bir analiz veya telemetri servisi bulunmaz.

Geçmiş; metin, görsel, URL, verdiğiniz isim, sabitleme, klasör, etiket, link başlığı/thumbnail'i, OCR metni ve arama vektörlerini içerebilir. Arama indeksleri de içerik hakkında bilgi taşır. Askıdan kaldırılan bir öğenin orijinali, dışa aktarılmış kopyası, çöpü veya yedeği kalabilir; geçmişten silmek güvenli veri imhası değildir.

macOS'taki veritabanı ve dosyalar kullanıcıya özel izinlerle saklanır, ancak uygulama tarafından şifrelenmez. İşletim sistemi hesap izinleri, disk şifrelemesi ve yedekleme tercihleri önemini korur. Uygulamayı parola kasası olarak kullanmayın; bir API anahtarına isim vermek onu hassas olmaktan çıkarmaz.

Heybe dosyalarını `~/Library/Application Support/Heybe/Screenshots/` klasöründe, ayarlarını `io.github.yigit433.heybe` altında tutar. ClipBoardLine veya Tendedero geçmişini okumaz ve değiştirmez. Hazır metinler aynı klasördeki `Snippets/snippets.json` dosyasında düz metin olarak durur; yapıştırma sırası diske yazılmaz.

- macOS'ta görsel ve metin yakalama ayrı, isteğe bağlı ayarlardır. Bilinen özel pano işaretleri atlanır; her uygulama hassas içeriği işaretlemez.
- Ayarlar → Kaynaklar'daki kara listede olan uygulamaların kopyaları, pano verisi okunmadan atlanır. macOS panoya hangi uygulamanın yazdığını bildirmez; Heybe öndeki uygulamaya ve bazı uygulamaların eklediği kaynak işaretine bakar. Tarayıcı tek bir uygulamadır, siteler ayrı ayrı engellenemez. Ekran görüntüleri kapsam dışıdır.
- Yeni ekran görüntüleri panoya kopyalanır ve oradakinin yerini alır; Ayarlar → Kaynaklar'dan kapatabilirsiniz.
- `{pano}` içeren bir hazır metin, eklendiği anda panodaki metni okur; uygulaması özel olarak işaretlediyse okumaz.
- Link yakalama ve link önizlemesi ayrı ayarlardır. Önizleme siz açana kadar kapalıdır. Açarsanız ilgili siteye veya YouTube'a ağ isteği gönderebilir; istemiyorsanız kapalı bırakın.
- macOS'taki otomatik metadata HTTPS gerektirir; kimlik bilgilerini, bilinen hassas sorgu alanlarını ve özel/rezerve ağ adreslerini reddeder. DNS cevapları ve yönlendirmeler denetlenir; bağlantı denetlenmiş IP'ye, TLS doğrulaması özgün alan adına göre yapılır. Önizleme HTML'i çalıştırılmaz. Önizleme engellenirse kaydettiğiniz link kendiniz açabilmeniz için korunur.
- Görsellerdeki yazı Apple Vision ile Mac'inizde tanınır. Anlamsal arama modelleri isteğe bağlıdır ve yalnızca isterseniz derleme sırasında indirilir.
- Heybe'nin güncelleme kanalı yoktur, güncelleme denetimi yapmaz.
