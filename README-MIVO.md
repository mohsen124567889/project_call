# Mivo Social

Mivo Social is an Arabic-first Flutter social app for Android.

## Current foundation
- Firebase email/password registration and sign-in.
- Password reset.
- Firestore user profiles.
- User search, friend requests, and accepted friend contacts.
- Dark UI foundation.

## Firebase
- Project: `webchat-e4b06`
- Android application ID: `com.mohsen.mivosocial`
- Firebase options are configured in `lib/firebase_options.dart`.

Enable Email/Password in Firebase Authentication and configure Firestore before testing live account flows.

## Firestore rules
`firestore.mivo.rules` contains Mivo collection rules as a separate starting point. Do not overwrite the existing project's deployed rules. Review and merge these match blocks into the existing ruleset, then test with the Firebase Emulator Suite before deployment.

## Build
GitHub Actions workflow: **Build Mivo Social APK**. Run it manually from Actions or push to `feature/mivo-social-launch`. The release APK is uploaded as the `mivo-social-release` artifact.

## Roadmap
Feed and posts, comments/reactions, media uploads, stories, short videos, direct messages, notifications, voice/video calls, creator tools, and moderation are not represented as complete until implemented and tested.
