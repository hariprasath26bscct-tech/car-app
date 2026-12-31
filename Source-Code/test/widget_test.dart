import 'package:fair_auto/app.dart';
import 'package:fair_auto/models/fare_check.dart';
import 'package:fair_auto/models/fare_tariff.dart';
import 'package:fair_auto/screens/calculator_screen.dart';
import 'package:fair_auto/screens/dashboard_screen.dart';
import 'package:fair_auto/screens/guide_screen.dart';
import 'package:fair_auto/screens/history_screen.dart';
import 'package:fair_auto/screens/tariff_screen.dart';
import 'package:fair_auto/utils/spoken_number_parser.dart';
import 'package:flutter/foundation.dart' show ValueKey;
import 'package:material_ui/material_ui.dart'
    show ListView, NavigationBar, TextField;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('voice number parser handles English and Tamil decimal input', () {
    expect(
      SpokenNumberParser.parse('four point two kilometres'),
      closeTo(4.2, 0.001),
    );
    expect(SpokenNumberParser.parse('one hundred and twenty rupees'), 120);
    expect(
      SpokenNumberParser.parse('நான்கு புள்ளி இரண்டு கிலோமீட்டர்'),
      closeTo(4.2, 0.001),
    );
    expect(SpokenNumberParser.parse('௪.௨'), closeTo(4.2, 0.001));
  });

  test(
    'fare estimate applies base fare and only charges beyond included distance',
    () {
      expect(
        FareCheck.estimate(
          distanceKm: 1,
          tariff: const FareTariff(
            minimumFare: 30,
            includedKm: 1.5,
            ratePerKm: 15,
            nightChargePercent: 0,
            waitingChargePerMinute: 0,
          ),
        ),
        30,
      );
      expect(
        FareCheck.estimate(
          distanceKm: 4.2,
          tariff: const FareTariff(
            minimumFare: 30,
            includedKm: 1.5,
            ratePerKm: 15,
            nightChargePercent: 0,
            waitingChargePerMinute: 0,
          ),
        ),
        closeTo(70.5, 0.001),
      );
    },
  );

  test(
    'fare estimate includes night surcharge and per-minute waiting charge',
    () {
      expect(
        FareCheck.estimate(
          distanceKm: 4.2,
          tariff: const FareTariff(
            minimumFare: 30,
            includedKm: 1.5,
            ratePerKm: 15,
            nightChargePercent: 50,
            waitingChargePerMinute: 2,
          ),
          isNightRide: true,
          waitingMinutes: 4,
        ),
        closeTo(113.75, 0.001),
      );
    },
  );

  test(
    'night charge follows an overnight time range and its enable switch',
    () {
      const tariff = FareTariff(
        minimumFare: 30,
        includedKm: 1.5,
        ratePerKm: 15,
        nightChargePercent: 50,
        waitingChargePerMinute: 0,
        nightChargeEnabled: true,
        nightStartMinutes: 22 * 60,
        nightEndMinutes: 6 * 60,
      );

      expect(tariff.isNightTime(22 * 60), isTrue);
      expect(tariff.isNightTime(5 * 60 + 59), isTrue);
      expect(tariff.isNightTime(6 * 60), isFalse);
      expect(tariff.isNightTime(12 * 60), isFalse);
      expect(
        const FareTariff(
          minimumFare: 30,
          includedKm: 1.5,
          ratePerKm: 15,
          nightChargePercent: 50,
          waitingChargePerMinute: 0,
        ).isNightTime(23 * 60),
        isFalse,
      );
    },
  );

  test(
    'fare verdict distinguishes fair, slightly high, and overcharged quotes',
    () {
      FareCheck check(double quote) => FareCheck(
        origin: 'Station',
        destination: 'Market',
        distanceKm: 4,
        amountPaid: quote,
        breakdown: const FareBreakdown(
          baseFare: 100,
          distanceCharge: 0,
          nightCharge: 0,
          waitingCharge: 0,
        ),
        isNightRide: false,
        waitingMinutes: 0,
        checkedAt: DateTime(2026),
      );

      expect(check(100).verdict, FareVerdict.fair);
      expect(check(110).verdict, FareVerdict.fair);
      expect(check(111).verdict, FareVerdict.slightlyHigh);
      expect(check(125).verdict, FareVerdict.slightlyHigh);
      expect(check(126).verdict, FareVerdict.overcharged);
      expect(check(74).verdict, FareVerdict.fair);
      expect(check(126).difference, 26);
      expect(check(126).differencePercent, 26);
    },
  );

  test(
    'fare breakdown totals the base, distance, night, and waiting charges',
    () {
      final breakdown = FareCheck.calculateBreakdown(
        distanceKm: 4.2,
        tariff: const FareTariff(
          minimumFare: 30,
          includedKm: 1.5,
          ratePerKm: 15,
          nightChargePercent: 50,
          waitingChargePerMinute: 2,
        ),
        isNightRide: true,
        waitingMinutes: 4,
      );

      expect(breakdown.baseFare, 30);
      expect(breakdown.distanceCharge, closeTo(40.5, 0.001));
      expect(breakdown.nightCharge, closeTo(35.25, 0.001));
      expect(breakdown.waitingCharge, 8);
      expect(breakdown.total, closeTo(113.75, 0.001));
    },
  );

  testWidgets(
    'home screen offers calculator, tariff, history, and help actions',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const FairAutoApp());
      await tester.pumpAndSettle();

      expect(find.text('Calculator fare'), findsOneWidget);
      expect(find.text('Tariff setting'), findsOneWidget);
      expect(find.text('History'), findsWidgets);
      expect(find.text('Help'), findsWidgets);

      await tester.tap(find.text('Tariff setting').first);
      await tester.pumpAndSettle();
      expect(find.text('Set your local rates'), findsOneWidget);
      expect(find.text('Minimum fare'), findsOneWidget);
      expect(find.text('Kilometres included'), findsOneWidget);
      expect(find.text('Rate per extra kilometre'), findsOneWidget);
      expect(find.text('Night charge'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('Waiting charge'), findsOneWidget);
    },
  );

  testWidgets('calculator accepts a decimal trip distance in kilometres', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Calculator fare'));
    await tester.tap(find.text('Calculator fare'));
    await tester.pumpAndSettle();

    final distanceField = find.byType(TextField).at(2);
    await tester.enterText(distanceField, '2.75');

    expect(tester.widget<TextField>(distanceField).controller?.text, '2.75');
  });

  testWidgets('checked fare is saved and searchable in trip history', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    final calculatorAction = find.descendant(
      of: find.byType(DashboardScreen),
      matching: find.text('Calculator fare'),
    );
    await tester.ensureVisible(calculatorAction);
    await tester.tap(calculatorAction);
    await tester.pumpAndSettle();
    final calculatorList = find.descendant(
      of: find.byType(CalculatorScreen),
      matching: find.byType(ListView),
    );
    for (
      var attempt = 0;
      attempt < 5 && find.text('Check this fare').evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(calculatorList, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    expect(find.text('Check this fare'), findsOneWidget);
    await tester.tap(find.text('Check this fare'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('History'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Monthly auto spending'), findsOneWidget);
    expect(find.text('Central Station → City Market'), findsOneWidget);

    final historySearch = find.descendant(
      of: find.byType(HistoryScreen),
      matching: find.byType(TextField),
    );
    await tester.enterText(historySearch, 'not a saved trip');
    await tester.pumpAndSettle();
    expect(find.text('No trips match “not a saved trip”.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('No trips saved yet'), findsOneWidget);
  });

  testWidgets('trusted contact can be saved from Help for the SOS action', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Help'),
      ),
    );
    await tester.pumpAndSettle();

    final guideList = find.descendant(
      of: find.byType(GuideScreen),
      matching: find.byType(ListView),
    );
    for (
      var attempt = 0;
      attempt < 5 && find.text('Save trusted contact').evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(guideList, const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await tester.drag(guideList, const Offset(0, -300));
    await tester.pumpAndSettle();
    final contactField = find.descendant(
      of: find.byType(GuideScreen),
      matching: find.byType(TextField),
    );
    await tester.enterText(contactField, '+919876543210');
    await tester.ensureVisible(find.text('Save trusted contact'));
    await tester.tap(find.text('Save trusted contact'));
    await tester.pumpAndSettle();
    expect(find.text('Trusted contact saved on this device.'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Opens a message draft to your trusted contact'),
      findsOneWidget,
    );
  });

  testWidgets('saved tariff rates are restored after reopening the app', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FairAutoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tariff setting'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(TariffScreen),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, '42');
    final tariffList = find.descendant(
      of: find.byType(TariffScreen),
      matching: find.byType(ListView),
    );
    for (
      var attempt = 0;
      attempt < 4 && find.text('Save tariff settings').evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(tariffList, const Offset(0, -450));
      await tester.pumpAndSettle();
    }
    expect(find.text('Save tariff settings'), findsOneWidget);
    await tester.ensureVisible(find.text('Save tariff settings'));
    await tester.tap(find.text('Save tariff settings'));
    await tester.pumpAndSettle();
    expect(find.text('Tariff settings saved on this device.'), findsOneWidget);

    await tester.pumpWidget(const FairAutoApp(key: ValueKey('reopened')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tariff').last);
    await tester.pumpAndSettle();

    final reopenedFields = find.descendant(
      of: find.byType(TariffScreen),
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<TextField>(reopenedFields.first).controller?.text,
      '42',
    );
  });
}
