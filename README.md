# Vexatune - Offline Hi-Res Android Music Player

A production-ready Flutter (Dart) offline music player inspired by Spotify, Apple Music, and Musicolet. Plays local music directly from internal storage and external SD cards with zero bundled demo songs and zero network uploads.

## Requirements
- Flutter `>= 3.22.0` (Dart `>= 3.4.0`)
- Android `minSdkVersion 24` (Android 7.0+), `compileSdkVersion 35`, `targetSdkVersion 35`
- Gradle Kotlin / Android Gradle Plugin compatible with Android 13–15

## Quick Start
```bash
flutter pub get
flutter run --release
```

To build a release APK:
```bash
flutter build apk --release
```

## Key Features
1. **Automatic Local & SD Card Scanning**: Runtime permissions (`READ_MEDIA_AUDIO` / `READ_EXTERNAL_STORAGE` + `POST_NOTIFICATIONS`), Android MediaStore query, folder exclusion picker, minimum duration filter, and native ExoPlayer support for `.mp3`, `.m4a`, `.m4b`, `.aac`, `.mka`, `.mkv`, `.wav`, `.ogg`, `.opus`, `.flac`, and `.webm`.
2. **Background Service & Hi-Res Audio Engine**: Persistent `audio_service` foreground notification and lock-screen controls, gapless `ConcatenatingAudioSource` playback, 0–12s crossfade, Lossless/Hi-Res detection badge, Direct/Bypass EQ toggle, multiple independent queues, Favorites, Recently Played, Most Played, custom playlists, A–B loop, playback speed (0.5x–2.0x), Sleep Timer (Off / 5 / 15 / 30 / 60 min / End of Track), and tag/metadata editor.
3. **Gesture Navigation**: Main `PageView` (`Library ↔ Playlists ↔ Equalizer ↔ Settings`) synced with bottom bar; expandable Now Playing sheet (swipe down to minimize) with inner `PageView` (`Player ↔ Lyrics ↔ Queue`). Dragging sliders or rotary knobs never hijacks swipes.
4. **Pro Equalizer & Spatial Controls**: Independent profiles per output device (Built-in Speakers, Wired Headphones, Bluetooth Earbuds, Car Audio), Master EQ toggle, 10-band graphic EQ (32 Hz–16 kHz) with 15 presets, plus interactive rotary dials for Bass Boost, Surround Virtualizer, and L/R Balance alongside Preamp (`-6 dB` / `0 dB` / `+9 dB` + fine-tune) and Volume.
5. **Themes & Frosted Glass UI**: 14 primary presets, 15 accent presets, custom color pickers, optional Adaptive Album Color (`palette_generator`), auto contrast adjustment, and toggle between Premium Frosted Glass (`BackdropFilter` blur + specular border + ambient orbs) and Solid Color + Gradient.
6. **High-Precision Synchronized Lyrics**: Auto-detects sidecar `.lrc` / `.txt` files, manual `.lrc` import, in-app lyrics editor, multi-timestamp & `[offset:]` support, smooth high-frequency sync ticker, click-to-seek, `-0.5s` / `+0.5s` / Reset offset, and full-contrast display for plain unsynced lyrics.
7. **Grouped Settings & Backup**: Collapsible sections with JSON Export/Import for playlists, favorites, EQ profiles, and themes. Uses `PageStorageKey` and granular selectors to preserve scroll positions and open sections on every change.

## Android Gradle Note
Ensure `android/app/build.gradle` sets:
- `minSdk = 24`
- `compileSdk = 35`
- `targetSdk = 35`
- `MainActivity` is declared as `com.ryanheise.audioservice.AudioServiceActivity` (already configured in `AndroidManifest.xml`).
