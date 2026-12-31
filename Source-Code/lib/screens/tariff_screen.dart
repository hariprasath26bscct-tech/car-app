import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/fare_tariff.dart';

class TariffScreen extends StatefulWidget {
  const TariffScreen({super.key, required this.tariff, required this.onSave});

  final FareTariff tariff;
  final Future<bool> Function(FareTariff) onSave;

  @override
  State<TariffScreen> createState() => _TariffScreenState();
}

class _TariffScreenState extends State<TariffScreen> {
  late final TextEditingController _minimumFareController;
  late final TextEditingController _includedKmController;
  late final TextEditingController _ratePerKmController;
  late final TextEditingController _nightChargeController;
  late final TextEditingController _waitingChargeController;
  bool _saving = false;
  late bool _nightChargeEnabled;
  late TimeOfDay _nightStartTime;
  late TimeOfDay _nightEndTime;
  final Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    _minimumFareController = TextEditingController(
      text: widget.tariff.minimumFare.toStringAsFixed(0),
    );
    _includedKmController = TextEditingController(
      text: widget.tariff.includedKm.toStringAsFixed(1),
    );
    _ratePerKmController = TextEditingController(
      text: widget.tariff.ratePerKm.toStringAsFixed(0),
    );
    _nightChargeController = TextEditingController(
      text: widget.tariff.nightChargePercent.toStringAsFixed(0),
    );
    _waitingChargeController = TextEditingController(
      text: widget.tariff.waitingChargePerMinute.toStringAsFixed(0),
    );
    _nightChargeEnabled = widget.tariff.nightChargeEnabled;
    _nightStartTime = _timeOfDay(widget.tariff.nightStartMinutes);
    _nightEndTime = _timeOfDay(widget.tariff.nightEndMinutes);
  }

  TimeOfDay _timeOfDay(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  int _minutesOfDay(TimeOfDay time) => time.hour * 60 + time.minute;

  @override
  void didUpdateWidget(covariant TariffScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tariff != widget.tariff) {
      _minimumFareController.text = widget.tariff.minimumFare.toStringAsFixed(
        0,
      );
      _includedKmController.text = widget.tariff.includedKm.toStringAsFixed(1);
      _ratePerKmController.text = widget.tariff.ratePerKm.toStringAsFixed(0);
      _nightChargeController.text = widget.tariff.nightChargePercent
          .toStringAsFixed(0);
      _waitingChargeController.text = widget.tariff.waitingChargePerMinute
          .toStringAsFixed(0);
      _nightChargeEnabled = widget.tariff.nightChargeEnabled;
      _nightStartTime = _timeOfDay(widget.tariff.nightStartMinutes);
      _nightEndTime = _timeOfDay(widget.tariff.nightEndMinutes);
    }
  }

  @override
  void dispose() {
    _minimumFareController.dispose();
    _includedKmController.dispose();
    _ratePerKmController.dispose();
    _nightChargeController.dispose();
    _waitingChargeController.dispose();
    super.dispose();
  }

  Future<void> _pickNightTime({required bool isStart}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isStart ? _nightStartTime : _nightEndTime,
      helpText: isStart ? 'Night charge starts' : 'Night charge ends',
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isStart) {
        _nightStartTime = selected;
      } else {
        _nightEndTime = selected;
      }
    });
  }

  Future<void> _save() async {
    final minimumFare = double.tryParse(_minimumFareController.text);
    final includedKm = double.tryParse(_includedKmController.text);
    final ratePerKm = double.tryParse(_ratePerKmController.text);
    final nightChargePercent = double.tryParse(_nightChargeController.text);
    final waitingChargePerMinute = double.tryParse(
      _waitingChargeController.text,
    );
    final errors = <String, String>{};
    void validate(String field, double? value) {
      if (value == null || !value.isFinite) {
        errors[field] = 'Enter a number.';
      } else if (value <= 0) {
        errors[field] = 'Must be greater than zero.';
      }
    }

    validate('minimumFare', minimumFare);
    validate('includedKm', includedKm);
    validate('ratePerKm', ratePerKm);
    validate('nightChargePercent', nightChargePercent);
    validate('waitingChargePerMinute', waitingChargePerMinute);
    setState(() {
      _fieldErrors
        ..clear()
        ..addAll(errors);
    });
    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please correct the highlighted tariff settings.'),
        ),
      );
      return;
    }
    if (_nightChargeEnabled && _nightStartTime == _nightEndTime) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Choose different start and end times for the night charge.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final saved = await widget.onSave(
      FareTariff(
        minimumFare: minimumFare!,
        includedKm: includedKm!,
        ratePerKm: ratePerKm!,
        nightChargePercent: nightChargePercent!,
        waitingChargePerMinute: waitingChargePerMinute!,
        nightChargeEnabled: _nightChargeEnabled,
        nightStartMinutes: _minutesOfDay(_nightStartTime),
        nightEndMinutes: _minutesOfDay(_nightEndTime),
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Tariff settings saved on this device.'
              : 'Settings were not saved. Please try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tariff setting')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            'Set your local rates',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Fair Auto uses these values to estimate your trip. Check current rates in your area.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          _RateField(
            controller: _minimumFareController,
            title: 'Minimum fare',
            prefix: '₹',
            suffix: 'starting fare',
            errorText: _fieldErrors['minimumFare'],
            onChanged: (_) =>
                setState(() => _fieldErrors.remove('minimumFare')),
          ),
          const SizedBox(height: 14),
          _RateField(
            controller: _includedKmController,
            title: 'Kilometres included',
            suffix: 'km',
            decimal: true,
            errorText: _fieldErrors['includedKm'],
            onChanged: (_) => setState(() => _fieldErrors.remove('includedKm')),
          ),
          const SizedBox(height: 14),
          _RateField(
            controller: _ratePerKmController,
            title: 'Rate per extra kilometre',
            prefix: '₹',
            suffix: 'per km',
            errorText: _fieldErrors['ratePerKm'],
            onChanged: (_) => setState(() => _fieldErrors.remove('ratePerKm')),
          ),
          const SizedBox(height: 14),
          _RateField(
            controller: _nightChargeController,
            title: 'Night charge',
            suffix: '% extra',
            errorText: _fieldErrors['nightChargePercent'],
            onChanged: (_) =>
                setState(() => _fieldErrors.remove('nightChargePercent')),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Enable night charge',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _nightChargeEnabled
                  ? 'Automatically applies during the night hours below.'
                  : 'Night surcharge is turned off.',
            ),
            value: _nightChargeEnabled,
            onChanged: (enabled) =>
                setState(() => _nightChargeEnabled = enabled),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Night charge hours',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _nightChargeEnabled
                          ? () => _pickNightTime(isStart: true)
                          : null,
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text('Start ${_nightStartTime.format(context)}'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _nightChargeEnabled
                          ? () => _pickNightTime(isStart: false)
                          : null,
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text('End ${_nightEndTime.format(context)}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _RateField(
            controller: _waitingChargeController,
            title: 'Waiting charge',
            prefix: '₹',
            suffix: 'per minute',
            decimal: true,
            errorText: _fieldErrors['waitingChargePerMinute'],
            onChanged: (_) =>
                setState(() => _fieldErrors.remove('waitingChargePerMinute')),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save tariff settings'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: colors.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Night charge is applied as a percentage of the meter fare. Waiting is charged per minute. These are example defaults, not official local rates.',
                    style: TextStyle(height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RateField extends StatelessWidget {
  const _RateField({
    required this.controller,
    required this.title,
    required this.suffix,
    this.prefix,
    this.decimal = false,
    this.errorText,
    this.onChanged,
  });

  final TextEditingController controller;
  final String title;
  final String suffix;
  final String? prefix;
  final bool decimal;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
              decimal ? RegExp(r'^\d*\.?\d{0,2}') : RegExp(r'^\d*'),
            ),
          ],
          decoration: InputDecoration(
            prefixText: prefix == null ? null : '$prefix ',
            suffixText: suffix,
            errorText: errorText,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
