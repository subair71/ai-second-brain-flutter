# AI Second Brain · native Flutter source

This project implements the 48 design routes in Dart for Android and iOS. The UI uses Flutter widgets, the original orb artwork, bundled vector icons, a purple and navy theme, and Open Sans. The supplied PDF is included as design-reference.pdf for review. It is never embedded in the application. System bars, fonts, data, keyboard, accessibility settings and platform pickers can change the appearance.

## Start

Use Flutter stable with Dart 3.8 or newer, Python 3.10+, and the Android SDK with JDK 17. For iOS, use macOS, Xcode, CocoaPods and your signing team. In the extracted project directory run

    python3 tools/check.py
    python3 tools/mobile.py
    dart format lib test
    flutter analyze
    flutter test
    flutter run

The bootstrap script generates Android and iOS host projects with the installed Flutter SDK and adds the application permissions, Android notification receivers, activity, theme and desugaring configuration. It skips copying an existing platform directory. Review the resulting native settings before release. Generated platform folders, downloaded packages and signing material are not supplied.

Choose **Get started → Use local mode** to start without service credentials. Your local workspace starts empty. Tap the initials on Home for Settings. Recording, reminders, search, local text and attachment storage use the device. Turn on image and PDF processing in AI preferences before requesting analysis. Audio transcription happens after recording and explicit submission. Capture is limited to 3 minutes. File import is limited to 8 MiB. The editor supports changes before saving.

## Architecture

| Directory | Responsibilities |
| --- | --- |
| lib/domain | Pure Dart entities, repository contracts, note edits, recurrence, context selection, AI consent and source validation |
| lib/application | Riverpod composition root, typed providers, state notifier and sequential persistence |
| lib/data | Encrypted records, secure keys, native media and notifications, OTP, billing and Gemini network adapters |
| lib/presentation | Shared Flutter components and feature screens using ConsumerWidget and HookConsumerWidget |
| server | Node gateway for Gemini using a validated JSON response schema |
| test | Domain tests, 48 widget render cases and mocked gateway tests |

The project uses ProviderScope overrides for injection. Business state and screen selections live in Riverpod. Flutter hooks own disposable text controllers and timers. The domain has no package imports. Replace Store, Intelligence, Alarms, Plans and Identity through the corresponding providers. The node gateway only handles network calls. It does not serve a user interface.

## Private Gemini gateway

Run the gateway on a private host with Node 22 or newer. In Bash, enter the key at the hidden prompt.

    read -rs -p 'Gemini key ' GEMINI_API_KEY
    export GEMINI_API_KEY
    node server/start.mjs

The gateway listens on loopback port 8791. Use a private HTTPS reverse proxy with a request limit of at least 12 MB and timeout above 75 seconds. Pass only its HTTPS origin into Flutter.

    flutter run --dart-define=BRAIN_SERVER=https://your-private-host.example

In **Settings → Gemini connection**, enter the temporary server pairing token from the server console. To keep it across restarts use a strong random BRAIN_TOKEN server environment variable of at least 24 characters. Keep GEMINI_API_KEY on the server only. GEMINI_MODEL defaults to gemini-3.5-flash-lite and can be changed to a model supporting structured JSON and the required input types. No credentials are bundled.

The gateway uses one shared access token for a private installation. Do not expose this configuration as a public multi-tenant API. AI sends the selected input, or a question and up to 30 text excerpts, to the gateway and Google. Verify generated answers and dates. A note-specific question restricts retrieval to that note. Retrieval uses lexical ranking. The gateway tests run with node --test test/*.mjs and a simulated provider.

## Optional integrations and limits

* Email verification uses SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY as dart-defines with a six-digit email OTP template. This verifies an address for the device workspace. It does not create per-user cloud storage, session refresh or remote account deletion. Use local mode if unconfigured.
* Billing uses RC_ANDROID and RC_IOS public RevenueCat SDK keys as dart-defines. Configure monthly packages with identifiers premium and pro in the current offering and matching active entitlement IDs. Prices and purchase controls need a valid offering. Test with store sandbox accounts first. Usage meters are local estimates. Server quota enforcement and automatic entitlement reconciliation are not included.
* The launch lock checks device authentication on cold start. Keys are held by platform secure storage. The device store encrypts files and records with AES-GCM. Data export is plain JSON and can include base64 attachments. There is no remote backup. Local deletion does not unsubscribe a store purchase or delete a hosted identity.
* Notifications are inexact and require OS permission. The nearest 55 future reminders are scheduled, and completing a recurring item creates the next one. Morning brief delivery uses the UTC equivalent of the selected local time. Resave schedules after a time zone change. Recording controls and native permission prompts are platform-specific.
* Interface copy is English. The language preference is provided to the AI service. The source implements the design flows with real empty, form and error states. Some mockup actions differ, including local account deletion, JSON-only export, original file handling, and recording review instead of live speech transcription.

## Review and build

    python3 -m pip install pymupdf
    python3 tools/compare.py
    flutter build apk --debug --dart-define=BRAIN_SERVER=https://your-private-host.example

After successful Flutter tests, build/screens contains the 48 fixture renders. The comparison script places each render alongside its source page in build/side-by-side.pdf. This is a manual design review aid. Mock data is confined to tests. An optional manual GitHub Actions workflow is included for a repository with this directory at its root. It runs checks, produces the comparison PDF and builds a debug APK. No code has been pushed or deployed.

Local authoring checks covered route IDs, dependency boundaries, SVGs, native-source constraints and mocked gateway tests. A Flutter SDK was unavailable during authoring. Dependency resolution, analyzer output, Flutter tests, visual parity, native builds, real device permissions, billing, OTP and live Gemini calls remain unverified.

Font and icon notices are in assets/copyright, assets/Apache-2.0 and assets/Lucide-LICENSE.txt.
