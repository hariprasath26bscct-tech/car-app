import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/fare_check.dart';
import 'models/fare_tariff.dart';
import 'screens/calculator_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'screens/tariff_screen.dart';
import 'theme/app_theme.dart';

class FairAutoApp extends StatefulWidget {
  const FairAutoApp({super.key});

  @override
  State<FairAutoApp> createState() => _FairAutoAppState();
}

class _FairAutoAppState extends State<FairAutoApp> {
  static const _tariffStorageKey = 'fair_auto.tariff.v1';
  static const _historyStorageKey = 'fair_auto.trip_history.v1';
  static const _darkModeStorageKey = 'fair_auto.dark_mode';
  static const _trustedContactStorageKey = 'fair_auto.trusted_contact';
  static const _defaultTariff = FareTariff(
    minimumFare: 30,
    includedKm: 1.5,
    ratePerKm: 15,
    nightChargePercent: 50,
    waitingChargePerMinute: 1,
    nightChargeEnabled: false,
    nightStartMinutes: 22 * 60,
    nightEndMinutes: 6 * 60,
  );

  int _selectedIndex = 0;
  List<FareCheck> _checks = [];
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  FareTariff _tariff = _defaultTariff;
  bool _isLoadingTariff = true;
  bool _isDarkMode = false;
  String? _trustedContact;

  @override
  void initState() {
    super.initState();
    _loadTariff();
  }

