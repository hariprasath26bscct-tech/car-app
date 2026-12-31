import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/fare_check.dart';
import '../models/fare_tariff.dart';
import 'fare_display_screen.dart';
import '../services/gps_trip_tracker.dart';
import '../utils/fare_share_message.dart';
import '../utils/spoken_number_parser.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.tariff,
    required this.onCheck,
  });

  final FareTariff tariff;
  final Future<bool> Function(FareCheck) onCheck;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with WidgetsBindingObserver {
  final _originController = TextEditingController(text: 'Central Station');
  final _destinationController = TextEditingController(text: 'City Market');
  final _distanceController = TextEditingController(text: '4.2');
  final _amountPaidController = TextEditingController(text: '120');
  final _waitingMinutesController = TextEditingController(text: '0');
  final _gpsTracker = GpsTripTracker();
  final _speech = SpeechToText();
  bool? _nightChargeOverride;
  FareCheck? _result;
  int _passengerCount = 1;
  Timer? _clockRefreshTimer;
  Timer? _waitingTimer;
  int _elapsedWaitingSeconds = 0;
  double _gpsDistanceKm = 0;
  bool _isTrackingGps = false;
  bool _hasGpsFix = false;
  String _gpsStatus = 'GPS is off';
  String _speechLocale = 'en_IN';
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clockRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant CalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tariff != widget.tariff) {
      _result = null;
      _nightChargeOverride = null;
    }
  }

  bool get _isNightChargeActive {
    if (!widget.tariff.nightChargeEnabled) return false;
    final now = DateTime.now();
    return _nightChargeOverride ??
        widget.tariff.isNightTime(now.hour * 60 + now.minute);
  }

  double get _liveEstimatedFare => FareCheck.estimate(
    distanceKm: _gpsDistanceKm,
    tariff: widget.tariff,
    isNightRide: _isNightChargeActive,
    waitingMinutes:
        (double.tryParse(_waitingMinutesController.text) ?? 0) +
        _elapsedWaitingSeconds / 60,
  );

  Future<void> _startLiveTrip() async {
    setState(() => _gpsStatus = 'Requesting location access…');
    try {
      final error = await _gpsTracker.start(
        onDistanceChanged: (distance) {
          if (!mounted) return;
          setState(() {
            _gpsDistanceKm = distance;
            _hasGpsFix = true;
          });
        },
        onStatusChanged: (status) {
          if (mounted) setState(() => _gpsStatus = status);
        },
        onError: (error) {
          debugPrint('GPS trip tracking failed: $error');
          if (!mounted) return;
          setState(() {
            _isTrackingGps = false;
            _gpsStatus = 'GPS tracking stopped';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'GPS tracking stopped. Check location settings and try again.',
              ),
            ),
          );
        },
      );
      if (!mounted) return;
      if (error != null) {
        setState(() => _gpsStatus = error);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
        return;
      }
      setState(() {
        _gpsDistanceKm = 0;
        _hasGpsFix = false;
        _isTrackingGps = true;
        _gpsStatus = 'Waiting for an accurate GPS signal…';
      });
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not start GPS trip tracking: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _isTrackingGps = false;
        _gpsStatus = 'GPS could not be started';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not start GPS tracking. Check location settings and try again.',
          ),
        ),
      );
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Could not start GPS trip tracking: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _isTrackingGps = false;
        _gpsStatus = 'GPS is unavailable on this device';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('GPS tracking is unavailable on this device.'),
        ),
      );
    }
  }

  Future<void> _stopLiveTrip({bool useMeasuredDistance = true}) async {
    await _gpsTracker.stop();
    if (!mounted) return;
    setState(() {
      _isTrackingGps = false;
      _gpsStatus = _hasGpsFix ? 'Trip paused' : 'GPS is off';
      if (useMeasuredDistance && _hasGpsFix) {
        _distanceController.text = _gpsDistanceKm.toStringAsFixed(2);
      }
    });
  }

  void _clearTrip() {
    unawaited(_gpsTracker.stop());
    _isTrackingGps = false;
    _waitingTimer?.cancel();
    _waitingTimer = null;
    _originController.clear();
    _destinationController.clear();
    _distanceController.clear();
    _amountPaidController.clear();
    _waitingMinutesController.text = '0';
    setState(() {
      _elapsedWaitingSeconds = 0;
      _gpsDistanceKm = 0;
      _hasGpsFix = false;
      _gpsStatus = 'GPS is off';
      _nightChargeOverride = null;
      _result = null;
    });
  }

  void _toggleWaitingTimer() {
    if (_waitingTimer == null) {
      _waitingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsedWaitingSeconds++);
      });
    } else {
      _waitingTimer!.cancel();
      _waitingTimer = null;
    }
    setState(() {});
  }

  void _resetWaitingTimer() {
    _waitingTimer?.cancel();
    _waitingTimer = null;
    setState(() => _elapsedWaitingSeconds = 0);
  }

  Future<void> _listenForNumber(TextEditingController controller) async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted) {
            setState(() => _isListening = status == 'listening');
          }
        },
        onError: (error) {
          debugPrint('Speech recognition failed: ${error.errorMsg}');
          if (!mounted) return;
          setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Voice input failed. Please try again.'),
            ),
          );
        },
      );
      if (!mounted) return;
      if (!available) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Voice input is unavailable on this device.'),
          ),
        );
        return;
      }
      await _speech.listen(
        listenOptions: SpeechListenOptions(localeId: _speechLocale),
        onResult: (result) {
          if (!result.finalResult || !mounted) return;
          final number = SpokenNumberParser.parse(result.recognizedWords);
          if (number == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Could not understand a number. Please try again.',
                ),
              ),
            );
          } else {
            controller.text = number.toStringAsFixed(2);
          }
          setState(() => _isListening = false);
        },
      );
      if (mounted) setState(() => _isListening = true);
    } on PlatformException catch (error, stackTrace) {
      debugPrint('Could not start voice input: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _isListening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voice input could not be started.')),
      );
    } on MissingPluginException catch (error, stackTrace) {
      debugPrint('Voice input is unavailable: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _isListening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voice input is unavailable.')),
      );
    }
  }

  Future<void> _shareEstimate() async {
    final check = _result;
    if (check == null) return;
    final message = buildFareShareMessage(
      check: check,
      passengerCount: _passengerCount,
    );
    final uri = Uri.https('wa.me', '/', {'text': message});
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the WhatsApp share link.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _clockRefreshTimer?.cancel();
    _waitingTimer?.cancel();
    unawaited(_speech.stop());
    unawaited(_gpsTracker.stop());
    WidgetsBinding.instance.removeObserver(this);
    _originController.dispose();
    _destinationController.dispose();
    _distanceController.dispose();
    _amountPaidController.dispose();
    _waitingMinutesController.dispose();
    super.dispose();
  }

  Future<void> _checkFare() async {
    final distance = _isTrackingGps
        ? _gpsDistanceKm
        : double.tryParse(_distanceController.text);
    final amountPaid = double.tryParse(_amountPaidController.text);
    final additionalWaitingMinutes = double.tryParse(
      _waitingMinutesController.text,
    );
    final origin = _originController.text.trim();
    final destination = _destinationController.text.trim();
    if (origin.isEmpty ||
        destination.isEmpty ||
        distance == null ||
        amountPaid == null ||
        additionalWaitingMinutes == null ||
        distance <= 0 ||
        amountPaid <= 0 ||
        additionalWaitingMinutes < 0 ||
        (_isTrackingGps && !_hasGpsFix)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter both places, a valid distance and waiting time, and a fare greater than zero.',
          ),
        ),
      );
      return;
    }

    if (_isTrackingGps) await _stopLiveTrip();
    if (!mounted) return;
    _waitingTimer?.cancel();
    _waitingTimer = null;
    final waitingMinutes =
        additionalWaitingMinutes + _elapsedWaitingSeconds / 60;
    final isNightRide = _isNightChargeActive;
    final breakdown = FareCheck.calculateBreakdown(
      distanceKm: distance,
      tariff: widget.tariff,
      isNightRide: isNightRide,
      waitingMinutes: waitingMinutes,
    );
    final check = FareCheck(
      origin: origin,
      destination: destination,
      distanceKm: distance,
      amountPaid: amountPaid,
      breakdown: breakdown,
      isNightRide: isNightRide,
      waitingMinutes: waitingMinutes,
      checkedAt: DateTime.now(),
    );
    setState(() => _result = check);
    await widget.onCheck(check);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculator fare'),
        actions: [
          IconButton(
            onPressed: _clearTrip,
            tooltip: 'Clear trip details',
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          Text(
            'Check your auto fare',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 7),
          Text(
            'Enter the driver’s quote to see whether it looks fair.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          _SectionCard(
            title: 'Your trip',
            icon: Icons.route_rounded,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _speechLocale,
                  decoration: const InputDecoration(
                    labelText: 'Voice input language',
                    prefixIcon: Icon(Icons.language_rounded),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'en_IN', child: Text('English')),
                    DropdownMenuItem(
                      value: 'ta_IN',
                      child: Text('தமிழ் · Tamil'),
                    ),
                  ],
                  onChanged: (locale) {
                    if (locale != null) setState(() => _speechLocale = locale);
                  },
                ),
                const SizedBox(height: 12),
                _InputField(
                  controller: _originController,
                  label: 'From',
                  icon: Icons.trip_origin_rounded,
                ),
                const SizedBox(height: 12),
                _InputField(
                  controller: _destinationController,
                  label: 'To',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),
                _InputField(
                  controller: _distanceController,
                  label: 'Distance (km)',
                  icon: Icons.straighten_rounded,
                  decimal: true,
                  onVoice: () => _listenForNumber(_distanceController),
                  voiceListening: _isListening,
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Night charge',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    widget.tariff.nightChargeEnabled
                        ? 'Phone time ${TimeOfDay.now().format(context)} · ${_isNightChargeActive ? 'applies' : 'not active'}'
                        : 'Disabled in tariff settings',
                  ),
                  value: _isNightChargeActive,
                  onChanged: widget.tariff.nightChargeEnabled
                      ? (value) => setState(() => _nightChargeOverride = value)
                      : null,
                ),
                if (_nightChargeOverride != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _nightChargeOverride = null),
                      icon: const Icon(Icons.schedule_rounded),
                      label: const Text('Use phone time'),
                    ),
                  ),
                _InputField(
                  controller: _waitingMinutesController,
                  label: 'Additional wait time',
                  icon: Icons.hourglass_bottom_rounded,
                  suffix: 'min',
                  decimal: true,
                ),
                const SizedBox(height: 14),
                _WaitingTimerCard(
                  elapsedSeconds: _elapsedWaitingSeconds,
                  isRunning: _waitingTimer != null,
                  charge:
                      _elapsedWaitingSeconds /
                      60 *
                      widget.tariff.waitingChargePerMinute,
                  onToggle: _toggleWaitingTimer,
                  onReset: _resetWaitingTimer,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _LiveTripMeterCard(
            distanceKm: _gpsDistanceKm,
            fare: _liveEstimatedFare,
            hasFix: _hasGpsFix,
            isTracking: _isTrackingGps,
            status: _gpsStatus,
            onStart: _startLiveTrip,
            onStop: () => _stopLiveTrip(),
            onUseDistance: () {
              setState(
                () => _distanceController.text = _gpsDistanceKm.toStringAsFixed(
                  2,
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Quoted fare',
            icon: Icons.currency_rupee_rounded,
            child: _InputField(
              controller: _amountPaidController,
              label: 'Driver price / amount paid',
              icon: Icons.payments_outlined,
              prefix: '₹',
              onVoice: () => _listenForNumber(_amountPaidController),
              voiceListening: _isListening,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your tariff: ₹${widget.tariff.minimumFare.toStringAsFixed(0)} minimum · ₹${widget.tariff.ratePerKm.toStringAsFixed(0)}/km after ${widget.tariff.includedKm.toStringAsFixed(1)} km',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1BE),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Meter fare formula',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 5),
                Text(
                  '₹${widget.tariff.minimumFare.toStringAsFixed(0)} minimum + extra km × ₹${widget.tariff.ratePerKm.toStringAsFixed(0)}/km',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Extra km = trip distance beyond ${widget.tariff.includedKm.toStringAsFixed(1)} included km. Night and waiting charges are added separately.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Split fare between',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 1, label: Text('1 passenger')),
              ButtonSegment(value: 2, label: Text('2 passengers')),
              ButtonSegment(value: 3, label: Text('3 passengers')),
            ],
            selected: {_passengerCount},
            onSelectionChanged: (selection) =>
                setState(() => _passengerCount = selection.first),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _checkFare,
            icon: const Icon(Icons.search_rounded),
            label: const Text('Check this fare'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: 18),
            _ResultCard(check: _result!, passengerCount: _passengerCount),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => FareDisplayScreen(
                      check: _result!,
                      passengerCount: _passengerCount,
                    ),
                  ),
                ),
                icon: const Icon(Icons.visibility_rounded),
                label: const Text('Show driver fare'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF171717),
                  foregroundColor: const Color(0xFFFFD229),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _shareEstimate,
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share estimate on WhatsApp'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'Estimate only. Traffic, tolls, and local rules can change the final fare.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _WaitingTimerCard extends StatelessWidget {
  const _WaitingTimerCard({
    required this.elapsedSeconds,
    required this.isRunning,
    required this.charge,
    required this.onToggle,
    required this.onReset,
  });

  final int elapsedSeconds;
  final bool isRunning;
  final double charge;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final minutes = elapsedSeconds ~/ 60;
    final seconds = elapsedSeconds % 60;
    final time =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1BE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Waiting timer',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          Text(
            'Timer charge: ₹${charge.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onToggle,
                  icon: Icon(
                    isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(isRunning ? 'Pause timer' : 'Start timer'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: onReset,
                tooltip: 'Reset waiting timer',
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiveTripMeterCard extends StatelessWidget {
  const _LiveTripMeterCard({
    required this.distanceKm,
    required this.fare,
    required this.hasFix,
    required this.isTracking,
    required this.status,
    required this.onStart,
    required this.onStop,
    required this.onUseDistance,
  });

  final double distanceKm;
  final double fare;
  final bool hasFix;
  final bool isTracking;
  final String status;
  final Future<void> Function() onStart;
  final Future<void> Function() onStop;
  final VoidCallback onUseDistance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF171717),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.my_location_rounded, color: Color(0xFFFFD229)),
              SizedBox(width: 9),
              Text(
                'Live GPS trip meter',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _LiveValue(
                  label: 'DISTANCE',
                  value: hasFix
                      ? '${distanceKm.toStringAsFixed(2)} km'
                      : '— km',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LiveValue(
                  label: 'ESTIMATED FARE',
                  value: hasFix ? '₹${fare.toStringAsFixed(2)}' : '—',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            status,
            style: const TextStyle(color: Color(0xFFFFE88A), fontSize: 14),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: isTracking ? onStop : onStart,
              icon: Icon(
                isTracking ? Icons.stop_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(
                isTracking ? 'Stop & use distance' : 'Start live trip',
              ),
            ),
          ),
          if (hasFix && !isTracking) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onUseDistance,
                icon: const Icon(Icons.route_rounded, color: Color(0xFFFFD229)),
                label: const Text(
                  'Use measured distance',
                  style: TextStyle(color: Color(0xFFFFD229)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Uses GPS during the ride. Only the distance is kept in trip history.',
            style: TextStyle(
              color: colors.onInverseSurface.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveValue extends StatelessWidget {
  const _LiveValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFFFE88A),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.icon,
    this.suffix,
    this.prefix,
    this.decimal = false,
    this.onVoice,
    this.voiceListening = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? suffix;
  final String? prefix;
  final bool decimal;
  final VoidCallback? onVoice;
  final bool voiceListening;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: decimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: decimal || prefix != null
          ? [
              FilteringTextInputFormatter.allow(
                decimal ? RegExp(r'^\d*\.?\d{0,2}') : RegExp(r'^\d*'),
              ),
            ]
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        prefixText: prefix == null ? null : '$prefix ',
        suffixText: suffix,
        suffixIcon: onVoice == null
            ? null
            : IconButton(
                tooltip: voiceListening ? 'Stop listening' : 'Speak a number',
                onPressed: onVoice,
                icon: Icon(
                  voiceListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                ),
              ),
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.check, required this.passengerCount});

  final FareCheck check;
  final int passengerCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isOvercharged = check.verdict == FareVerdict.overcharged;
    final isSlightlyHigh = check.verdict == FareVerdict.slightlyHigh;
    const accent = Color(0xFF171717);
    final background = isOvercharged
        ? const Color(0xFFFFD6A5)
        : isSlightlyHigh
        ? const Color(0xFFFFF1BE)
        : const Color(0xFFFFD229);
    final difference = check.difference.abs().toStringAsFixed(2);
    final percentDifference = check.differencePercent.abs().toStringAsFixed(1);
    final differenceLabel = check.difference > 0
        ? '₹$difference higher (+$percentDifference%)'
        : check.difference < 0
        ? '₹$difference lower (-$percentDifference%)'
        : 'Matches estimate (0.0%)';
    final detail = switch (check.verdict) {
      FareVerdict.overcharged => 'More than 25% over the estimate',
      FareVerdict.slightlyHigh =>
        'More than 10% and up to 25% over the estimate',
      FareVerdict.fair => 'Within 10% of the estimate',
    };
    final chargeDetails = [
      if (check.isNightRide) 'night charge',
      if (check.waitingMinutes > 0)
        '${check.waitingMinutes.toStringAsFixed(0)} min waiting',
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOvercharged
                    ? Icons.warning_amber_rounded
                    : isSlightlyHigh
                    ? Icons.trending_up_rounded
                    : Icons.check_circle_outline_rounded,
                color: accent,
              ),
              const SizedBox(width: 8),
              Text(
                check.verdictLabel,
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Difference from estimate',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  differenceLabel,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Fare breakdown',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 9),
          _BreakdownRow(label: 'Base fare', amount: check.breakdown.baseFare),
          const SizedBox(height: 7),
          _BreakdownRow(
            label: 'Distance (extra km)',
            amount: check.breakdown.distanceCharge,
          ),
          const SizedBox(height: 7),
          _BreakdownRow(
            label: 'Night charge',
            amount: check.breakdown.nightCharge,
          ),
          const SizedBox(height: 7),
          _BreakdownRow(
            label: 'Waiting charge',
            amount: check.breakdown.waitingCharge,
          ),
          const Divider(height: 22),
          _BreakdownRow(
            label: 'Estimated total',
            amount: check.estimatedFare,
            emphasize: true,
          ),
          const SizedBox(height: 7),
          _BreakdownRow(
            label: 'Per passenger ($passengerCount)',
            amount: check.estimatedFare / passengerCount,
            emphasize: passengerCount > 1,
          ),
          const SizedBox(height: 5),
          Text(
            detail,
            style: TextStyle(color: accent, fontWeight: FontWeight.w600),
          ),
          if (chargeDetails.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Includes ${chargeDetails.join(' + ')}',
              style: TextStyle(color: accent),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Based on the rates you entered. Confirm the final fare with the driver.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    this.emphasize = false,
  });

  final String label;
  final double amount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasize ? 18 : 15,
      fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text('₹${amount.toStringAsFixed(2)}', style: style),
      ],
    );
  }
}
