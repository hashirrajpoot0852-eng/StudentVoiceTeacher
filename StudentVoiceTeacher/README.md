# AI Study Teacher — Android MVP

This Flutter app lets a student select a text-based PDF, extracts Q&A pairs, reads questions aloud, accepts typed or spoken answers, gives basic keyword-match feedback, and moves through the PDF questions.

## What works in this MVP
- Android app UI
- PDF selection and text extraction
- English/Urdu TTS language selection
- Speech-to-text answer input (device speech service required)
- Typed answers
- Basic keyword matching against the PDF answer
- Progress and final score

## Important limitations
- The PDF must use explicit labels, one pair per question, such as `Q: ...` and `A: ...` (also `Question:` / `Answer:`).
- Scanned PDFs need OCR and are not supported in this first version.
- Answer checking is local keyword matching, not semantic AI. It may mark a correct answer wrong or vice versa.
- English + Urdu currently defaults to English voice recognition; choose Urdu for Urdu speech input. Device TTS/STT language availability varies.
- No accounts, cloud storage, or paid API required.

## Build on Windows
1. Install Flutter SDK and Android Studio (including Android SDK).
2. Extract this ZIP.
3. Open a terminal in the extracted `StudentVoiceTeacher` folder.
4. Run:
   ```bash
   flutter create .
   flutter pub get
   flutter run
   ```
5. Connect an Android phone with USB debugging enabled, or start an Android emulator.

To build an installable APK:
```bash
flutter build apk --release
```
APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Android permissions
If the microphone permission prompt does not appear on your Android version, check that the generated `android/app/src/main/AndroidManifest.xml` contains:
```xml
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
```
The speech recognition plugin may also need network access depending on the Android speech service:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## Expected PDF text layout
```text
Q: Define force.
A: Force is a push or pull that can change an object's motion.

Q: What is its SI unit?
A: The SI unit of force is the newton.
```

## Build APK automatically on GitHub (no Flutter install on your PC)
1. Create a free GitHub account at https://github.com if you do not already have one.
2. Create a new **public** repository named `StudentVoiceTeacher`.
3. Upload the contents of this ZIP into the repository (including the hidden `.github` folder).
4. Open the repository's **Actions** tab. The workflow named **Build Android APK** should start automatically after you push to `main`.
5. When it finishes with a green check, open that workflow run, scroll to **Artifacts**, and download `StudentVoiceTeacher-APK`.
6. Extract the downloaded artifact ZIP. Install `app-release.apk` on your Android phone. If Android asks, allow installation from that browser/file manager.

If the workflow does not start automatically, open Actions, select **Build Android APK**, and choose **Run workflow**.
