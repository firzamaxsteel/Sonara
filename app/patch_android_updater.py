import os
import re

KOTLIN_MAIN_ACTIVITY = """{package_line}

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {{
    private val installerChannel = "com.sonara/app_installer"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {{
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, installerChannel)
            .setMethodCallHandler {{ call, result ->
                when (call.method) {{
                    "getSupportedAbis" -> {{
                        result.success(Build.SUPPORTED_ABIS.toList())
                    }}
                    "canInstallPackages" -> {{
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {{
                            result.success(packageManager.canRequestPackageInstalls())
                        }} else {{
                            result.success(true)
                        }}
                    }}
                    "openUnknownSourcesSettings" -> {{
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {{
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                        }}
                        result.success(true)
                    }}
                    "installApk" -> {{
                        val filePath = call.argument<String>("path")
                        if (filePath.isNullOrBlank()) {{
                            result.error("INVALID_PATH", "Path APK kosong", null)
                            return@setMethodCallHandler
                        }}
                        val apkFile = File(filePath)
                        if (!apkFile.exists()) {{
                            result.error("NOT_FOUND", "File APK tidak ditemukan", null)
                            return@setMethodCallHandler
                        }}
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {{
                            val permIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(permIntent)
                            result.success("PERMISSION_REQUIRED")
                            return@setMethodCallHandler
                        }}
                        try {{
                            val contentUri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                apkFile
                            )
                            val installIntent = Intent(Intent.ACTION_VIEW).apply {{
                                setDataAndType(
                                    contentUri,
                                    "application/vnd.android.package-archive"
                                )
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }}
                            startActivity(installIntent)
                            result.success("STARTED")
                        }} catch (e: Exception) {{
                            result.error(
                                "INSTALL_ERROR",
                                e.localizedMessage ?: "Gagal membuka pemasang",
                                null
                            )
                        }}
                    }}
                    else -> result.notImplemented()
                }}
            }}
    }}
}}
"""

JAVA_MAIN_ACTIVITY = """{package_line}

import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import androidx.annotation.NonNull;
import androidx.core.content.FileProvider;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.io.File;
import java.util.Arrays;

public class MainActivity extends FlutterActivity {{
    private static final String CHANNEL = "com.sonara/app_installer";

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {{
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
            .setMethodCallHandler((call, result) -> {{
                switch (call.method) {{
                    case "getSupportedAbis":
                        result.success(Arrays.asList(Build.SUPPORTED_ABIS));
                        break;
                    case "canInstallPackages":
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {{
                            result.success(getPackageManager().canRequestPackageInstalls());
                        }} else {{
                            result.success(true);
                        }}
                        break;
                    case "openUnknownSourcesSettings":
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {{
                            Intent intent = new Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:" + getPackageName())
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                            startActivity(intent);
                        }}
                        result.success(true);
                        break;
                    case "installApk":
                        String filePath = call.argument("path");
                        if (filePath == null || filePath.trim().isEmpty()) {{
                            result.error("INVALID_PATH", "Path APK kosong", null);
                            return;
                        }}
                        File apkFile = new File(filePath);
                        if (!apkFile.exists()) {{
                            result.error("NOT_FOUND", "File APK tidak ditemukan", null);
                            return;
                        }}
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !getPackageManager().canRequestPackageInstalls()) {{
                            Intent permIntent = new Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:" + getPackageName())
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                            startActivity(permIntent);
                            result.success("PERMISSION_REQUIRED");
                            return;
                        }}
                        try {{
                            Uri contentUri = FileProvider.getUriForFile(
                                this,
                                getPackageName() + ".fileprovider",
                                apkFile
                            );
                            Intent installIntent = new Intent(Intent.ACTION_VIEW);
                            installIntent.setDataAndType(
                                contentUri,
                                "application/vnd.android.package-archive"
                            );
                            installIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                            installIntent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                            startActivity(installIntent);
                            result.success("STARTED");
                        }} catch (Exception e) {{
                            result.error("INSTALL_ERROR", e.getMessage(), null);
                        }}
                        break;
                    default:
                        result.notImplemented();
                        break;
                }}
            }});
    }}
}}
"""

FILE_PATHS_XML = """<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="http://schemas.android.com/apk/res/android">
    <cache-path name="sonara_updates_cache" path="updates/" />
    <files-path name="sonara_updates_files" path="updates/" />
    <external-cache-path name="sonara_updates_ext_cache" path="updates/" />
</paths>
"""

PROVIDER_XML = """        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>
"""


def patch_gradle(base_dir: str) -> None:
    for rel in ["android/app/build.gradle.kts", "android/app/build.gradle"]:
        path = os.path.join(base_dir, rel)
        if not os.path.exists(path):
            continue
        txt = open(path, encoding="utf-8").read()
        txt = re.sub(r"compileSdk\s*=\s*[^\r\n]+", "compileSdk = 36", txt)
        txt = re.sub(r"compileSdkVersion\s+[^\r\n]+", "compileSdkVersion 36", txt)
        txt = re.sub(r"minSdk\s*=\s*[^\r\n]+", "minSdk = 26", txt)
        txt = re.sub(r"minSdkVersion\s+[^\r\n]+", "minSdkVersion 26", txt)
        if "lint {" not in txt and "android {" in txt:
            txt = txt.replace(
                "android {",
                "android {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }",
                1,
            )
        open(path, "w", encoding="utf-8").write(txt)
        print(f"Patched gradle: {rel}")


