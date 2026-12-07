# Mivo

Mivo is an Arabic-first, camera-first social communication app for Android, with a Snapchat-inspired experience and original branding.

## Current build
This repository bundle contains the first Flutter UI shell and navigation foundation. Chat, camera, stories, map, discovery and calling screens are UI foundations only; they are not yet connected to live backend services.

## Technology direction
- Flutter / Dart for the Android-first client
- Supabase for PostgreSQL, authentication, realtime data, storage and server functions
- LiveKit for real-time voice and video calls
- Push notifications for messages, stories and calls

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the architecture, security requirements and phased roadmap.

## Run locally
Install Flutter stable, then run:

```bash
flutter create --platforms=android --project-name=mivo .
flutter pub get
flutter run
```

## Build APK
Open Actions → Build Mivo APK → Run workflow. The generated APK is published as the `mivo-android-apk` workflow artifact.

## Security
Do not commit Supabase service-role keys, LiveKit secrets, signing keys or private credentials.
