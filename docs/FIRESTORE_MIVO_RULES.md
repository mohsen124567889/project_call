# Mivo Firestore rules addition

Firebase project `webchat-e4b06` is shared with other apps and websites.
**Do not replace the existing rules.** Add these helper functions and match
blocks inside the existing `service cloud.firestore` and database documents
match. Keep every other app's rules unchanged.

```firestore
function mivoSignedIn() {
  return request.auth != null;
}

function mivoIsMe(uid) {
  return mivoSignedIn() && request.auth.uid == uid;
}

match /mivo_users/{uid} {
  // Profiles expose only display name and avatar fields; never store private data here.
  allow read: if mivoSignedIn();
  allow create: if mivoIsMe(uid)
    && request.resource.data.keys().hasOnly([
      'uid', 'displayName', 'photoURL', 'createdAt', 'updatedAt'
    ])
    && request.resource.data.uid == uid;
  allow update: if mivoIsMe(uid)
    && request.resource.data.uid == uid
    && request.resource.data.diff(resource.data).affectedKeys().hasOnly([
      'displayName', 'photoURL', 'updatedAt'
    ]);
  allow delete: if mivoIsMe(uid);
}

match /mivo_friend_requests/{requestId} {
  allow read: if mivoSignedIn()
    && (resource.data.fromUid == request.auth.uid
      || resource.data.toUid == request.auth.uid);
  allow create: if mivoSignedIn()
    && request.resource.data.fromUid == request.auth.uid
    && request.resource.data.toUid is string
    && request.resource.data.toUid != request.auth.uid
    && request.resource.data.status == 'pending'
    && requestId == request.auth.uid + '_' + request.resource.data.toUid
    && request.resource.data.keys().hasOnly([
      'fromUid', 'toUid', 'fromName', 'toName', 'status', 'createdAt'
    ]);
  allow update: if mivoSignedIn()
    && resource.data.toUid == request.auth.uid
    && resource.data.status == 'pending'
    && request.resource.data.fromUid == resource.data.fromUid
    && request.resource.data.toUid == resource.data.toUid
    && request.resource.data.status in ['accepted', 'rejected']
    && request.resource.data.diff(resource.data).affectedKeys().hasOnly([
      'status', 'respondedAt'
    ]);
  allow delete: if false;
}

match /mivo_friends/{ownerUid}/contacts/{friendUid} {
  allow read: if mivoIsMe(ownerUid);
  // Both contact records are written in the same atomic batch as acceptance.
  allow create: if mivoSignedIn()
    && request.resource.data.uid == friendUid
    && (
      (ownerUid == request.auth.uid
        && getAfter(/databases/$(database)/documents/mivo_friend_requests/$(friendUid + '_' + ownerUid)).data.status == 'accepted')
      ||
      (friendUid == request.auth.uid
        && getAfter(/databases/$(database)/documents/mivo_friend_requests/$(ownerUid + '_' + friendUid)).data.status == 'accepted')
    );
  allow update, delete: if mivoIsMe(ownerUid);
}
```

## Required Firebase setup

1. In Firebase Authentication, enable **Email/Password** sign-in.
2. Append the rules above to the existing Firestore rules; do not overwrite them.
3. Publish the combined rules.
4. Test with two separately registered accounts. Account A searches for account B,
   sends a request; B accepts it; both should then see each other in their friends list.

The app currently searches public Mivo profiles by display name. Firestore may
request a single-field index for the incoming request query; if it does, follow
the index link shown in the Firebase error.

No fake users are seeded. Real users appear only after they install the app and
register.