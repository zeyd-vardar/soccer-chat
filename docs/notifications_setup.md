# Firebase Cloud Messaging setup

Repository tarafı hazırdır; Firebase projesine bağlı dosyalar ve sunucu
secret'ları bilinçli olarak repository'ye eklenmemiştir.

## 1. Firebase uygulamalarını oluştur

1. Firebase Console → **Project settings** → **General** → **Your apps**.
2. Android uygulaması ekle:
   - Android package name: `com.soccerchat.soccer_chat`
   - App nickname: `SoccerChat Android`
3. iOS uygulaması ekle:
   - Apple bundle ID: `com.soccerchat.soccerChat`
   - App nickname: `SoccerChat iOS`

Kimliklerin farklı olması bilinçlidir; mevcut native projelerde kullanılan
değerlerle birebir eşleşir.

## 2. Native Firebase yapılandırmasını indir

1. Firebase Console → **Project settings** → **General** → **Your apps** →
   Android uygulaması → **Download google-services.json**. Dosyayı değiştirmeden
   `android/app/google-services.json` konumuna koy.
2. Aynı sayfada iOS uygulaması → **Download GoogleService-Info.plist**.
   `ios/Runner.xcworkspace` dosyasını Xcode ile aç; plist'i Runner grubuna
   sürükle, **Copy items if needed** ve **Runner target** seçili olsun.

Firebase uygulamalarını CLI ile oluşturmayı tercih edersen proje kökünde:

```sh
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=FIREBASE_PROJECT_ID --platforms=android,ios \
  --android-package-name=com.soccerchat.soccer_chat \
  --ios-bundle-id=com.soccerchat.soccerChat
```

CLI'nin eşleştirdiği uygulama kimliklerini kontrol et. Sonuçta yine Android için
`android/app/google-services.json`, iOS için Runner target'ına bağlı
`GoogleService-Info.plist` bulunmalıdır; eksikse yukarıdaki indirme adımlarını
uygula. FlutterFire ayrıca
`lib/firebase_options.dart` üretirse dosya yalnızca platform tanımlayıcıları
içerir; private server credential içermez.

Ardından `.env` içinde:

```dotenv
FIREBASE_ENABLED=true
```

Native dosyalar yokken bu değeri açma. Uygulama eksik konfigürasyonda crash
etmez; Match Room kullanıcıya Firebase'in yapılandırılmadığını bildirir.

## 3. Apple/APNs

1. Apple Developer → **Certificates, Identifiers & Profiles** →
   **Identifiers** → `com.soccerchat.soccerChat` → **Push Notifications** açık.
2. Apple Developer → **Certificates, Identifiers & Profiles** → **Keys** → `+`:
   - Key Name: `SoccerChat Firebase APNs`
   - **Apple Push Notifications service (APNs)** seçili
   - Oluştur, `.p8` dosyasını bir kez indir; Key ID ve Team ID'yi kaydet.
3. Firebase Console → **Project settings** → **Cloud Messaging** →
   **Apple app configuration** → `com.soccerchat.soccerChat` →
   **APNs Authentication Key** → **Upload**:
   - APNs auth key: indirilen `.p8`
   - Key ID: Apple sayfasındaki 10 karakterli Key ID
   - Team ID: Apple Developer üyelik Team ID
4. `ios/Runner.xcworkspace` → Runner target → **Signing & Capabilities**:
   - Team: kendi Apple Developer takımın
   - **Push Notifications** mevcut ve açık
   - **Background Modes** → **Remote notifications** işaretli

Repository, `Runner.entitlements` ve `remote-notification` background mode'unu
hazırlar. Gerçek FCM/APNs token testi fiziksel iPhone'da yapılmalıdır.

## 4. Supabase Edge Function göndericisi

Firebase Console → **Project settings** → **Service accounts** →
**Firebase Admin SDK** → **Generate new private key**. İndirilen JSON'u Flutter
projesine kopyalama ve commit etme.

Yüksek entropili event secret üret ve Supabase secret'larını ayarla:

```sh
supabase secrets set EVENT_INGEST_SECRET='EN_AZ_32_BYTE_RANDOM_DEGER'
supabase secrets set FIREBASE_SERVICE_ACCOUNT_JSON='TEK_SATIR_SERVICE_ACCOUNT_JSON'
supabase functions deploy process-football-event --no-verify-jwt
```

`--no-verify-jwt`, yalnızca makineden makineye event ingestion içindir. Function
ayrıca her istekte `x-event-secret` değerini zorunlu tutar. `service_role`, Firebase
service account ve event secret Flutter client'a hiçbir zaman konmaz.

## 5. Event ingestion sözleşmesi

Güvenilir football polling backend'i yeni bir olay bulduğunda Function'a POST
eder:

```json
{
  "providerMatchId": "12345",
  "providerEventId": "event-987",
  "eventType": "goal",
  "occurredAt": "2026-08-15T18:42:00Z",
  "title": "⚽ Gol!",
  "body": "Ev Sahibi 1 - 0 Deplasman",
  "payload": {}
}
```

Header: `x-event-secret: EVENT_INGEST_SECRET`. Desteklenen tipler: `goal`,
`yellow_card`, `red_card`, `substitution`, `match_start`, `halftime`, `fulltime`.
Database event ve cihaz bazında deduplication uygular.

## 6. Cihaz testleri

1. İki kullanıcıyla aynı maçta farklı tercihleri kaydet.
2. `user_devices` içinde kullanıcı/cihaz token'ının oluştuğunu kontrol et.
3. Aynı event'i iki kez gönder; tek bildirim geldiğini kontrol et.
4. Foreground, background ve terminated durumlarında bildirime dokununca aynı
   Match Room'un açıldığını kontrol et.
5. Logout sonrası eski token'a teslimat yapılmadığını kontrol et.
6. iOS iznini reddet; tekrar sistem popup'ı beklemek yerine uygulamanın Ayarlar
   yönlendirme açıklamasını gösterdiğini doğrula.
