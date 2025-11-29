#!/bin/bash
# Sadece Flutter ve deprem loglarını göster
adb logcat -c
adb logcat | grep -iE "flutter|DEPREM|NotificationEngine|ERROR|AlertSubscriptionSyncService"

