import 'package:material_ui/material_ui.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({
    super.key,
    required this.trustedContact,
    required this.onSaveTrustedContact,
  });

  final String? trustedContact;
  final Future<bool> Function(String) onSaveTrustedContact;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  late final TextEditingController _contactController;
  bool _savingContact = false;

  @override
  void initState() {
    super.initState();
    _contactController = TextEditingController(text: widget.trustedContact);
  }

  @override
  void didUpdateWidget(covariant GuideScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trustedContact != widget.trustedContact) {
      _contactController.text = widget.trustedContact ?? '';
    }
  }

  @override
  void dispose() {
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _saveTrustedContact() async {
    final contact = _contactController.text.trim();
    if (!RegExp(r'^\+?[0-9().\-\s]{5,24}$').hasMatch(contact)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid trusted phone number.')),
      );
      return;
    }
    setState(() => _savingContact = true);
    final saved = await widget.onSaveTrustedContact(contact);
    if (!mounted) return;
    setState(() => _savingContact = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Trusted contact saved on this device.'
              : 'Contact was not saved.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            'A clearer way to check',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Use Fair Auto as a guide when agreeing on an auto-rickshaw fare.',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD229),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How the fare is calculated',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 10),
                Text(
                  'Meter fare = minimum fare + (trip distance − included kilometres) × rate per extra kilometre.',
                  style: TextStyle(fontSize: 16, height: 1.45),
                ),
                SizedBox(height: 10),
                Text(
                  'Example: ₹30 minimum + (4.2 km − 1.5 km) × ₹15/km = ₹70.50. Any enabled night surcharge and waiting charge are then added.',
                  style: TextStyle(fontSize: 15, height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Important: this is only an estimate',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 8),
                Text(
                  'Fair Auto is not an official fare meter and cannot guarantee the final price. Enter current local tariffs; tolls, traffic, route changes, and local rules may affect what you pay. Confirm the fare with the driver before travelling.',
                  style: TextStyle(height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _HelpStep(
            number: '1',
            title: 'Set local tariff rates',
            description: 'Enter the minimum fare, included kilometres, rate per extra kilometre, night charge, and waiting charge. Set the night hours and switch the night charge on.',
          ),
          const SizedBox(height: 12),
          const _HelpStep(
            number: '2',
            title: 'Add your trip details',
            description: 'Enter your start and destination, distance, quoted fare, and waiting time. Night charge follows your phone time and can be changed for a trip.',
          ),
          const SizedBox(height: 12),
          const _HelpStep(
            number: '3',
            title: 'Compare the estimate',
            description: 'Meter fare = minimum fare + extra kilometres × rate per kilometre. Quotes up to 10% over the estimate look fair, up to 25% are slightly high, and above that are marked overcharged.',
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good to know',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 9),
                Text(
                  'The starting tariff is an example, not an official city rate. Verify current local fares. Waiting and night charges use the rates you enter. Tolls, traffic, and route changes are not included. Discuss and agree on the final fare before you travel.',
                  style: TextStyle(height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SOS trusted contact',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Save a phone number on this device. SOS opens your messaging app with your current map location; review and send it yourself.',
                  style: TextStyle(color: colors.onSurfaceVariant, height: 1.4),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contactController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Trusted phone number',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _savingContact ? null : _saveTrustedContact,
                    icon: _savingContact
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _savingContact ? 'Saving…' : 'Save trusted contact',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Fare checks and tariff settings are saved on this device and work offline.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _HelpStep extends StatelessWidget {
  const _HelpStep({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: colors.primaryContainer,
              child: Text(
                number,
                style: TextStyle(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
