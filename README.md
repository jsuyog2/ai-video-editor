# FrameFlow AI — Flutter Android Video Studio

A modern Flutter Android app designed to work across Android phones with a direct **Antigravity + HyperFrames** bridge workflow.

## Key Features
- **Sample Video & Related Clips**: Upload a sample reference video and one or more related source clips, then pick a match mode (**Clone Style**, **Exact Match**, or **Beat Remix**).
- **Connect with Antigravity**: Built-in connection sheet with live `/health` verification for HyperFrames, Whisper (`ggml-large-v3`), Demucs, and FFmpeg (plus graceful offline preview mode).
- **Animated Captions**: Live hero preview with 6 caption styles (`Kinetic Pop`, `Neon Glow`, `Impact Bold`, `Typewriter`, `Glass Pill`, `Minimal Fade`), placement, scale, highlight colors, word-by-word sync, and Whisper language selector.
- **Effects & Transitions**: Dynamic **Ambient Color LUTs**, 6 transition presets, atmosphere sliders (ambient light, motion blur, film grain, vignette), beat shake, and chromatic split.
- **Modern UI/UX**:
  1. Strict 8-point grid (`AppSpacing`)
  2. Layered glass surfaces (`BackdropFilter` + translucent gradients + hairline borders)
  3. Disciplined type scale (`AppTypography`)
  4. Full-bleed edge-to-edge hero preview
  5. Dynamic animated ambient light orbs
  6. Clear visual hierarchy leading to the floating **Generate** dock

## Run the Flutter Android App
```bash
flutter pub get
flutter run
# Or build an APK for any Android phone:
flutter build apk --release
```

## Optional Antigravity Host Bridge
Start the lightweight bridge on your host computer running HyperFrames, `whisper-cli`, and `~/video-tools`:
```bash
node bridge/server.mjs
```
Then enter `http://<host-ip>:8787` in the app's **Connect Host** sheet.