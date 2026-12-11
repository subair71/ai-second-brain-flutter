# Ultimate Fitness

A white-label Flutter gym app with a cream, burgundy and gold member experience based on the supplied 29-screen IronPulse design. Playfair Display headings and Inter text are bundled for offline rendering.

## Try it

Open **Explore sample gym** on the first screen and select **Member**. Book a class or join its waitlist, log a workout set, record a measurement, add a meal, view a QR pass or simulate a purchase. Changes persist on that device. Profile → Personal details opens goal setup. The waveform near the top opens the member voice assistant. Sample voice uses a Gemini key on the device. Sample payments, messages, passes and rewards have no external effect.

**Owner setup** opens the existing local or shared gym. Returning to local owner records requires device authentication. A manual shared connection requires the owner key each time. Existing gym names, branches and logs keep their storage keys. The newer **Member operations** panel in a connected owner workspace reads real member accounts and INR receipts, scans short-lived passes and answers member messages. The existing owner desk uses its original AED ledger and Gulf business date. Member commerce uses INR and Indian business dates. The two ledgers are maintained separately.

## One app, four roles

The Android build installs as Ultimate Fitness (`com.bilvok.ultimatefitness`). One app and one Node service serve all four workspaces. Choose a role in the offline sample. In live mode, Supabase verifies identity and the Node server resolves the role for the selected gym. Every new account starts as a member.

| Role | Workspace |
|---|---|
| Member | Personal bookings, gym pass, workouts, payments, progress and voice |
| Staff | Front-desk QR scans, attendance totals and class schedule |
| Admin | Staff tools, member directory, support replies and gym announcements |
| Owner | Admin tools, settled revenue, role assignment and the full owner desk |

To use the distributed APK with a live backend, set `SUPABASE_ANON_KEY` on Node to your Supabase public **publishable** key, then give the gym the link `https://YOUR_API_HOST/join/GYM_ID`. In the app, paste this into **Connect your gym** and confirm the server and sign-in service. The Android build uses `com.bilvok.ultimatefitness://login-callback` for OAuth. Sign out and disconnect to switch gyms. Fixed white-label builds can also use the build defines below.

For first-time owner setup, sign in, finish the member profile and choose **Profile → Activate owner account** with that gym’s private provisioning key. A server operator can also run `node server/member.mjs grant-owner GYM_ID MEMBER_ID`. Once a colleague has signed in to the gym, the owner can open their account on the Owner dashboard and assign Member, Staff or Admin. The server verifies each privileged request against the current role and tenant, including requests from previously issued sessions. Role changes are recorded in SQLite. The sample role picker only operates on local fixtures.

## Node.js backend

Node 24 is the public API. SQLite stores tenant credentials, member data, idempotency keys and payment state. Node also serves the existing owner API. Its shared Flutter domain rules compile to JavaScript at image build time. A single Node process writes both ledgers to a durable SQLite volume. Only the Node port is published, bound to loopback for an HTTPS reverse proxy.

```sh
docker compose up -d --build
docker compose exec api node server/member.mjs create "Atlas Fitness" "Main,North"
docker compose exec api node server/member.mjs catalog GYM_ID assets/member_catalog.json
```

Replace GYM_ID with the returned gym ID. Give the separate owner secret only to authorized owners. Import a gym-reviewed catalog for live pricing, class times, inventory and trainers. Set the optional catalog `contact` object with the gym’s `phone`, `whatsapp` (international number) and `address` to enable call, chat and directions in Support. The included catalog matches the sample. Catalog import does not add fictional member accounts. For a single-process member API, run `GYM_DB=/path/to/gyms.sqlite node server/member.mjs`. For owner writes outside Docker, first run `mkdir -p build/server && dart compile js -O2 server/owner_rules.dart -o build/server/owner_rules.js`.

Use a private writable volume. Restrict ingress to the HTTPS reverse proxy, apply per-IP request limits and configure SQLite online backups with restore drills. Set secret environment variables through the deployment secret store. Keep them out of the APK, source control and logs.

| Setting | Purpose |
|---|---|
| SUPABASE_URL, SUPABASE_ANON_KEY | Verify signed-in identity with the project auth service |
| RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET, RAZORPAY_WEBHOOK_SECRET | Server-side membership and store checkout |
| RAZORPAY_PLAN_IDS | Per-gym recurring plans, e.g. `{"GYM_ID":{"Gold":{"id":"plan_…","months":3,"cents":849600}}}`. The provider plan price, currency and cadence must match. |
| GEMINI_API_KEY, GEMINI_MODEL | Live member voice processing. Model must accept audio and JSON responses. |
| GYM_WEB_ORIGIN | Exact browser origin when hosting the web client separately |

Configure Supabase Phone/SMS, Google, Apple and email authentication in the selected project. Allow `com.bilvok.gym://login-callback` for native OAuth redirects. Register the external identity provider credentials and verify the callback on each supported device. Forward the raw Razorpay webhook body to `POST /v2/payments/webhook`. Subscribe to `payment_link.paid` and subscription lifecycle/charge events. The server grants paid access after a matching signed event. For delayed or ambiguous payment creation, reconcile the local order reference with the merchant dashboard before retrying.

## Build and acceptance

```sh
python3 tools/mobile.py
node --test test/*.mjs
flutter analyze --no-fatal-warnings --no-fatal-infos
flutter test
flutter build apk --debug
```

A clean platform build can be branded per gym. Set `GYM_APP_LABEL`, a unique reverse-domain `GYM_APP_ID`, `GYM_APP_ICON` (square PNG) and `GYM_AUTH_SCHEME` before running `tools/mobile.py`. Set the same `GYM_AUTH_SCHEME` as a Dart build define and allow its login callback in Supabase. Set `GYM_MONOGRAM` for the welcome mark. The default Android package stays `com.bilvok.second_brain.gym`.

For live member access pass the public build defines `GYM_SERVER=https://…`, `GYM_CODE=…`, `GYM_NAME=…`, `SUPABASE_URL=…` and `SUPABASE_ANON_KEY=…` using `--dart-define` for each. The default build supports offline member preview and manual owner connections. The Android workflow verifies the APK package ID, signature and checksum. Screen previews are rendered by the Flutter widget tests at phone width.

Before a store release, set GYM_UPLOAD_KEYSTORE (absolute path), GYM_UPLOAD_ALIAS, GYM_UPLOAD_STORE_PASSWORD and GYM_UPLOAD_KEY_PASSWORD in the build environment, then run `flutter build appbundle --release` with the public build defines. The release build requires your upload key. Configure the real provider projects and HTTPS domain. Exercise OTP delivery and OAuth redirects, a test merchant capture/refund and recurring charge, QR scans, microphone permission, spoken replies and notification permissions on actual target devices. Live features require these external services. Profile → Connected devices can import the current gym day’s step total, with read-only consent, from Apple Health or Android Health Connect. Manual step entry is also available. The app targets Android 8+ and iOS 14+; for iOS enable HealthKit on the signing profile. Verify health permission and watch-source step totals on physical devices. Trainer contact is in-app text chat.
