# Mivo — Architecture

## Product
Mivo is an original, Arabic-first, camera-first social communication app inspired by common social messaging patterns. It does not reuse Snapchat branding, proprietary source code or assets.

## Client
- Flutter / Dart, Android-first; target device: Black Shark 5.
- Arabic RTL interface and dark camera-first navigation.
- Feature modules: profiles, friends, 1:1 and group chat, camera/media, stories, short-video discovery, opt-in location sharing, voice/video calls, notifications, privacy and safety.

## Backend selection
- Supabase: PostgreSQL, Auth, Realtime, Storage and Edge Functions.
- LiveKit: real-time audio/video rooms and media transport.
- Push provider: Android notifications for messages, stories and calls.

## Core data domains
profiles, friendships, conversations, conversation_members, messages, message_receipts, media_assets, stories, story_views, calls, call_participants, blocks, reports and notification_tokens.

## Security requirements
- Enable Row Level Security on every user-owned table.
- Users can only read conversations they belong to.
- Verify sender membership for every message write.
- Keep private media in private buckets and use short-lived signed URLs.
- Location sharing is opt-in, revocable and time-limited.
- Never ship service-role keys or LiveKit API secrets in the mobile app.
- Add rate limits, abuse reporting, blocking, retention controls and account deletion before public launch.

## Delivery phases
1. Flutter Android foundation and navigation shell.
2. Supabase project, schema, RLS, authentication and profiles.
3. Friends, private/group messaging, receipts and push notifications.
4. Camera capture, media upload, stories and 24-hour expiry.
5. LiveKit voice/video calls and call notifications.
6. Short-video discovery, optional map and privacy controls.
7. QA on Black Shark 5, performance, security review and signed APK.

## Current status
The initial Flutter UI shell is a prototype. Chat, camera capture, stories, maps, discovery and calling are not connected to production services yet.
