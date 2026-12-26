# Flutter Project Structure

Feature-first Flutter app: BLoC MVVM, Dio, GoRouter, English/Khmer, secure
token storage, and four environments.

## Run

Always pass the flavor, the entrypoint and the config file together; the app
refuses to start when they do not match. VS Code has SIT, UAT and PREPROD
launch configurations.

```bash
# SIT
flutter run --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json

# UAT
flutter run --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json

# PreProd
flutter run --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json
```

With several devices connected, add `-d <device-id>` (list them with
`flutter devices`).

| Environment | Android flavor | iOS scheme | Entrypoint | Config |
|---|---|---|---|---|
| SIT | `sit` | `sit` | `lib/main_sit.dart` | `sit_config.json` |
| UAT | `uat` | `uat` | `lib/main_uat.dart` | `uat_config.json` |
| PreProd | `preprod` | `preprod` | `lib/main_preprod.dart` | `preprod_config.json` |
| Production | `production` | `prod` | `lib/main_prod.dart` | `prod_config.json` |

Only Android and iOS are configured for these environments.

## Build

Production is `production` on Android but `prod` on iOS.

### Android APK

```bash
# SIT
flutter build apk --release --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json

# UAT
flutter build apk --release --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json

# PreProd
flutter build apk --release --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json

# Production
flutter build apk --release --flavor production -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

Output: `build/app/outputs/flutter-apk/app-<flavor>-release.apk`. For a debug
APK, use `--debug` instead of `--release`.

### Android App Bundle (Google Play)

```bash
flutter build appbundle --release --flavor production -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

Output: `build/app/outputs/bundle/productionRelease/`. Release builds are signed
with the debug key for now, and Google Play rejects those. Set up release
signing in `android/app/build.gradle.kts` first.

### iOS

Needs macOS and Xcode. These builds are unsigned, so they only check that the
app compiles:

```bash
# SIT
flutter build ios --release --flavor sit -t lib/main_sit.dart --dart-define-from-file=lib/core/configs/sit_config.json --no-codesign

# UAT
flutter build ios --release --flavor uat -t lib/main_uat.dart --dart-define-from-file=lib/core/configs/uat_config.json --no-codesign

# PreProd
flutter build ios --release --flavor preprod -t lib/main_preprod.dart --dart-define-from-file=lib/core/configs/preprod_config.json --no-codesign

# Production
flutter build ios --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json --no-codesign
```

For TestFlight or the App Store, set your team under Signing & Capabilities in
Xcode, then build an IPA:

```bash
flutter build ipa --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=lib/core/configs/prod_config.json
```

Output: `build/ios/ipa/`.

## Startup flow

1. `lib/main_<flavor>.dart` calls `mainCommon()`, which checks the config and
   loads the saved language.
2. The splash screen shows while the saved session is restored. Every route,
   including deep links, waits on it. If startup fails or takes longer than
   10 seconds, it shows Retry.
3. The router then opens Home when a session is saved, or Login when not.

Login, logout and an expired session only save or clear the tokens. The
redirect in `lib/core/routes/config_router.dart` changes the screen, so do not
navigate after them yourself.

## API

SIT uses https://dummyjson.com, a public demo API. Sign in with its demo
account: `emilys` / `emilyspass`. Never enter a real password there.

| Call | Endpoint | Used by |
|---|---|---|
| Log in | `POST auth/login` | `lib/features/auth/` |
| Refresh the tokens | `POST auth/refresh` | `lib/core/network/token/api_token_refresh.dart` |
| User info | `GET auth/me` | `lib/features/user_info/` |
| Product list, 10 per page | `GET products?limit=10&skip=0` | `lib/features/product/` |
| Search products | `GET products/search?q=phone&limit=10&skip=0` | `lib/features/product/` |
| Product detail | `GET products/1` | `lib/features/product/` |

When a request gets a 401, the app refreshes the tokens and repeats the request
once if it is a GET. It signs the user out only when the API rejects the
refresh token (401 or 403), not on a network or server error.

`auth/me` also returns the password, bank card and similar data. The user model
leaves them out on purpose.

## Folder structure

```text
lib/
├── core/            # configs, network, routes, storage, theme, utils, widgets, FCM, crash reports, analytics, performance
├── features/        # one folder per feature
│   ├── auth/        # model, repository, view, viewmodel
│   ├── home_screen/ # view, viewmodel
│   ├── notification/ # push token, pushes that arrive while the app is open
│   ├── product/     # product list with search, product detail
│   ├── splash_screen/
│   └── user_info/   # the signed-in user's profile
├── localization/    # English and Khmer text; keep the same keys in both
├── shared/          # code reused by several features (pagination)
├── main.dart        # shared startup
└── main_<flavor>.dart
```

Features do not import each other. Screens are connected only in
`lib/core/routes/config_router.dart`.

