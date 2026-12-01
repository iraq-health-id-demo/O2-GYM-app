#!/bin/sh
# يضيف إذن الكاميرا إلى مشروع Android المُولَّد (تشغيله بعد: npx cap add android)
F=android/app/src/main/AndroidManifest.xml
[ -f "$F" ] || { echo "AndroidManifest.xml not found: run 'npx cap add android' first"; exit 1; }
grep -q 'android.permission.CAMERA' "$F" && { echo "camera permission already present"; exit 0; }
sed -i 's#</manifest>#    <uses-permission android:name="android.permission.CAMERA" />\n    <uses-feature android:name="android.hardware.camera" android:required="false" />\n</manifest>#' "$F"
grep -n 'CAMERA' "$F"
