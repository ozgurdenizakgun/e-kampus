# E-Kampüs iOS

Flutter kaynak projesi. Dönemler / GANO, ders havuzu, ders programı ve devamsızlık ekranları iOS hedefiyle birlikte gelir. Notlar ve dönemler cihazda saklanır.

## Mac’te çalıştırma

Flutter 3.44 veya üzeri, Xcode ve bir iOS Simulator cihazı kullan. Xcode’da iOS simülatörünü açtıktan sonra terminalde bu klasöre gir.

```bash
flutter pub get
flutter devices
flutter run -d SIMULATOR_ID
```

`SIMULATOR_ID` yerine listelenen iPhone simülatörünün kimliğini yaz. Paket iOS 15 ve üzerini hedefler.

Gerçek iPhone için `flutter pub get` sonrasında `ios/Runner.xcworkspace` dosyasını Xcode’da aç. **Runner → Signing & Capabilities** bölümünden Apple hesabının takımını seç ve `com.example.ekampus` örnek bundle kimliğini kendi benzersiz kimliğinle değiştir. iPhone’u hedef seçerek Xcode’dan çalıştırabilir veya `flutter run -d IPHONE_ID` kullanabilirsin. Daha önce yayımlanmış bir E-Kampüs sürümünü güncelliyorsan mevcut bundle kimliğini kullan.

## Mevcut Flutter projene ekleme

Projende iOS hedefi eksikse buradaki `ios/` klasörünü `pubspec.yaml` ile aynı dizine ekle. iOS hedefi zaten varsa mevcut Xcode projen ve imza ayarların üzerinden devam et. Son GANO ekranları için paketteki `lib/` dosyalarını kendi değişikliklerinle birleştir. Projenin `pubspec.yaml` dosyasında `shared_preferences` bağımlılığının ve `assets/courses.json` girdisinin bulunduğunu kontrol et. Kendi `assets/courses.json` dosyan varsa onu kullanabilirsin.

## Ders kataloğu

Paketin çevrimdışı kataloğu `Medeniyet_Universitesi_Tum_Dersler.xlsx` dosyasının **Dersler** sayfasından üretildi. 213 programdaki 9.477 kod için 10.642 ders kaydı içerir. Aynı kodun birden fazla kredi veya AKTS seçeneği varsa listede her seçenek ayrı görünür. Dönem kaydında transkriptindeki ağırlığı seçebilir ve **Dönemler / GANO → Kod, ad ve kredi düzenle** ile düzeltebilirsin. Katalog eski ve yeni müfredatları içerir. Güncel dönemin ders açılışları üniversitenin programından kontrol edilir.

## Doğrulama

GANO ve kayıt biçimi için 19 bağımsız Dart kontrolü çalıştırıldı. Xcode proje yapısı ve katalog verisi doğrulandı. iPhone veya iOS Simulator derlemesi macOS ve Xcode üzerinde yapılmalı.

```bash
dart test/transcript_checks.dart
flutter test
```

[Flutter iOS geliştirme kurulumu](https://docs.flutter.dev/platform-integration/ios/setup)

iOS Runner, Flutter 3.44.0 şablonundan oluşturuldu. Lisans metni `Flutter-LICENSE.txt` dosyasında yer alır.
# ekampusbyozgur
# ekampusbyozgur
# ekampusbyozgur
# ekampusbyozgur
# ekampusbyozgur
