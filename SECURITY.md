# Security / Güvenlik

## English

Report security problems through the public repository's **Security → Report a vulnerability** feature when available. If private reporting is unavailable, open an issue requesting a private reporting channel; do not publish an exploit involving someone else's data, a credential, a clipboard sample or a private screenshot. Include the Heybe and macOS versions, a synthetic reproduction and the expected result. Remove account names, paths, URLs with credentials, tokens and session cookies from evidence.

Problems that also exist in ClipBoardLine or Tendedero are worth reporting there too.

### Trust boundaries

- Heybe is built from source and signed ad hoc. It is not notarized and has no update channel.
- Release-signing keys, signing profiles, Keychain material, user data and rollback backups must never be committed or included in an issue or pull request.
- Clipboard history can contain confidential material. File permissions are a local access restriction, not encryption, a password vault or protection from processes running as the same user.
- Optional link enrichment makes network requests. macOS metadata uses HTTPS, validates every DNS answer, and connects to a validated numeric public address while verifying TLS against the original hostname and system trust. Every redirect and thumbnail goes through the same checks; reserved/private addresses, credentials and known secret query parameters are rejected. HTML is parsed as bounded text without executing scripts or loading a web view. The feature is off by default; enable it explicitly only if you want these requests.
- Opening a link, exporting a file, and pasting into another application cross application boundaries. The receiving application determines which formats it accepts.

Do not disable Gatekeeper, grant broad system permissions, change Keychain trust, or share signing credentials to work around an installation problem. Because the build is signed ad hoc, macOS may ask for permissions again after a rebuild.

## Türkçe

Güvenlik sorunlarını, varsa public reponun **Security → Report a vulnerability** bölümünden özel olarak bildirin. Bu seçenek yoksa özel iletişim kanalı istemek için issue açın; başkasının verisini, anahtarını, pano içeriğini veya özel ekran görüntüsünü yayımlamayın. Heybe ve macOS sürümünü, yapay verilerle tekrar adımlarını ve beklenen sonucu ekleyin. Kanıtlardan kullanıcı adlarını, özel yolları, kimlik bilgili URL'leri, tokenları ve oturum çerezlerini çıkarın.

ClipBoardLine veya Tendedero'da da bulunan sorunları orada da bildirmek faydalı olur.

- Heybe kaynaktan derlenir ve geçici (ad hoc) imzalanır. Noter onayı ve güncelleme kanalı yoktur.
- İmza anahtarlarını, Keychain verilerini, kişisel geçmişi ve yedekleri Git'e veya hata raporlarına eklemeyin.
- Pano geçmişi hassas bilgi içerebilir. Yerel dosya izinleri şifreleme değildir; aynı kullanıcıyla çalışan diğer süreçlere karşı bir parola kasası sağlamaz.
- İsteğe bağlı link önizlemesi ağ isteği yapar. macOS, HTTPS kullanır; DNS cevaplarını denetler ve TLS'i özgün alan adı ile sistem güven zincirine göre doğrulayarak denetlenmiş sayısal public IP'ye bağlanır. Yönlendirmeler ve thumbnail'ler de aynı kontrollerden geçer; özel/rezerve adresler, kimlik bilgileri ve bilinen hassas sorgu alanları reddedilir. HTML sınırlı metin olarak işlenir; JavaScript veya web görünümü çalıştırılmaz. Özellik varsayılan olarak kapalıdır; bu istekleri istiyorsanız kendiniz açın.

Kurulum sorununu aşmak için Gatekeeper'ı kapatmayın, Keychain güvenini değiştirmeyin ve imza anahtarı paylaşmayın. Geçici imza nedeniyle macOS, yeniden derlemeden sonra izinleri tekrar isteyebilir.
