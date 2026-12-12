# Bank Bridge India — Flutter app starter

This is the initial Flutter frontend. It keeps the existing website intact and is designed to call the shared FastAPI backend.

## Create the native Android project files
Install Flutter and Android Studio, then from the repository root run:

```bash
cd mobile_app
flutter create --platforms=android .
flutter pub get
```

## Run
Start the backend first, then run the app:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

For a physical Android phone, use your computer's LAN IP address instead of 10.0.2.2, and ensure the phone and computer are on the same network.

For a deployed HTTPS backend:

```bash
flutter run --dart-define=API_BASE_URL=https://YOUR-API-HOST
```

The current screen is a starter shell with a backend health check and loan-product fetch. Bank directory, rates, application submission, and EMI screens will be connected in subsequent milestones.
