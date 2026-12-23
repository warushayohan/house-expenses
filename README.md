# House expenses

A Flutter app for Android that tracks what a house build costs. It works offline and keeps its data on the phone.

- Add, edit, delete and search payments, in 14 building categories
- Total, split by category, and payments by month
- Backup and restore as JSON, and export as CSV for Excel

## Run

```sh
flutter pub get
flutter test
flutter run
```

## Build

Each push to `main` tests the app and builds an APK. Download it from the run's page under **Actions**, as `house-expenses-apk`.

To sign it with your own key, add two repository secrets under **Settings > Secrets and variables > Actions**:

| Secret | Value |
| --- | --- |
| `KEYSTORE_BASE64` | output of `base64 -w0 key.jks` |
| `KEYSTORE_PASSWORD` | the keystore's password |

The key's alias must be `house`. Version 1.0 was signed with such a key: use the same one, and the new APK installs over it and keeps its data. Raise the number after `+` in `pubspec.yaml` for each update.

## Code

| Path | What it holds |
| --- | --- |
| `lib/expense.dart` | the expense, categories, amounts, backup and CSV formats |
| `lib/store.dart` | SQLite storage and the list the screens show |
| `lib/screens/` | Home, Payments, Backup and the expense form |

The Barlow fonts are under the SIL Open Font License, in `fonts/LICENSE.txt`.