`core/` does not import `shared/`, and `core/storage/` does not import
`core/network/`.

## Test

```bash
flutter analyze
flutter test
flutter test test/flavor_guard_test.dart test/network_test.dart --dart-define-from-file=test/test_config.json
```

The last command uses local servers on ports 8765 and 8766 only.

## Claude skill

This project follows the `flutter-project-structure` skill. Install or remove it
with:

```bash
# Install
npx pphatdev/registry add skill MrVannet/flutter-project-structure-skill

# Remove
npx pphatdev/registry remove skill MrVannet/flutter-project-structure-skill
```

The skill repository is public: https://github.com/MrVannet/flutter-project-structure-skill

It is also published in the Agent Skills catalog:
https://skills.pphat.me/skills/MrVannet/flutter-project-structure

```bash
# Install the published version from the catalog
npx @pphatdev/registry@latest add skill pphatdev/skills --skill MrVannet/flutter-project-structure
```

## Crash reports

Firebase Crashlytics is on for SIT only, and only in release builds. Errors
nobody caught are sent from
`lib/core/fcm_services/crash_reporting/crash_reporting_service.dart`. Never add tokens,
passwords or personal data to a report.

Failed API calls are reported too, as non-fatal errors with the endpoint and the
screen, for example `API error: GET products/{id} -> 500, screen product_detail`.
Each endpoint is one issue. Reported are server errors (500 and above),
timeouts, an unreachable server and responses the app cannot use. A wrong
password, an expired session, other 4xx answers and no internet are not. IDs,
queries and response content are left out. In the console, set the event type
filter to **Non-fatals**. The phone sends these reports when the app is next
opened.

In a new repository, return `service.unusable(response)` when a successful
response does not have the expected content.

To turn it on for another flavor:

1. Set `crashlytics_enabled` to `true` in `lib/core/configs/<flavor>_config.json`.
2. Android: set `mappingFileUploadEnabled = true` for the flavor in
   `android/app/build.gradle.kts`.
3. iOS: add `CRASHLYTICS_ENABLED = YES` to the flavor's Debug, Profile and
   Release settings of the Runner target in Xcode.

A release build of an enabled flavor uploads its symbol files to Firebase, so
it needs internet. If you build with `--obfuscate`, upload the Dart symbols too
with `firebase crashlytics:symbols:upload`.

## Analytics

Google Analytics for Firebase is on for SIT only. It counts these, besides what
Firebase collects by itself (such as first open and session start):

| Event | When | Sent with it |
|---|---|---|
| `screen_view` | A screen opens | The route `name` in `lib/core/routes/config_router.dart` |
| `login` | A login succeeds | `password` as the method |
| `view_item` | A product is opened from the list | The product ID |

Add events in `lib/core/fcm_services/analytics/analytics_service.dart`. Never send names,
email addresses, usernames, tokens or text the user typed. Advertising IDs and
ad personalization are off.

To turn it on for another flavor, set `analytics_enabled` to `true` in
`lib/core/configs/<flavor>_config.json`. Outside SIT only release builds are
counted. Before you publish, declare the collection in the privacy policy, the
Google Play Data safety form and App Store privacy details.

To see events at once in Firebase console > Analytics > DebugView, connect an
Android device and run:

```bash
adb shell setprop debug.firebase.analytics.app com.structure.sit

# Stop it again
adb shell setprop debug.firebase.analytics.app .none.
```

## Performance

Firebase Performance Monitoring is on for SIT only, and only in release builds.
It measures app start by itself. Every call made with `AppService`, and the token
refresh, is timed in `lib/core/fcm_services/performance/performance_service.dart`: endpoint,
time, status code and size. Queries are left out and IDs become `id`, so all
products share `products/id`. Calls without an answer, such as timeouts, are not
timed; find them in the crash reports.

See the results in Firebase console > Performance > Network requests. To turn it
on for another flavor, set `performance_enabled` to `true` in
`lib/core/configs/<flavor>_config.json`.

## Placeholders to replace

- API hosts in `lib/core/configs/*_config.json`: SIT uses the DummyJSON demo API,
  the other flavors have no real host yet
- For your own backend: the paths in `lib/core/network/api_endpoints.dart` and
  the response keys in `lib/features/auth/`, `lib/features/user_info/`,
  `lib/features/product/` and `lib/core/network/token/api_token_refresh.dart`
- Release signing: Android in `android/app/build.gradle.kts`, iOS team in Xcode
- Starter Home content in `lib/features/home_screen/` and the splash icon in
  `lib/features/splash_screen/`
- Push notifications: on for SIT only (`fcm_enabled: true`). After sign-in the
  app asks for permission and gets the device token. Connect
  `lib/features/notification/repository/notification_repository.dart` to the
  backend so the token is stored; iOS also needs an APNs key in Firebase
