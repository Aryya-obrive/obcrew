# OBCREW iOS Build & App Store Publishing Guide

This guide contains the exact steps required on a macOS machine (with Xcode installed) to build and publish **OBCREW** (`obcrew.app`) to Apple App Store Connect / TestFlight.

---

## 1. Prerequisites on Mac
- **macOS** (Sonoma or later recommended)
- **Xcode** 15+ or 16+
- **CocoaPods** (`sudo gem install cocoapods` or `brew install cocoapods`)
- **Flutter SDK** matching the project (Flutter 3.x / Dart 3.x)

---

## 2. Quick Setup Commands (Terminal)

From the project root directory:

```bash
# 1. Pull latest code
git pull origin main

# 2. Get Flutter dependencies
flutter pub get

# 3. Install iOS CocoaPods
cd ios
pod install --repo-update
cd ..
```

---

## 3. Option A: Build and Archive in Xcode (Recommended & Easiest)

1. Open the iOS workspace in Xcode:
   ```bash
   open ios/Runner.xcworkspace
   ```
   *(Important: Always open `.xcworkspace`, never `.xcodeproj`)*

2. In Xcode:
   - Select the **Runner** project in the left navigator.
   - Go to the **Signing & Capabilities** tab.
   - Under **Team**, select your Apple Developer Account team.
   - Ensure **Bundle Identifier** is `obcrew.app`.
   - Ensure "Automatically manage signing" is checked.

3. Select build destination:
   - In the top toolbar, change the device target from a simulator to **Any iOS Device (arm64)**.

4. Build & Archive:
   - Go to menu **Product** > **Archive**.
   - Once the archive completes, the **Organizer** window will appear.
   - Click **Distribute App** > **App Store Connect** > **Upload**.
   - Follow the prompts to upload directly to TestFlight and the App Store!

---

## 4. Option B: Command Line Build (`flutter build ipa`)

Once the developer team is set in Xcode:

```bash
flutter build ipa --release
```

The output `.ipa` file will be generated at:
`build/ios/ipa/OBCREW.ipa`

You can upload this `.ipa` using:
- **Transporter app** (available free from the Mac App Store), or
- Xcode command line:
  ```bash
  xcrun altool --upload-app --type ios -f build/ios/ipa/*.ipa -u "YOUR_APPLE_ID" -p "APP_SPECIFIC_PASSWORD"
  ```

---

## 5. Verification Checklist

- [x] Bundle ID: `obcrew.app`
- [x] Display Name: `OBCREW`
- [x] iOS Minimum Deployment Target: `15.0`
- [x] App Icons: 1024x1024 App Store icon + all sizes configured in `Assets.xcassets`
- [x] Permissions configured in `Info.plist`:
  - `NSLocationWhenInUseUsageDescription`
  - `NSLocationAlwaysUsageDescription`
  - `NSLocationAlwaysAndWhenInUseUsageDescription`
  - `NSCameraUsageDescription`
  - `NSPhotoLibraryUsageDescription`
- [x] `Podfile` configured with `PERMISSION_LOCATION=1`, `PERMISSION_CAMERA=1`, `PERMISSION_PHOTOS=1`
- [x] In-app Privacy Policy link: `https://obrive.com/privacy-policy`
