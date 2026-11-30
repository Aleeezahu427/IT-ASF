# remindme

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Child account management

The parent settings page reads child profiles from
`users/{parentUid}/children`. On the Firebase Spark plan, renaming a child
updates that Firestore profile directly. Removing a child deletes the profile,
which prevents future sign-ins to the app; the Firebase Authentication user
cannot be deleted by the parent, and the username remains reserved. A child
with an already active session may remain signed in until that session ends.

The Firestore rules in `firestore.rules` allow parents to manage their own
profiles and child profiles, and allow a child to read their nested profile
and update only their own name and avatar fields. Publish them from this
directory after selecting the correct Firebase project:

```sh
firebase login
firebase use remindme-91b19
firebase deploy --only firestore:rules
```

Deleting a child's Firebase Authentication user requires a trusted Admin SDK
backend. The existing `functions/` code is optional for that approach and may
require the Firebase project to use the Blaze plan.

Avatar choices and their background colors are stored in each Firestore
profile document, so they sync across signed-in devices without Firebase
Storage. Child accounts may update only their own name and avatar fields;
parents retain management access to their child profiles.
