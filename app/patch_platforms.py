import os

MACOS_ENTITLEMENTS_KEYS = [
    ("com.apple.security.network.client", "<key>com.apple.security.network.client</key>\n\t<true/>"),
    ("com.apple.security.files.user-selected.read-write", "<key>com.apple.security.files.user-selected.read-write</key>\n\t<true/>"),
]


def patch_macos(base_dir: str) -> None:
    for rel in [
        "macos/Runner/DebugProfile.entitlements",
        "macos/Runner/Release.entitlements",
    ]:
        path = os.path.join(base_dir, rel)
        if not os.path.exists(path):
            continue
        txt = open(path, encoding="utf-8").read()
        changed = False
        for key, snippet in MACOS_ENTITLEMENTS_KEYS:
            if key not in txt and "</dict>" in txt:
                txt = txt.replace("</dict>", f"\t{snippet}\n</dict>", 1)
                changed = True
        if changed:
            open(path, "w", encoding="utf-8").write(txt)
            print(f"Patched macOS entitlements: {rel}")


def patch_ios(base_dir: str) -> None:
    plist = os.path.join(base_dir, "ios/Runner/Info.plist")
    if not os.path.exists(plist):
        return
    txt = open(plist, encoding="utf-8").read()
    inject = ""
    if "UIBackgroundModes" not in txt:
        inject += (
            "\t<key>UIBackgroundModes</key>\n"
            "\t<array>\n"
            "\t\t<string>audio</string>\n"
            "\t\t<string>location</string>\n"
            "\t</array>\n"
        )
    if "NSLocationWhenInUseUsageDescription" not in txt:
        inject += (
            "\t<key>NSLocationWhenInUseUsageDescription</key>\n"
            "\t<string>Sonara memerlukan lokasi GPS untuk navigasi peta dan keselamatan RideCheck.</string>\n"
        )
    if "NSLocalNetworkUsageDescription" not in txt:
        inject += (
            "\t<key>NSLocalNetworkUsageDescription</key>\n"
            "\t<string>Sonara memerlukan jaringan lokal untuk fitur Dengar Bersama di Wi-Fi.</string>\n"
        )
    if inject and "</dict>" in txt:
        txt = txt.replace("</dict>", inject + "</dict>", 1)
        open(plist, "w", encoding="utf-8").write(txt)
        print("Patched iOS Info.plist with UIBackgroundModes & permissions")


if __name__ == "__main__":
    patch_macos(".")
    patch_ios(".")
