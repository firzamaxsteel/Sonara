@echo off
echo Menginisialisasi folder platform Flutter untuk Sonara...
flutter create . --org com.sonara --project-name sonara --platforms=android,windows
python patch_android_updater.py
flutter pub get
echo Selesai! Jalankan: flutter run
pause
