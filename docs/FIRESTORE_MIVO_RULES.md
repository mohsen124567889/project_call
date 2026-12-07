# Mivo Firestore rules addition

The Firebase project `webchat-e4b06` is shared with other apps and websites.
Do not replace the existing rules. Add only this match block **inside**
`service cloud.firestore { match /databases/{database}/documents {` before
the final closing braces. It grants access only to Mivo's prefixed profile path.

```firestore
function mivoSignedIn() {
  return request.auth != null;
}

function mivoIsMe(uid) {
  return mivoSignedIn() && request.auth.uid == uid;
}

match /mivo_users/{uid} {
  allow read: if mivoSignedIn();
  allow create: if mivoIsMe(uid)
    && request.resource.data.keys().hasOnly([
      'uid', 'displayName', 'email', 'photoURL', 'createdAt', 'updatedAt'
    ])
    && request.resource.data.uid == uid;
  allow update: if mivoIsMe(uid)
    && request.resource.data.uid == uid
    && request.resource.data.diff(resource.data).affectedKeys().hasOnly([
      'displayName', 'photoURL', 'updatedAt'
    ]);
  allow delete: if mivoIsMe(uid);
}
```

This is a scoped addition, not a replacement for the shared project's rules.
Do not publish until the existing rules are preserved and the combined rules
have been tested in Rules Playground or the Firebase Emulator.
