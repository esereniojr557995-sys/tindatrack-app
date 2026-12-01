<div align="center">

# TindaTrack

**A mobile inventory and sales tracker for small neighborhood stores.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![Cloudinary](https://img.shields.io/badge/Cloudinary-3448C5?logo=cloudinary&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)

</div>

---

## About

TindaTrack helps small shop owners keep track of what they stock and what they sell. Owners create an account, add their products (with photos), record sales, and review reports, all from their phone. Data is stored in the cloud, so it stays safe and tied to each owner's account.

## Features

- **Secure accounts**: sign up with email and password, with email verification before the first sign-in
- **Google Sign-In**: one-tap login, with a short profile step (name and shop name) for first-time users
- **Inventory management**: add, edit and delete products, with a low-stock level for each item
- **Product photos**: choose a picture from the gallery; it is uploaded to Cloudinary and shown on the product card
- **Sales and history**: record sales and look back at past transactions
- **Reports and summary**: see sales and stock summaries for your shop
- **Export and backup**: save a snapshot of your shop data
- **Account settings**: edit your profile, change your password (email accounts), sign out, or delete your account

## Screenshots

| Sign in | Create account | Inventory |
|---|---|---|
| ![Sign in](screenshots/sign-in.jpg) | ![Create account](screenshots/create-account.jpg) | ![Inventory](screenshots/inventory.jpg) |

| Sales | ExportSales | Profile | 
|---|---|---|
| ![Sales](screenshots/sales.jpg) | ![ExportSales](screenshots/export.jpg) | ![Profile](screenshots/profile.jpg) |

## Download

An Android APK is available for testing:

**[Download TindaTrack APK](https://drive.google.com/file/d/1CbnqeoPbO32RE0W3ibd82popeMJEq2ih/view?usp=drive_link)**

How to install:

1. Open the link on an Android phone and download the file ("Download anyway" if Drive warns that it can't scan it).
2. Allow **Install unknown apps** for your browser or Drive when Android asks.
3. If Google Play Protect shows a warning, tap **Install anyway**. This appears because the app is not from the Play Store.
4. Open the app and register with a real email, then click the verification link we send you (check spam). Or use **Continue with Google**.

## Tech Stack

| Part | Technology |
|---|---|
| App | Flutter (Dart) |
| Authentication | Firebase Authentication (email/password and Google) |
| Database | Cloud Firestore |
| Image storage | Cloudinary (unsigned upload preset) |
| Local settings | shared_preferences |
| Image selection | image_picker |

## Project Structure

```
lib/
├── config/      Cloudinary settings
├── models/      Product and sale data classes
├── screens/     App pages (sign-in, home, inventory, history, reports, settings)
├── services/    Auth, store, settings, backup, report and image upload logic
├── utils/       Formatting helpers
├── widgets/     Reusable UI parts
└── main.dart    App entry point
```

## Getting Started (for developers)

### Requirements

- Flutter SDK
- An Android phone or emulator
- A Firebase project and a Cloudinary account (both have free plans)

### 1. Clone and install

```
git clone https://github.com/esereniojr557995-sys/tindatrack-app.git
cd tindatrack-app
flutter pub get
```

### 2. Set up Firebase

1. Create a Firebase project and add an Android app.
2. In **Authentication**, enable **Email/Password** and **Google**.
3. Create a **Cloud Firestore** database.
4. Add your **SHA-1** and **SHA-256** fingerprints in Project settings (run `gradlew signingReport` inside the `android` folder to get them).
5. Download `google-services.json` into `android/app/` and generate `lib/firebase_options.dart` with FlutterFire.

### 3. Set up Cloudinary

1. In Cloudinary, go to **Settings → Upload → Add upload preset** and set **Signing mode** to **Unsigned**.
2. Edit `lib/config/cloudinary_config.dart`:

```dart
const cloudinaryCloudName = 'atqpotg4';
const cloudinaryUploadPreset = 'tindatrack_preset';
```

### 4. Run or build

```
flutter run
flutter build apk --release
```

The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.

## Troubleshooting

| Problem | Likely cause |
|---|---|
| Google sign-in shows "developer error" or code 10 | The SHA fingerprints are missing or wrong in Firebase |
| Photo upload says it failed or there's no internet | The Cloudinary cloud name or preset name is misspelled, or the preset isn't **Unsigned** |
| Can't sign in after registering | The email isn't verified yet; open the link we sent (check spam) |
| Build says it needs symlink support (Windows) | Turn on **Developer Mode** in Windows settings |

## Known Limitations

- Android only (no iOS build).
- The Cloudinary upload preset is unsigned, so anyone who knows its name could upload images. This is acceptable for a school project; a signed upload should be used in production.
- Google Sign-In depends on the SHA fingerprints of the computer that built the app.

## Author

**Eric S. Serenio**
**CCE106**
University of Mindanao, Matina Campus, Davao City

Made for academic purposes.
