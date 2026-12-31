class FareTariff {
  const FareTariff({
    required this.minimumFare,
    required this.includedKm,
    required this.ratePerKm,
    required this.nightChargePercent,
    required this.waitingChargePerMinute,
    this.nightChargeEnabled = false,
    this.nightStartMinutes = 22 * 60,
    this.nightEndMinutes = 6 * 60,
  });

  final double minimumFare;
  final double includedKm;
  final double ratePerKm;
  final double nightChargePercent;
  final double waitingChargePerMinute;
  final bool nightChargeEnabled;
  final int nightStartMinutes;
  final int nightEndMinutes;

  bool isNightTime(int minutesAfterMidnight) {
    if (!nightChargeEnabled || nightStartMinutes == nightEndMinutes) {
      return false;
    }
    if (nightStartMinutes < nightEndMinutes) {
      return minutesAfterMidnight >= nightStartMinutes &&
          minutesAfterMidnight < nightEndMinutes;
    }
    return minutesAfterMidnight >= nightStartMinutes ||
        minutesAfterMidnight < nightEndMinutes;
  }
}
