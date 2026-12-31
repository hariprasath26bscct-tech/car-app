import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class FareDisplayScreen extends StatelessWidget {
  const FareDisplayScreen({
    super.key,
    required this.check,
    this.passengerCount = 1,
  });

  final FareCheck check;
  final int passengerCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171717),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171717),
        foregroundColor: Colors.white,
        title: const Text('Show driver'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.local_taxi_rounded,
                  color: Color(0xFFFFD229),
                  size: 48,
                ),
                const SizedBox(height: 16),
                const Text(
                  'ESTIMATED FARE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFFFE88A),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 16),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '₹${check.estimatedFare.toStringAsFixed(2)}',
                    semanticsLabel:
                        'Estimated fare ${check.estimatedFare.toStringAsFixed(2)} rupees',
                    style: const TextStyle(
                      color: Color(0xFFFFD229),
                      fontSize: 76,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (passengerCount > 1) ...[
                  const SizedBox(height: 14),
                  Text(
                    '₹${(check.estimatedFare / passengerCount).toStringAsFixed(2)} per person',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Split between $passengerCount passengers',
                    style: const TextStyle(
                      color: Color(0xFFE3E3E3),
                      fontSize: 16,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF292929),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF484848)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${check.origin}  →  ${check.destination}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${check.distanceKm.toStringAsFixed(2)} km · ${check.verdictLabel}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFE3E3E3),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'A local estimate, not an official meter reading. Agree on the final fare before the ride.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFD0D0D0),
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
