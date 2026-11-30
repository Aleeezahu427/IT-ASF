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
`users/{parentUid}/children`. The `manageChildAccount` callable updates a
child's Firebase Authentication display name and Firestore profile, or deletes
the child's Auth account, profile, and username lookup record.
The existing owner-scoped Firestore rules allow parents to list child profiles;
the callable uses the Admin SDK for Auth and username cleanup.

Deploy the callable from this directory after signing in with the Firebase CLI:

```sh
firebase login
firebase deploy --only functions:manageChildAccount
```

Cloud Functions deployment may require the Firebase project to use the Blaze
plan and enable the required Google Cloud APIs. The Firebase CLI reports any
project setup that is still needed.
