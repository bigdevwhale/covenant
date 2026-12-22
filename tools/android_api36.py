"""Raises the installed Android build template to API 36, the target Google Play asks for since 31 August 2026.

The Godot 4.5.1 template compiles against API 35. The target itself is gradle_build/target_sdk in export_presets.cfg.
For apps that target 36 Android stops calling onBackPressed, which the engine's back button relies on,
so the activity opts out of the new callback.

Run after installing the build template into android/build; running it twice changes nothing:

    python tools/android_api36.py
"""
import re
import sys
from pathlib import Path

BUILD = Path(__file__).resolve().parent.parent / "android" / "build"
SDK = 36


def main():
    config, manifest = BUILD / "config.gradle", BUILD / "AndroidManifest.xml"
    if not manifest.exists():
        sys.exit("android/build is missing: install the Android build template first")
    text = config.read_text(encoding="utf-8")
    for key in ("compileSdk", "targetSdk"):
        text, n = re.subn(r"(\b%s\s*:\s*)\d+" % key, r"\g<1>%d" % SDK, text)
        if n != 1:
            sys.exit("config.gradle: expected one %s, found %d" % (key, n))
    config.write_text(text, encoding="utf-8")
    text = manifest.read_text(encoding="utf-8")
    if "enableOnBackInvokedCallback" not in text:
        text, n = re.subn(r'(<activity\s+android:name="\.GodotApp")',
                          r'\1\n            android:enableOnBackInvokedCallback="false"', text)
        if n != 1:
            sys.exit("AndroidManifest.xml: expected one GodotApp activity, found %d" % n)
        manifest.write_text(text, encoding="utf-8")
    print("android/build: API", SDK)


if __name__ == "__main__":
    main()
