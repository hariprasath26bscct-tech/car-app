import 'fare_tariff.dart';

enum FareVerdict { fair, slightlyHigh, overcharged }

class FareBreakdown {
  const FareBreakdown({
    required this.baseFare,
    required this.distanceCharge,
    required this.nightCharge,
    required this.waitingCharge,
  });

  final double baseFare;
  final double distanceCharge;
  final double nightCharge;
  final double waitingCharge;

  double get total => baseFare + distanceCharge + nightCharge + waitingCharge;
}

class FareCheck {
  const FareCheck({
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.amountPaid,
    required this.breakdown,
    required this.isNightRide,
    required this.waitingMinutes,
    required this.checkedAt,
  });

  final String origin;
  final String destination;
  final double distanceKm;
  final double amountPaid;
  final FareBreakdown breakdown;
  final bool isNightRide;
  final double waitingMinutes;
  final DateTime checkedAt;

  double get estimatedFare => breakdown.total;

  double get difference => amountPaid - estimatedFare;
  double get differencePercent =>
      estimatedFare == 0 ? 0 : difference / estimatedFare * 100;

  FareVerdict get verdict {
    if (amountPaid > estimatedFare * 1.25) return FareVerdict.overcharged;
    if (amountPaid > estimatedFare * 1.10) return FareVerdict.slightlyHigh;
    return FareVerdict.fair;
  }

  String get verdictLabel => switch (verdict) {
    FareVerdict.fair => 'Looks fair',
    FareVerdict.slightlyHigh => 'Slightly high',
    FareVerdict.overcharged => 'Overcharged',
  };

  static double estimate({
    required double distanceKm,
    required FareTariff tariff,
    bool isNightRide = false,
    double waitingMinutes = 0,
  }) {
    return calculateBreakdown(
      distanceKm: distanceKm,
      tariff: tariff,
      isNightRide: isNightRide,
      waitingMinutes: waitingMinutes,
    ).total;
  }

  static FareBreakdown calculateBreakdown({
    required double distanceKm,
    required FareTariff tariff,
    bool isNightRide = false,
    double waitingMinutes = 0,
  }) {
    final extraDistance = distanceKm > tariff.includedKm
        ? distanceKm - tariff.includedKm
        : 0.0;
    final distanceCharge = extraDistance * tariff.ratePerKm;
    final meterFare = tariff.minimumFare + distanceCharge;
    return FareBreakdown(
      baseFare: tariff.minimumFare,
      distanceCharge: distanceCharge,
      nightCharge: isNightRide
          ? meterFare * tariff.nightChargePercent / 100
          : 0,
      waitingCharge: waitingMinutes * tariff.waitingChargePerMinute,
    );
  }
}
