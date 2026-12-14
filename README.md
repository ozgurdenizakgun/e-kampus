# E-Kampüs

> **In English:** E-Kampüs is a Flutter app for Android and iOS that helps university students track their class schedule, absences and grade average (GPA). The course catalogue works offline and term records stay on the device. The app and the documentation below are in Turkish.

E-Kampüs, üniversite öğrencilerinin ders programını, devamsızlıklarını ve genel ağırlıklı not ortalamasını (GANO) tek yerde takip edebilmesi için geliştirilmiş bir öğrenci projesidir. Android ve iOS uygulamaları aynı Flutter kodunu kullanır. Ders kataloğu çevrimdışı çalışır, dönem kayıtları cihazda saklanır.

| Android · Pixel 6 | iOS · iPhone 17e |
| :---: | :---: |
| <img src="docs/android-ana-ekran.png" width="230" alt="Pixel 6 emülatöründe E-Kampüs ana ekranı"> | <img src="docs/ana-ekran.png" width="230" alt="iPhone 17e simülatöründe E-Kampüs ana ekranı"> |

## Uygulamada neler yapılabilir?

- Çevrimdışı katalogdan ders seçip dönemine ekleyebilirsin.
- Ders saatlerini haftalık programda görebilir, ders bazında devamsızlık kaydı tutabilirsin.
- Harf notlarını girerek dönem ortalamanı ve GANO’nu hesaplayabilir, tekrar aldığın derslerin ortalamaya etkisini inceleyebilirsin.

## Kısa demo

1. Ana ekranda **Dönemler / GANO** kartını aç. **Dönem ekle** ile yeni bir dönem oluştur.
2. **Bu döneme ders ekle** düğmesine dokun. Katalogdan yerel kredisi ve AKTS değeri sıfırdan büyük bir ders seç.
3. **Harf notu** alanından **AA** seç. Yeni dönemde tek ders varsa dönem ortalaması 4.00 olur. Aynı notu **FF** olarak değiştirince dönem ortalaması 0.00’a iner.

## Çalıştırma

Proje Flutter 3.47.9 ile doğrulandı. Android için Android SDK ve açık bir emülatör veya USB hata ayıklaması etkin bir telefon gerekir. iOS için macOS, Xcode ve açık bir iPhone simülatörü kullanılır.

```bash
git clone https://github.com/ozgurdenizakgun/e-kampus.git
cd e-kampus
flutter pub get
flutter devices
```

Listede çalıştırmak istediğin Android veya iOS cihazının kimliğini bul. Aşağıdaki komutta `CIHAZ_KIMLIGI` yerine bu değeri yaz.

```bash
flutter run -d CIHAZ_KIMLIGI
```

Fiziksel iPhone için Xcode’da `ios/Runner.xcworkspace` dosyasını aç. **Runner → Signing & Capabilities** altında geliştirme takımını seç ve hesabına ait benzersiz bir bundle kimliği kullan.

## Proje yapısı

| Dizin | İçerik |
| --- | --- |
| `lib/screens/` ve `lib/widgets/` | Uygulama ekranları ve ortak arayüz bileşenleri |
| `lib/models/` ve `lib/state/` | Ders ve dönem modelleri, ortalama hesapları, cihazda saklama |
| `assets/` ve `lib/data/` | Çevrimdışı ders kataloğu ve katalog okuyucusu |
| `android/` ve `ios/` | Android ve iOS uygulama hedefleri |
| `test/` | Hesaplama, veri saklama ve ekran davranışı testleri |

## Ders kataloğu

Paketin çevrimdışı kataloğu `Medeniyet_Universitesi_Tum_Dersler.xlsx` dosyasının **Dersler** sayfasından üretildi. 213 programdaki 9.477 kod için 10.642 ders kaydı içerir. Aynı kodun birden fazla kredi veya AKTS seçeneği varsa listede her seçenek ayrı görünür. Dönem kaydında transkriptindeki ağırlığı seçebilir ve **Dönemler / GANO → Kod, ad ve kredi düzenle** ile düzeltebilirsin. Katalog eski ve yeni müfredatları içerir. Güncel dönemin ders açılışları üniversitenin programından kontrol edilir.

## Test ve derleme

```bash
dart test/transcript_checks.dart
flutter test
flutter analyze
```

Android için cihaza kurulabilir bir geliştirme APK’sı üretmek için:

```bash
flutter build apk --debug
```

APK, `build/app/outputs/flutter-apk/app-debug.apk` konumuna yazılır. iOS simülatör sürümünü macOS üzerinde derlemek için:

```bash
flutter build ios --simulator --debug
```

Flutter iOS şablonunun lisansı [Flutter-LICENSE.txt](Flutter-LICENSE.txt) dosyasında yer alır.
