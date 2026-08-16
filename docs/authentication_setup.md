# Authentication setup

## Environment

Copy `.env.example` to `.env` and set:

- `SUPABASE_URL`: Supabase project URL.
- `SUPABASE_ANON_KEY`: Supabase Dashboard'dan alınan client-safe anon key. Never put the service-role key in the app.
- `AUTH_REDIRECT_URL`: mobile deep link; default is `com.soccerchat.soccerChat://login-callback/`.

Add the exact `AUTH_REDIRECT_URL` to **Supabase Dashboard → Authentication → URL Configuration → Redirect URLs**. Run the SQL in `supabase/migrations` before testing registration.

## Email and password

Enable the Email provider in Supabase Authentication. Decide whether email confirmation is required and configure the confirmation email template and production Site URL.

## Google

TODO before release:

1. Create OAuth credentials in Google Cloud Console and configure the consent screen.
2. Add the Supabase provider callback URL shown in Dashboard to Google's authorized redirect URIs.
3. Enter the Google client ID and secret in **Supabase → Authentication → Providers → Google**.
4. Add Android SHA-1/SHA-256 fingerprints and iOS bundle ID when native provider requirements demand them.
5. Keep the app deep-link redirect URL in Supabase's allow list.

The application uses Supabase's browser OAuth flow, so missing Google credentials produce a handled Turkish error and do not break compilation.

## Apple

TODO before release:

1. Enable **Sign in with Apple** for the app identifier in Apple Developer.
2. Create and configure a Services ID, private key, Team ID and Key ID.
3. Configure Supabase's Apple callback URL as the return URL.
4. Enter Apple credentials in **Supabase → Authentication → Providers → Apple**.
5. In Xcode, add the Sign in with Apple capability before App Store release if using native Apple sign-in later.

The current implementation uses Supabase browser OAuth and compiles without Apple credentials.

## Phone OTP

TODO before release:

1. Enable Phone authentication in Supabase.
2. Configure a supported SMS provider and its credentials in the Supabase Dashboard.
3. Configure rate limits, CAPTCHA and production SMS templates.
4. Test numbers must use E.164 format, such as `+905xxxxxxxxx`.

## Deep links

Android and iOS currently register `com.soccerchat.soccerChat://login-callback/`. If the application ID/bundle ID changes, update `.env`, `AndroidManifest.xml`, `Info.plist`, and Supabase Redirect URLs together.

## Test scenarios

1. Cold start without a session routes Splash → Login.
2. Cold start with a valid persisted session routes Splash → Home.
3. Valid email/password signs in; invalid credentials show a Turkish error.
4. Registration rejects invalid or duplicate usernames; valid registration creates exactly one profile.
5. Username length, character and case-insensitive uniqueness constraints work in PostgreSQL.
6. Google/Apple cancellation or missing provider credentials leaves the user on Login and shows an error.
7. Phone OTP sends to E.164 numbers; invalid/expired OTP shows a Turkish error; valid OTP authenticates.
8. Sign out clears the session and routes to Login.
9. An authenticated user can read another profile but cannot update it.
10. A user can update their own profile; `updated_at` changes automatically.
11. The client cannot set `subscription_tier` safely through UI; before premium launch add a stricter column-level/server-side entitlement policy.
