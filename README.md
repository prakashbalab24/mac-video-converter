<div align="center">

# 🎬 Video Converter

**A clean, minimal macOS desktop app for converting videos between formats — powered by FFmpeg. No extra installs needed.**

![macOS](https://img.shields.io/badge/macOS-11%2B-blue?style=flat-square&logo=apple)
![Flutter](https://img.shields.io/badge/Flutter-3.x-blue?style=flat-square&logo=flutter)
![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)

</div>

---

## ⬇️ Download (Non-Technical Users)

> **No Xcode, Flutter, or terminal required.**

1. Go to [**Releases →**](../../releases/latest)
2. Download **`VideoConverter.dmg`**
3. Open the `.dmg` file
4. Drag **Video Converter** into your **Applications** folder
5. Launch it — done ✅

> **⚠️ First launch:** macOS may show *"unidentified developer"*. Right-click (or Control+click) the app → **Open** → **Open** again to bypass Gatekeeper.

---

## ✨ Features

- 🎥 **Convert** MP4, MKV, MOV, AVI, WebM, GIF
- 📐 **Quality options** — 480p, 720p, 1080p or keep Original resolution
- 📂 **Drag & drop** or browse to select a video
- 📊 **Real-time progress** with log output
- 🔌 **100% offline** — FFmpeg is bundled inside the app, no installation needed
- 🎨 **Clean dark UI** built with Flutter

---

## 🛠️ Build from Source (Developers)

### Requirements
- macOS 11+
- [Flutter SDK](https://flutter.dev/docs/get-started/install/macos) (stable channel)
- Xcode 14+

### Steps

```bash
git clone https://github.com/prakashbalab24/mac-video-converter.git
cd mac-video-converter

# Download FFmpeg static binary for macOS
curl -L "https://evermeet.cx/ffmpeg/getrelease/zip" -o /tmp/ffmpeg.zip
unzip /tmp/ffmpeg.zip -d /tmp/
mkdir -p assets/ffmpeg
cp /tmp/ffmpeg assets/ffmpeg/ffmpeg
chmod +x assets/ffmpeg/ffmpeg

# Get Flutter packages
flutter pub get

# Run in development
flutter run -d macos

# Build release .app
flutter build macos --release
```

The built `.app` will be at:
```
build/macos/Build/Products/Release/mac_video_converter.app
```

### Create a DMG installer
```bash
mkdir -p /tmp/dmg_staging
cp -R build/macos/Build/Products/Release/mac_video_converter.app /tmp/dmg_staging/
ln -sf /Applications /tmp/dmg_staging/Applications
hdiutil create -volname "Video Converter" -srcfolder /tmp/dmg_staging -ov -format UDZO VideoConverter.dmg
```

---

## 🚀 Creating a GitHub Release (Maintainers)

Releases are automated via GitHub Actions. To publish a new version:

1. Tag the commit:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```
2. GitHub Actions builds the `.dmg` and uploads it to the release automatically.

---

## 📄 License

MIT — see [LICENSE](LICENSE)
