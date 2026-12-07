# Mivo — Architecture

## Product
Mivo is an original, Arabic-first, camera-first social communication app inspired by common social messaging patterns. It does not reuse Snapchat branding, proprietary source code or assets.

## Client
- Flutter / Dart for Android; target device: Black Shark 5.
- Android application ID: `com.mohsen.mivosocial`.
- Arabic RTL interface and dark camera-first navigation.
- Feature modules: profiles, friends, 1:1 and group chat, camera/media, stories, short-video discovery, opt-in location sharing, voice/video calls, notifications, privacy and safety.

## Backend
The current Android client connects to the shared Firebase project `webchat-e4b06`.
- Firebase Authentication for account identity.
- Cloud Firestore for profiles, friends, conversations, messages, stories and feed metadata.
- Firebase Storage for user media.
- Firebase Cloud Messaging for push notifications.
- LiveKit may be added for real-time audio/video transport after the core messaging foundation is stable.

Because the Firebase project is shared with other apps and websites, every Mivo-owned Firestore collection and Storage path must be isolated with the `mivo_` prefix. Never replace the shared project's complete ruleset or change other apps' collections.

## Initial data domains
- `mivo_users`: public profile fields only (uid, displayName, photoURL, timestamps); do not store email addresses here.
- Planned collections: `mivo_usernames`, `mivo_friends`, `mivo_chats`, `mivo_messages`, `mivo_stories`, `mivo_posts`, `mivo_notifications`, `mivo_fcmTokens`.

## Security requirements
- Restrict each user's profile updates to that user's UID and approved fields.
- Users can only read conversations they belong to.
- Verify sender membership for every message write.
- Keep private media in protected Storage paths and validate ownership.
- Location sharing is opt-in, revocable and time-limited.
- Never ship Firebase Admin/service-account credentials, LiveKit secrets or signing keys in the mobile app.
- Add rate limits, abuse reporting, blocking, retention controls and account deletion before public launch.
- Test combined Firestore rules because this Firebase project is shared.

## Delivery phases
1. Flutter Android foundation, Firebase initialization and Authentication.
2. Isolated Firestore profiles, usernames and friends.
3. Private/group messaging, receipts and push notifications.
4. Camera capture, media upload, stories and 24-hour expiry.
5. LiveKit voice/video calls and call notifications.
6. Short-video discovery, optional map and privacy controls.
7. QA on Black Shark 5, performance, security review and signed APK.

## Current status
The first Firebase Authentication foundation is committed on branch `mivo/firebase-foundation`. Chat, camera capture, stories, map, discovery and calling still require implementation and testing against live services.
