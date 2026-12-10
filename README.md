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

## Gym workspace

Open **Bilvok AI → Gym** for Pulse Fitness. Select a branch or use the owner’s combined view. The sample includes members, attendance, renewals, fees, classes, payroll, inventory and reports. **Voice** supports Malayalam and English questions, follow-ups, spoken answers and reviewed changes. Audio requires microphone access and a Gemini key. **More** includes additional operations and role previews.

**Bilvok AI → Gym Assistant & Desk** opens a separate training dataset with 500 members per branch and 24 months of history. Open **Member desk** to manage visits, balances, plan changes and personal training. Its branch selector also scopes the assistant’s reports and conversation. Both gym demos keep sample changes for the current day.

## Direct Gemini demo

Open Home → initials → Settings → Gemini API key. Paste your own key from https://aistudio.google.com/apikey and tap **Test & save**. The test sends a short synthetic prompt to Google and uses API quota. The key is stored in platform secure storage only after a valid response. Replace it here or use **Remove key**. Removing the key from this device does not revoke it in Google AI Studio.

The demo sends the selected input or a question and up to 30 matching excerpts directly to Google using gemini-3.5-flash-lite. Review generated results. Local storage and search do not require a key. Client-side keys are for personal testing only. Never distribute a shared key. The Node gateway remains a separate reference implementation and is unused by this app.

Android demo builds have the package suffix .direct and separate local storage to preserve older installations. Keep the old app installed to retain its data.

## Optional integrations and limits

* Email verification uses SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY as dart-defines with a six-digit email OTP template. This verifies an address for the device workspace. It does not create per-user cloud storage, session refresh or remote account deletion. Use local mode if unconfigured.
* Billing uses RC_ANDROID and RC_IOS public RevenueCat SDK keys as dart-defines. Configure monthly packages with identifiers premium and pro in the current offering and matching active entitlement IDs. Prices and purchase controls need a valid offering. Test with store sandbox accounts first. Usage meters are local estimates. Server quota enforcement and automatic entitlement reconciliation are not included.
* The launch lock checks device authentication on cold start. Keys are held by platform secure storage. The device store encrypts files and records with AES-GCM. Data export is plain JSON and can include base64 attachments. There is no remote backup. Local deletion does not unsubscribe a store purchase or delete a hosted identity.
* Notifications are inexact and require OS permission. The nearest 55 future reminders are scheduled, and completing a recurring item creates the next one. Morning brief delivery uses the UTC equivalent of the selected local time. Resave schedules after a time zone change. Recording controls and native permission prompts are platform-specific.
* Interface copy is English. The language preference is provided to the AI service. The source implements the design flows with real empty, form and error states. Some mockup actions differ, including local account deletion, JSON-only export, original file handling, and recording review instead of live speech transcription.

## Review and build

    python3 -m pip install pymupdf
    python3 tools/compare.py
    flutter build apk --debug

After successful Flutter tests, build/screens contains the 48 fixture renders. The comparison script places each render alongside its source page in build/side-by-side.pdf. This is a manual design review aid. Mock data is confined to tests. An optional manual GitHub Actions workflow is included for a repository with this directory at its root. It runs checks, produces the comparison PDF and builds a debug APK. No code has been pushed or deployed.

Local authoring checks covered route IDs, dependency boundaries, SVGs, native-source constraints and mocked gateway tests. A Flutter SDK was unavailable during authoring. Dependency resolution, analyzer output, Flutter tests, visual parity, native builds, real device permissions, billing, OTP and live Gemini calls remain unverified.

Font and icon notices are in assets/copyright, assets/Apache-2.0 and assets/Lucide-LICENSE.txt.
