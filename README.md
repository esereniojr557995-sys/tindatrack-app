# TindaTrack

A mobile inventory and sales tracker for small neighborhood stores (sari-sari stores), built with Flutter and Firebase.

## Features

- **Account system**: register with email and password, with email verification before sign-in
- **Google Sign-In**: log in with a Google account; first-time users complete a short profile (name and shop name)
- **Inventory management**: add, edit and delete products, with a low-stock level for each item
- **Product photos**: pick a photo from the gallery and upload it to Cloudinary, shown on the product card
- **Sales and history**: record sales and review past transactions
- **Reports and summary**: view sales and stock summaries for your shop
- **Backup**: save a snapshot of your shop data
- **Settings**: update your profile, change your password (email accounts), sign out, or delete your account

## Tech Stack

| Part | Technology |
|---|---|
| App | Flutter (Dart) |
| Authentication | Firebase Authentication (email/password and Google) |
| Database | Cloud Firestore |
| Image storage | Cloudinary (unsigned upload preset) |
| Local settings | shared_preferences |

## Project Structure

```
lib/
  config/     Cloudinary settings
  models/     Product and sale data classes
  screens/    App pages (sign-in, home, inventory, history, reports, settings)
  services/   Auth, store, settings, backup, report and image upload logic
  utils/      Formatting helpers
  widgets/    Reusable UI parts
  main.dart   App entry point
```

## Getting Started

### Requirements

- Flutter SDK
- An Android phone or emulator
- A Firebase project and a Cloudinary account (both have free plans)

### 1. Clone the project

```
git clone https://github.com/esereniojr557995-sys/tindatrack-app.git
cd tindatrack-app
flutter pub get
```

### 2. Set up Firebase

1. Create a Firebase project and add an Android app.
2. In Authentication, enable **Email/Password** and **Google**.
3. Create a **Cloud Firestore** database.
4. Add your debug **SHA-1** and **SHA-256** fingerprints (run `gradlew signingReport` inside the `android` folder).
5. Download `google-services.json` into `android/app/`, and generate `lib/firebase_options.dart` with FlutterFire.

### 3. Set up Cloudinary

1. In Cloudinary, go to Settings, then Upload, and add an upload preset with **Signing mode: Unsigned**.
2. Open `lib/config/cloudinary_config.dart` and fill in your values:

```dart
const cloudinaryCloudName = 'YOUR_CLOUD_NAME';
const cloudinaryUploadPreset = 'YOUR_UNSIGNED_PRESET';
```

### 4. Run the app

```
flutter run
```

### Build an APK

```
flutter build apk --release
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`.

## Notes

- Email accounts must verify their email before they can sign in. Check the spam folder if the link doesn't arrive.
- An unsigned Cloudinary preset allows anyone who knows its name to upload images. This is acceptable for a school project, but a signed upload should be used in production.
- Google Sign-In on Android needs the SHA fingerprints of the machine that built the app.

## Author

**Eric S. Serenio**
University of Mindanao, Matina Campus, Davao City

This project was made for academic purposes.
