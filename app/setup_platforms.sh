#!/usr/bin/env bash
set -e
echo "Menginisialisasi folder platform Flutter untuk Sonara..."
flutter create . --org com.sonara --project-name sonara --platforms=android,ios,macos
python3 patch_android_updater.py
flutter pub get
echo "Selesai! Jalankan: flutter run"
