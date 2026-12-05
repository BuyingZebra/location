"""Adds the Bluetooth permissions Trail Beacon needs to the generated AndroidManifest.xml.

Run after `flutter create`. Safe to run more than once.
"""
from pathlib import Path

MANIFEST = Path("android/app/src/main/AndroidManifest.xml")

PERMISSIONS = """
    <!-- Trail Beacon: Android 11 and older -->
    <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
    <!-- Trail Beacon: Android 12 and newer -->
    <uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADVERTISE" />
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
"""

text = MANIFEST.read_text(encoding="utf-8")
if "BLUETOOTH_ADVERTISE" in text:
    print("Permissions already present.")
else:
    idx = text.index("<application")
    text = text[:idx] + PERMISSIONS.lstrip("\n") + "\n    " + text[idx:]
    MANIFEST.write_text(text, encoding="utf-8")
    print("Bluetooth permissions added.")
