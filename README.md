# Poseidon Shipping – Flutter + Firebase

## Setup
1. Create a Firebase project (company account). Enable: Authentication (Email/Password), Firestore, Storage, and upgrade to Blaze.
2. Copy `lib/` and `pubspec.yaml` into your `tracking_app` project (replace the old mock-data files), then:
   `flutter pub get`
   `dart pub global activate flutterfire_cli`
   `flutterfire configure`   (creates lib/firebase_options.dart)
3. Deploy rules + function:
   `npm install -g firebase-tools && firebase login`
   `cd functions && npm install && cd ..`
   `firebase deploy --only firestore:rules,storage,functions`
4. Run the app, create your own account from the Login screen, then in Firebase Console > Firestore > users > your document, set `role` to `admin`. After that, manage every role from the Admin screen.

## Data
- users/{uid}: name, email, role (user | operation | accountant | admin), fcmToken
- shipments/{shipmentNo}: customerId, status (picked | on_the_way | arrived), updatedAt, updatedBy
  - events/{auto}: status, at, by
- invoices/{auto}: shipmentNo, fileName, path, uploadedBy, createdAt
- Storage: invoices/{shipmentNo}/{file}
