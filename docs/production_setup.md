# Production Setup

This checklist documents a future release. None of these deployment or credential
steps are required for the portfolio build.

## Supabase

1. Create a production project and store its URL and publishable/anon key in the
   release environment.
2. Apply every file in `supabase/migrations` in timestamp order and verify RLS.
3. Deploy the Edge Functions under `supabase/functions`.
4. Add football-provider and Firebase Admin credentials only as Edge Function
   secrets. Never add `service_role` to Flutter.

## Firebase

1. Register Android and iOS apps with the production bundle/application IDs.
2. Add `google-services.json` and `GoogleService-Info.plist` using the documented
   platform-specific setup; do not commit private server credentials.
3. Enable Cloud Messaging and grant the server/Edge Function only the required
   Firebase Admin permission.
4. Set `FIREBASE_ENABLED=true` and `PUSH_NOTIFICATIONS_ENABLED=true` only after
   native configuration is complete.

## Apple

1. Join the Apple Developer Program and register the final bundle identifier.
2. Enable Sign in with Apple and Push Notifications capabilities.
3. Create an APNs authentication key and store the `.p8` outside the repository.
4. Configure distribution certificates/profiles and App Store Connect signing.

## Google

1. Configure OAuth consent and platform client IDs for Google Sign-In.
2. Register Play App Signing keys and create the Play Console application.
3. Enable `GOOGLE_AUTH_ENABLED` only after OAuth redirect URLs and fingerprints
   are verified.

## Football API

1. Select the production provider and configure its API key as a server secret.
2. Route ingestion through the existing provider/repository and Edge Function
   boundaries; never expose a provider secret in Flutter.
3. Set `REAL_FOOTBALL_API_ENABLED=true` after rate limits and monitoring are set.

## Store Release

1. Configure Android upload/release signing and iOS distribution signing.
2. Complete privacy manifests, privacy policy, data-safety forms, notification
   disclosures, account deletion, and store metadata.
3. Create release-specific environment configuration with sample data disabled
   if real ingestion is enabled.
4. Run analysis, tests, signed release builds, and device smoke tests before
   submission.
