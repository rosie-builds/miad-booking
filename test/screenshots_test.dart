import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:miad/app.dart';
import 'package:miad/data/booking_repository.dart';
import 'package:miad/data/db.dart';
import 'package:miad/services/clock.dart';
import 'package:miad/theme/app_theme.dart';
import 'package:miad/ui/screens/splash_screen.dart';
import 'package:miad/ui/widgets/provider_card.dart';

/// Renders the real screens with the real SQLite data at a phone viewport and
/// writes the PNGs in test/goldens/ (copied into docs/screenshots).
///
/// Run with: flutter test test/screenshots_test.dart --update-goldens
final DateTime monday = DateTime(2026, 12, 14, 10, 0);

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
  }
  await loader.load();
}

String? _materialIconsPath() {
  // .../flutter/bin/cache/dart-sdk/bin/dart -> .../flutter
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 5; i++) {
    dir = dir.parent;
  }
  final candidate = File(
      '${dir.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  return candidate.existsSync() ? candidate.path : null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  late BookingRepository repo;

  setUpAll(() async {
    await _loadFont('Messiri', [
      'assets/fonts/ElMessiri-Regular.ttf',
      'assets/fonts/ElMessiri-SemiBold.ttf',
      'assets/fonts/ElMessiri-Bold.ttf',
    ]);
    await _loadFont('Plex', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final icons = _materialIconsPath();
    if (icons != null) await _loadFont('MaterialIcons', [icons]);
  });

  Future<void> _seedBookings() async {
    final stamp = DateTime(2026, 12, 13, 18, 0).toIso8601String();
    // Upcoming: tomorrow at the barber.
    await db.insert('appointments', {
      'id': 'seed-upcoming',
      'provider_id': 'barber-nakheel',
      'service_id': 'barber-nakheel-s0',
      'day': '2026-12-15',
      'start_min': 720,
      'end_min': 765,
      'customer_name': 'محمد',
      'customer_phone': '01000000000',
      'note': 'مقاس قصير من الجناب',
      'status': 'confirmed',
      'reminder': 1,
      'created_at': stamp,
      'updated_at': stamp,
    });
    // Past: last week at the dental clinic.
    await db.insert('appointments', {
      'id': 'seed-past',
      'provider_id': 'smile-dental',
      'service_id': 'smile-dental-s1',
      'day': '2026-12-07',
      'start_min': 600,
      'end_min': 640,
      'customer_name': 'محمد',
      'customer_phone': '01000000000',
      'note': '',
      'status': 'confirmed',
      'reminder': 0,
      'created_at': stamp,
      'updated_at': stamp,
    });
    await db.insert('favorites', {
      'provider_id': 'luxor-spa',
      'created_at': stamp,
    });
  }

  setUp(() async {
    sqfliteFfiInit();
    db = await openMiadDb(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    repo = BookingRepository(db, clock: FixedClock(monday));
    await _seedBookings();
  });

  tearDown(() async => db.close());

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    // Let image codecs finish decoding, then paint the result.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester, {Widget? home}) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      home != null
          ? MaterialApp(theme: ThemeData(), home: home)
          : MiadApp(repo: repo, showSplash: false),
    );
    await settle(tester);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('01 splash', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SplashScreen(duration: Duration(minutes: 5)),
    ));
    await tester.pump(const Duration(milliseconds: 1200));
    await shot(tester, '01-splash');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('02 home', (tester) async {
    await pumpApp(tester);
    await shot(tester, '02-home');
  });

  testWidgets('03 explore', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('دوّر على خدمة أو مكان'));
    await settle(tester);
    await shot(tester, '03-explore');
  });

  testWidgets('04 provider', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(ProviderCard).first);
    await settle(tester);
    await shot(tester, '04-provider');
  });

  testWidgets('05 booking slots', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(ProviderCard).first);
    await settle(tester);
    await tester.tap(find.text('اختار الميعاد'));
    await settle(tester);
    await shot(tester, '05-booking-slots');
  });

  testWidgets('06 confirm', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(ProviderCard).first);
    await settle(tester);
    await tester.tap(find.text('اختار الميعاد'));
    await settle(tester);
    final slot = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_SlotChip');
    await tester.tap(slot.first);
    await settle(tester);
    await tester.tap(find.textContaining('متابعة'));
    await settle(tester);
    await shot(tester, '06-confirm');
  });

  testWidgets('07 bookings', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('حجوزاتي').first);
    await settle(tester);
    await shot(tester, '07-bookings');
  });

  testWidgets('08 booking detail', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('تفاصيل الحجز'));
    await settle(tester);
    await shot(tester, '08-booking-detail');
  });

  testWidgets('09 account', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('حسابي').first);
    await settle(tester);
    await shot(tester, '09-account');
  });
}
