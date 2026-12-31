# Source-Code/

The Flutter application lives here. All `flutter` commands run from this folder.

## Fair Auto

Fair Auto is an offline-first passenger tool for estimating auto-rickshaw fares.
It includes editable local tariffs, day/night and waiting charges, a live GPS
trip meter, trip history and monthly spending, fare splitting, a driver-facing
estimate, and WhatsApp sharing. Voice entry supports English and Tamil number
dictation.

Tariffs, saved fare checks, dark-mode preference, and the optional trusted
contact are stored locally on the device. GPS and microphone access are only
requested when starting those features. SOS opens an SMS draft with a map link;
the user reviews and sends it.

Fare estimates are not official quotes. Confirm local rates and agree on the
fare with the driver. Road-route distance and map-based pickup/drop selection
are not currently included; the GPS meter records the route actually travelled.

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run            # Android device / emulator
flutter build apk --release
```

## Starting a new project here

If this folder is empty, scaffold the app in place:

```powershell
flutter create . --project-name <your_app> --org com.example --platforms=android,web
```