  Future<void> _loadTariff() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedTariff = preferences.getString(_tariffStorageKey);
      final tariff = savedTariff == null
          ? _defaultTariff
          : _decodeTariff(savedTariff);
      var checks = <FareCheck>[];
      String? historyError;
      final savedHistory = preferences.getString(_historyStorageKey);
      if (savedHistory != null) {
        try {
          checks = _decodeHistory(savedHistory);
        } on FormatException catch (error, stackTrace) {
          debugPrint('Saved trip history could not be read: $error');
          debugPrintStack(stackTrace: stackTrace);
          historyError = 'Saved trip history could not be read.';
        }
      }
      if (!mounted) return;
      setState(() {
        _tariff = tariff;
        _checks = checks;
        _isDarkMode = preferences.getBool(_darkModeStorageKey) ?? false;
        _trustedContact = preferences.getString(_trustedContactStorageKey);
        _isLoadingTariff = false;
      });
      if (historyError != null) _showStorageError(historyError);
    } on FormatException catch (error, stackTrace) {
      _reportStorageError(
        'Saved tariff settings could not be read. Example defaults are in use.',
        error,
        stackTrace,
      );
    } on PlatformException catch (error, stackTrace) {
      _reportStorageError(
        'Tariff storage is unavailable. Changes may not be saved.',
        error,
        stackTrace,
      );
    } on MissingPluginException catch (error, stackTrace) {
      _reportStorageError(
        'Tariff storage is unavailable. Changes may not be saved.',
        error,
        stackTrace,
      );
    }
  }

  List<FareCheck> _decodeHistory(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Trip history must be a list.');
    }
    return decoded.map((entry) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Trip history entry must be an object.');
      }
      final breakdownData = entry['breakdown'];
      if (breakdownData is! Map<String, dynamic>) {
        throw const FormatException('Trip fare breakdown is missing.');
      }
      double readNumber(Map<String, dynamic> values, String key) {
        final value = values[key];
        if (value is! num || !value.isFinite || value < 0) {
          throw FormatException('Invalid trip history value: $key');
        }
        return value.toDouble();
      }

      final origin = entry['origin'];
      final destination = entry['destination'];
      final isNightRide = entry['isNightRide'];
      final checkedAtString = entry['checkedAt'];
      final checkedAt = checkedAtString is String
          ? DateTime.tryParse(checkedAtString)
          : null;
      if (origin is! String ||
          destination is! String ||
          isNightRide is! bool ||
          checkedAt == null) {
        throw const FormatException('Trip history entry is incomplete.');
      }
      return FareCheck(
        origin: origin,
        destination: destination,
        distanceKm: readNumber(entry, 'distanceKm'),
        amountPaid: readNumber(entry, 'amountPaid'),
        breakdown: FareBreakdown(
          baseFare: readNumber(breakdownData, 'baseFare'),
          distanceCharge: readNumber(breakdownData, 'distanceCharge'),
          nightCharge: readNumber(breakdownData, 'nightCharge'),
          waitingCharge: readNumber(breakdownData, 'waitingCharge'),
        ),
        isNightRide: isNightRide,
        waitingMinutes: readNumber(entry, 'waitingMinutes'),
        checkedAt: checkedAt,
      );
    }).toList();
  }

  Map<String, Object> _encodeCheck(FareCheck check) => {
    'origin': check.origin,
    'destination': check.destination,
    'distanceKm': check.distanceKm,
    'amountPaid': check.amountPaid,
    'breakdown': {
      'baseFare': check.breakdown.baseFare,
      'distanceCharge': check.breakdown.distanceCharge,
      'nightCharge': check.breakdown.nightCharge,
      'waitingCharge': check.breakdown.waitingCharge,
    },
    'isNightRide': check.isNightRide,
    'waitingMinutes': check.waitingMinutes,
    'checkedAt': check.checkedAt.toIso8601String(),
  };

  FareTariff _decodeTariff(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Tariff settings must be a JSON object.');
    }

    double readRate(String name) {
      final value = decoded[name];
      if (value is! num || !value.isFinite || value < 0) {
        throw FormatException('Invalid tariff value: $name');
      }
      return value.toDouble();
    }

    int readTime(String name, int defaultValue) {
      final value = decoded[name];
      if (value == null) return defaultValue;
      if (value is! num ||
          value < 0 ||
          value > 1439 ||
          value.toInt() != value) {
        throw FormatException('Invalid tariff time: $name');
      }
      return value.toInt();
    }

    final nightChargeEnabled = decoded['nightChargeEnabled'];
    if (nightChargeEnabled != null && nightChargeEnabled is! bool) {
      throw const FormatException('Invalid tariff value: nightChargeEnabled');
    }

    return FareTariff(
      minimumFare: readRate('minimumFare'),
      includedKm: readRate('includedKm'),
      ratePerKm: readRate('ratePerKm'),
      nightChargePercent: readRate('nightChargePercent'),
      waitingChargePerMinute: readRate('waitingChargePerMinute'),
      nightChargeEnabled: nightChargeEnabled == true,
      nightStartMinutes: readTime('nightStartMinutes', 22 * 60),
      nightEndMinutes: readTime('nightEndMinutes', 6 * 60),
    );
  }

  Future<bool> _saveTariff(FareTariff tariff) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _tariffStorageKey,
        jsonEncode({
          'minimumFare': tariff.minimumFare,
          'includedKm': tariff.includedKm,
          'ratePerKm': tariff.ratePerKm,
          'nightChargePercent': tariff.nightChargePercent,
          'waitingChargePerMinute': tariff.waitingChargePerMinute,
          'nightChargeEnabled': tariff.nightChargeEnabled,
          'nightStartMinutes': tariff.nightStartMinutes,
          'nightEndMinutes': tariff.nightEndMinutes,
        }),
      );
      if (!saved) {
        _showStorageError('Could not save tariff settings. Please try again.');
        return false;
      }
      if (!mounted) return false;
      setState(() => _tariff = tariff);
      return true;
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not save tariff settings: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError(
        'Could not save tariff settings. Check device storage and try again.',
      );
      return false;
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not save tariff settings: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError(
        'Tariff storage is unavailable. Settings were not saved.',
      );
      return false;
    }
  }

  void _reportStorageError(
    String message,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint('$message $error');
    debugPrintStack(stackTrace: stackTrace);
    if (mounted) {
      setState(() {
        _tariff = _defaultTariff;
        _isLoadingTariff = false;
      });
    }
    _showStorageError(message);
  }

  void _showStorageError(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(message)),
      );
    });
  }

  Future<bool> _saveCheck(FareCheck check) async {
    final updated = [check, ..._checks];
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _historyStorageKey,
        jsonEncode(updated.map(_encodeCheck).toList()),
      );
      if (!mounted) return false;
      setState(() => _checks = updated);
      if (!saved) {
        _showStorageError(
          'Trip is available this session but could not be saved on this device.',
        );
      }
      return saved;
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not save trip history: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _checks = updated);
      _showStorageError(
        'Trip is available this session but could not be saved on this device.',
      );
      return false;
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not save trip history: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _checks = updated);
      _showStorageError(
        'Trip is available this session but could not be saved on this device.',
      );
      return false;
    }
  }

  Future<bool> _deleteCheck(FareCheck check) async {
    final updated = _checks.where((trip) => !identical(trip, check)).toList();
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _historyStorageKey,
        jsonEncode(updated.map(_encodeCheck).toList()),
      );
      if (!saved) {
        _showStorageError('Could not delete this trip from device history.');
        return false;
      }
      if (mounted) setState(() => _checks = updated);
      return true;
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not delete trip history: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError('Could not delete this trip from device history.');
      return false;
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not delete trip history: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError(
        'Trip history storage is unavailable. Nothing was deleted.',
      );
      return false;
    }
  }

  Future<void> _toggleDarkMode() async {
    final enabled = !_isDarkMode;
    setState(() => _isDarkMode = enabled);
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool(_darkModeStorageKey, enabled);
      if (!saved) {
        _showStorageError(
          'Dark mode changed for this session but could not be saved.',
        );
      }
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not save dark mode preference: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError(
        'Dark mode changed for this session but could not be saved.',
      );
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not save dark mode preference: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError(
        'Dark mode changed for this session but could not be saved.',
      );
    }
  }

  Future<bool> _saveTrustedContact(String contact) async {
    final normalized = contact.trim();
    if (normalized.isEmpty) return false;
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _trustedContactStorageKey,
        normalized,
      );
      if (!saved) {
        _showStorageError('Trusted contact could not be saved.');
        return false;
      }
      if (mounted) setState(() => _trustedContact = normalized);
      return true;
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not save trusted contact: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError('Trusted contact could not be saved on this device.');
      return false;
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not save trusted contact: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError('Trusted contact storage is unavailable.');
      return false;
    }
  }

  Future<void> _openSosDraft() async {
    final contact = _trustedContact;
    if (contact == null || contact.trim().isEmpty) {
      _showStorageError('Add a trusted contact in Help before using SOS.');
      setState(() => _selectedIndex = 4);
      return;
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showStorageError(
          'Turn on location services to include your location.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showStorageError(
          'Allow location access to include it in the SOS draft.',
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final mapLink =
          'https://maps.google.com/?q=${position.latitude},${position.longitude}';
      final body = 'I need help. My current location: $mapLink';
      final smsUri = Uri.parse(
        'sms:$contact?body=${Uri.encodeComponent(body)}',
      );
      if (!await launchUrl(smsUri, mode: LaunchMode.externalApplication)) {
        _showStorageError(
          'Could not open the messaging app for the SOS draft.',
        );
      }
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not prepare SOS message: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError('Could not prepare the SOS message. Please try again.');
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not prepare SOS message: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError('SOS is unavailable on this device.');
    } on Exception catch (error, stackTrace) {
      debugPrint('Could not prepare SOS message: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showStorageError(
        'Could not get your location. Check GPS and try the SOS button again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      DashboardScreen(
        onNavigate: (index) => setState(() => _selectedIndex = index),
        recentCheck: _checks.isEmpty ? null : _checks.first,
        isDarkMode: _isDarkMode,
        onToggleDarkMode: _toggleDarkMode,
        trustedContact: _trustedContact,
        onSos: _openSosDraft,
      ),
      CalculatorScreen(tariff: _tariff, onCheck: _saveCheck),
      TariffScreen(tariff: _tariff, onSave: _saveTariff),
      HistoryScreen(checks: _checks, onDelete: _deleteCheck),
      GuideScreen(
        trustedContact: _trustedContact,
        onSaveTrustedContact: _saveTrustedContact,
      ),
    ];

    return MaterialApp(
      title: 'Fair Auto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      scaffoldMessengerKey: _messengerKey,
      home: Scaffold(
        body: _isLoadingTariff
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_taxi_rounded,
                      size: 52,
                      color: AppTheme.black,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Fair Auto',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 18),
                    const CircularProgressIndicator(),
                  ],
                ),
              )
            : IndexedStack(index: _selectedIndex, children: destinations),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'Calculator',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune),
              label: 'Tariff',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.help_outline_rounded),
              selectedIcon: Icon(Icons.help_rounded),
              label: 'Help',
            ),
          ],
        ),
      ),
    );
  }
}