def patch_manifest(base_dir: str) -> None:
    manifest = os.path.join(base_dir, "android/app/src/main/AndroidManifest.xml")
    if not os.path.exists(manifest):
        return
    m = open(manifest, encoding="utf-8").read()
    perms = [
        "android.permission.INTERNET",
        "android.permission.ACCESS_FINE_LOCATION",
        "android.permission.ACCESS_COARSE_LOCATION",
        "android.permission.REQUEST_INSTALL_PACKAGES",
        "android.permission.WAKE_LOCK",
        "android.permission.MODIFY_AUDIO_SETTINGS",
        "android.permission.FOREGROUND_SERVICE",
        "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
        "android.permission.FOREGROUND_SERVICE_LOCATION",
    ]
    inject = ""
    for p in perms:
        if p not in m:
            inject += f'    <uses-permission android:name="{p}"/>\n'
    if inject:
        m = m.replace("<application", inject + "    <application", 1)

    if 'android:usesCleartextTraffic' not in m and '<application' in m:
        m = m.replace('<application', '<application android:usesCleartextTraffic="true"', 1)

    if "androidx.core.content.FileProvider" not in m:
        if "</application>" in m:
            m = m.replace("</application>", PROVIDER_XML + "    </application>", 1)

    deep_link_filter = """
            <intent-filter android:autoVerify="false">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="music.youtube.com" />
                <data android:scheme="https" android:host="youtube.com" />
                <data android:scheme="https" android:host="www.youtube.com" />
                <data android:scheme="https" android:host="youtu.be" />
                <data android:scheme="https" android:host="open.spotify.com" />
            </intent-filter>
"""
    if "music.youtube.com" not in m and "</activity>" in m:
        m = m.replace("</activity>", deep_link_filter + "        </activity>", 1)
    open(manifest, "w", encoding="utf-8").write(m)
    print("Patched AndroidManifest.xml")


def write_file_paths(base_dir: str) -> None:
    xml_dir = os.path.join(base_dir, "android/app/src/main/res/xml")
    os.makedirs(xml_dir, exist_ok=True)
    xml_path = os.path.join(xml_dir, "file_paths.xml")
    open(xml_path, "w", encoding="utf-8").write(FILE_PATHS_XML)
    print("Wrote res/xml/file_paths.xml")


def patch_main_activity(base_dir: str) -> None:
    kotlin_root = os.path.join(base_dir, "android/app/src/main/kotlin")
    java_root = os.path.join(base_dir, "android/app/src/main/java")
    found = False

    if os.path.isdir(kotlin_root):
        for root, _, files in os.walk(kotlin_root):
            if "MainActivity.kt" in files:
                kt_path = os.path.join(root, "MainActivity.kt")
                old = open(kt_path, encoding="utf-8").read()
                match = re.search(r"^\s*(package\s+[^\r\n;]+)", old, re.M)
                pkg_line = match.group(1).strip() if match else "package com.sonara.sonara"
                open(kt_path, "w", encoding="utf-8").write(
                    KOTLIN_MAIN_ACTIVITY.format(package_line=pkg_line)
                )
                print(f"Patched Kotlin MainActivity: {kt_path}")
                found = True

    if not found and os.path.isdir(java_root):
        for root, _, files in os.walk(java_root):
            if "MainActivity.java" in files:
                jv_path = os.path.join(root, "MainActivity.java")
                old = open(jv_path, encoding="utf-8").read()
                match = re.search(r"^\s*(package\s+[^\r\n;]+;)", old, re.M)
                pkg_line = match.group(1).strip() if match else "package com.sonara.sonara;"
                open(jv_path, "w", encoding="utf-8").write(
                    JAVA_MAIN_ACTIVITY.format(package_line=pkg_line)
                )
                print(f"Patched Java MainActivity: {jv_path}")
                found = True

    if not found:
        print("PERINGATAN: MainActivity.kt / .java tidak ditemukan.")



PROGUARD_MEDIA_KIT = """# Keep media_kit / libmpv JNI bindings in release builds
-keep class com.alexmercerind.** { *; }
-keep class org.media_kit.** { *; }
-dontwarn com.alexmercerind.**
"""


def write_proguard_rules(base_dir: str) -> None:
    pg_path = os.path.join(base_dir, "android/app/proguard-rules.pro")
    existing = open(pg_path, encoding="utf-8").read() if os.path.exists(pg_path) else ""
    if "com.alexmercerind" not in existing:
        with open(pg_path, "w", encoding="utf-8") as f:
            f.write(existing.rstrip() + "\n\n" + PROGUARD_MEDIA_KIT)
        print("Patched android/app/proguard-rules.pro for media_kit JNI")


def patch_all(base_dir: str = ".") -> None:
    if not os.path.isdir(os.path.join(base_dir, "android")):
        print("Folder android/ belum ada. Jalankan setup_platforms terlebih dahulu.")
        return
    patch_gradle(base_dir)
    patch_manifest(base_dir)
    write_file_paths(base_dir)
    patch_main_activity(base_dir)
    write_proguard_rules(base_dir)
    print("Selesai patch updater Android in-app Sonara.")


if __name__ == "__main__":
    patch_all(".")
