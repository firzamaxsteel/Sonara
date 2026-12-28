#!/usr/bin/env bash
set -e
echo "Menginisialisasi folder platform Flutter untuk Sonara..."
flutter create . --org com.sonara --project-name sonara --platforms=android,ios,macos
flutter pub get
echo "Selesai! Jalankan: flutter run"
