# Bilvok Gym

A native Flutter gym workspace for owners. The dashboard, member directory, attendance, fees, classes, stock, reports and voice assistant open under the selected gym’s identity. The sample gym contains fictional records. New local and shared gyms start empty.

## Android

Run `python3 tools/mobile.py` with the Flutter SDK, then `flutter test` and `flutter build apk --debug`. The Android workflow builds, verifies and uploads the installable APK. On first launch, choose a shared gym, a gym stored on this device or the sample. More → Switch gym returns to this choice.

## Shared service

On a host with Dart, SQLite and this checkout’s package configuration, use a durable volume and set `GYM_DB` to the database path. Provision each gym separately:

```sh
dart run server/gym.dart create "Atlas Fitness" "Main,North" 175C51
dart run server/gym.dart
```

The create command prints a newly generated owner credential. Give it only to that gym's authorized owners. The service stores its hash and looks up the gym from the credential on every request. Clients cannot select a different tenant in a request body. The same gym key works on multiple owner devices. The service validates commands, serializes writes and rejects outdated revisions. Use the refresh action in the gym header to fetch another device's changes. Back up the SQLite database using SQLite's backup facilities.

The service listens on loopback port 8792 by default. Terminate HTTPS at a reverse proxy forwarding `/v1/gym` to that listener. Enter the HTTPS origin and gym credential in **Connect to a shared gym**. Each gym supports one to three named branches. Business dates use Gulf Standard Time and amounts are in AED. All connected devices have owner access. Role previews are available only in the sample gym.

## Voice

Open **Ask about your gym** or **Voice → Tap to speak**. Add a Gemini API key when prompted and allow microphone access. Voice shows the transcript, reads replies aloud, and listens again after a spoken answer. The repeat control switches to tap-to-talk. You can interrupt playback, discard a recording, end the session or type instead. Changes require confirmation. Spoken audio and AI requests go to Google. Manual gym forms and reports work without an AI key.
