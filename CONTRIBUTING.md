# Contributing / Katkıda bulunma

## English

Open an issue before building a new feature. Bug fixes, translations, documentation and tests can go straight to a pull request. Keep each pull request to one change.

You need macOS 14 or later, a Swift toolchain and Python 3. The first build downloads the pinned Sparkle release.

```sh
bash scripts/build-app.sh        # build/Heybe.app, ad-hoc signed
bash scripts/test-clipboard.sh
bash scripts/test-history.sh     # HEYBE_TEST_FILTER="Paste,Snippet" runs matching cases only
swift scripts/check-strings.swift
swift test                       # needs Xcode
```

- Use synthetic text, generated images and temporary folders in tests. Never commit real clipboard contents, databases, keys or signing material; see [SECURITY.md](SECURITY.md).
- Add a regression test for a behavior fix, and list it in `Tests/Standalone/HistoryTestRunner.swift`.
- Keep the nine translations complete and document new shortcuts.
- Keep the license, attribution and third-party notices.

## Türkçe

Yeni bir özellikten önce issue açın. Hata düzeltmeleri, çeviriler, belgeler ve testler doğrudan PR olarak gönderilebilir. Her PR tek bir değişiklik içersin.

macOS 14 veya üzeri, Swift araç zinciri ve Python 3 gerekir; komutlar yukarıdadır.

- Testlerde yapay metin, üretilmiş görsel ve geçici klasör kullanın. Gerçek pano içeriği, veritabanı, anahtar veya imza dosyası commit etmeyin; bkz. [SECURITY.md](SECURITY.md).
- Davranış düzeltmelerine test ekleyin ve testi `Tests/Standalone/HistoryTestRunner.swift` listesine yazın.
- Dokuz dilin çevirisini eksiksiz tutun, yeni kısayolları belgeleyin.
- Lisansı, kaynak gösterimini ve üçüncü taraf bildirimlerini koruyun.
