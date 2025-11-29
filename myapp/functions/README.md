## Firebase Functions

This folder hosts the Cloud Functions that power push-first earthquake notifications.

### Prerequisites
1. Install the Firebase CLI: `npm install -g firebase-tools`
2. Login and select your project:
   ```bash
   firebase login
   firebase use --add
   ```
3. Install dependencies:
   ```bash
   cd functions
   npm install
   ```

### Deploy
```bash
firebase deploy --only functions
```

> Update `.firebaserc` with your actual Firebase project ID before deploying.

### What it does
1. Polls AFAD every minute.
2. Persists new earthquakes to `earthquakes` collection.
3. Reads user records from `alert_subscriptions` and sends high priority FCM pushes to matching devices.

