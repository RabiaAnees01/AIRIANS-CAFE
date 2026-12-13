# Firebase rules setup

The app reads authenticated menu items, a user's own profile, orders, and
notifications, plus role-scoped vendor/admin data. Users can update their own
notification read markers; notification documents are read only by their
recipient and are created or deleted by admins. Permission-denied screens now
explain that the project rules need administrator attention instead of showing
an unexplained Firestore exception.

The checked-in `firestore.rules` and `storage.rules` restrict access by
authenticated account and role. Self-service account creation is limited to
students; vendor and admin accounts must be provisioned by a trusted
administrator (for example, with the Firebase Admin SDK). Do not grant a role
by allowing a client to write its own `users/{uid}.role` field.

Android Firebase configuration is read from
`android/app/google-services.json`; its package name must match
`com.aumc.aumc_cafeteria` and its project ID must be `airianscafe-f16cd`.
The Google Services Gradle plugin is applied by the Android app module.

Vendors and admins can mark menu items as featured deals in the menu editor.
This only adds a promotional badge and Deals filter; it does not change item
prices. Student order quantities are checked against the item's configured
stock, and vendors advance orders through Received, Preparing, Ready, and
Completed.

Payment state is stored on the order document; this client does not read or
write a separate `payments` collection. Payments run in sandbox mode by
default, so configure and verify the trusted payment backend before accepting
real payments.

After confirming the Firebase CLI is authenticated to the intended account,
deploy these files to the requested project with:

```sh
firebase deploy --only firestore:rules,storage --project airianscafe-f16cd
```

The deployed rules control actual Firebase access; adding rules to this
repository does not change the live Firebase project until that command
succeeds. The app's vendor order stream queries by `vendorId`, which is
necessary because Firestore rules do not filter broad collection queries.
