@echo off
REM Sadece Flutter ve deprem loglarını göster
adb logcat -c
adb logcat | findstr /i "flutter DEPREM NotificationEngine ERROR AlertSubscriptionSyncService"

