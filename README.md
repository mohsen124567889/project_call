# Mivo

Mivo is an Arabic-first, camera-first social communication app for Android, with an original Snapchat-inspired experience and branding.

## Current implementation
- Flutter / Dart Android client.
- Firebase initialization for the registered Android app `com.mohsen.mivosocial`.
- Firebase Authentication email/password sign-in and account creation.
- Initial profile documents isolated under the `mivo_users` Firestore collection.
- Existing chats, camera, stories, map and discovery screens remain UI foundations while their live services are implemented in phases.

## Firebase project
- Project ID: `webchat-e4b06` (shared Firebase project).
- Mivo-owned Firestore collections must use the `mivo_` prefix.
- Do not replace shared Firestore rules or modify collections used by other apps.
- Public profile documents must not contain private email addresses.
- Never commit service-account keys, Admin SDK credentials, signing keys or private API secrets.

## Android package
`com.mohsen.mivosocial`

## Build APK
Open GitHub Actions → Build Mivo Social APK. Select the `mivo/firebase-foundation` branch for the current development build. The generated APK is uploaded as the `mivo-social-android-apk` artifact.

## Security
See [docs/FIRESTORE_MIVO_RULES.md](docs/FIRESTORE_MIVO_RULES.md) for the scoped Firestore rules addition. Merge it into the shared rules only after reviewing and testing the complete ruleset.
