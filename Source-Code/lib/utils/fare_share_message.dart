import '../models/fare_check.dart';

String buildFareShareMessage({
  required FareCheck check,
  required int passengerCount,
}) {
  final direction = check.difference > 0
      ? 'higher'
      : check.difference < 0
      ? 'lower'
      : 'the same as';
  final difference = check.difference.abs().toStringAsFixed(2);
  final percentage = check.differencePercent.abs().toStringAsFixed(1);
  final lines = [
    'Fair Auto fare estimate',
    'Route: ${check.origin} to ${check.destination}',
    'Distance: ${check.distanceKm.toStringAsFixed(2)} km',
    'Estimated fare: ₹${check.estimatedFare.toStringAsFixed(2)}',
    'Driver price / amount paid: ₹${check.amountPaid.toStringAsFixed(2)}',
    'Difference: ₹$difference $direction (${check.differencePercent > 0
        ? '+'
        : check.differencePercent < 0
        ? '-'
        : ''}$percentage%)',
    'Verdict: ${check.verdictLabel}',
  ];
  if (passengerCount > 1) {
    lines.add(
      'Per person ($passengerCount passengers): ₹${(check.estimatedFare / passengerCount).toStringAsFixed(2)}',
    );
  }
  lines.add('Estimate based on entered local rates; confirm the final fare.');
  return lines.join('\n');
}
