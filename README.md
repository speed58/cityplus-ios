# CityPlus iOS

iPhone / iPad uygulaması. Oynatıcıyı siteden tam ekran açar (adres gösterilmez); liste yükleme, oynatıcı ve
güncellemeler sitedeki `/player` ve `/izle` sayfalarından gelir.

Developer: KARAKUS · İ.K.S.X

## Derleme

`main` dalına her gönderimde GitHub Actions (macOS) imzasız `CityPlus.ipa` üretir ve `ipa/` klasörüne yazar.
Elle başlatmak için: Actions › CityPlus iOS › Run workflow.

Sunucu adresi `project.yml` içindeki `CPServerURL` anahtarındadır.

## Kurulum (imzasız IPA)

Apple geliştirici hesabı olmadan IPA, kendi Apple kimliğinle imzalayan bir araçla kurulur:

- **Sideloadly** veya **AltStore**: bilgisayarda IPA'yı seç, Apple kimliğinle imzala, iPhone'a kur.
  Ücretsiz Apple kimliğiyle kurulan uygulama 7 günde bir yenilenmelidir.
- Kurulumdan sonra iPhone'da: Ayarlar › Genel › VPN ve Aygıt Yönetimi › geliştirici profiline güven.
- Apple geliştirici hesabı (yıllık) ile imzalanırsa süre sınırı kalkar; TestFlight / App Store için bu gerekir.
