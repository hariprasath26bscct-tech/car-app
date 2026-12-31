# Fair Auto

Fair Auto is an offline-first Flutter app that helps passengers compare an
auto-rickshaw driver's quote with an estimate based on local rates.

## Features

- Fare calculator with editable minimum fare, included distance, per-kilometre,
  night, and waiting rates.
- Waiting timer, live GPS distance/fare meter, day/night charge controls, and
  fare splitting for up to three passengers.
- Persistent, searchable trip history with deletion and a monthly spending
  chart.
- Large driver-facing fare display and WhatsApp estimate sharing.
- English and Tamil voice number input, dark mode, and an SOS SMS draft with a
  current-location map link to a saved trusted contact.
- Local tariff and trip storage; core fare calculation and history work offline.

Estimates are not official fare quotes. Defaults are examples, not official
rates. Verify local tariffs and agree on the fare with the driver. Map-based
pickup/drop selection and road-route distance are not included; GPS measures the
route travelled during a ride.

## Run, test, and build

```powershell
cd Source-Code
flutter pub get
flutter run
flutter test
flutter analyze
flutter build apk --release
```

The release APK is in `apk/fair-auto-1.0.0.apk`.
