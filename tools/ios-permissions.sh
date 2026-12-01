#!/bin/sh
# يضيف أوصاف إذن الكاميرا والصور إلى Info.plist (تشغيله بعد: npx cap add ios)
P=ios/App/App/Info.plist
[ -f "$P" ] || { echo "Info.plist not found: run 'npx cap add ios' first"; exit 1; }
B=/usr/libexec/PlistBuddy
$B -c "Delete :NSCameraUsageDescription" "$P" 2>/dev/null
$B -c "Add :NSCameraUsageDescription string 'يستخدم التطبيق الكاميرا لالتقاط صورة المشترك'" "$P"
$B -c "Delete :NSPhotoLibraryUsageDescription" "$P" 2>/dev/null
$B -c "Add :NSPhotoLibraryUsageDescription string 'اختيار صورة المشترك من المعرض'" "$P"
$B -c "Print :NSCameraUsageDescription" "$P"
