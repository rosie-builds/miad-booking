import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:miad/app.dart';
import 'package:miad/data/booking_repository.dart';
import 'package:miad/data/db.dart';
import 'package:miad/data/models.dart';
import 'package:miad/services/clock.dart';
import 'package:miad/util/fmt.dart';

/// Drives the real UI: pick a provider, pick a free slot, confirm, then check
/// the booking landed and the slot is gone from the calendar.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database db;
  late BookingRepository repo;
  final now = DateTime(2026, 12, 14, 10, 0); // Monday, barber opens 10:00

  setUp(() async {
    sqfliteFfiInit();
    db = await openMiadDb(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    repo = BookingRepository(db, clock: FixedClock(now));
  });

  tearDown(() async => db.close());

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MiadApp(repo: repo, showSplash: false));
    await tester.pumpAndSettle();
  }

  testWidgets('booking through the UI hides the slot and shows the booking',
      (tester) async {
    await pump(tester);

    // Providers are ordered by rating, so scroll to the barber explicitly.
    final barberCard = find.text('حلاق النخيل');
    await tester.scrollUntilVisible(barberCard, 250,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(barberCard);
    await tester.pumpAndSettle();

    await tester.tap(find.text('اختار الميعاد'));
    await tester.pumpAndSettle();

    // First free slot for the barber today (10:00 + 30 min lead = 10:30).
    expect(find.text(timeLabel(630)), findsOneWidget);
    await tester.tap(find.text(timeLabel(630)));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('متابعة'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'تأكيد الحجز'));
    await tester.pumpAndSettle();

    // Success screen.
    expect(find.text('تم الحجز'), findsOneWidget);

    final bookings = await repo.bookings();
    expect(bookings, hasLength(1));
    expect(bookings.first.appointment.startMin, 630);
    expect(bookings.first.appointment.day, dayKey(now));

    final slots = await repo.slots(
      providerId: bookings.first.provider.id,
      serviceId: bookings.first.service.id,
      day: dayKey(now),
    );
    expect(slots.any((s) => s.startMin == 630), isFalse);
  });

  testWidgets('cancelling from the booking screen frees the slot again',
      (tester) async {
    final appointment = await repo.book(
      providerId: 'barber-nakheel',
      serviceId: 'barber-nakheel-s0',
      day: dayKey(now),
      startMin: 660,
      customerName: 'محمد',
      customerPhone: '01000000000',
    );

    await pump(tester);
    await tester.tap(find.text('تفاصيل الحجز'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('إلغاء الحجز'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء الحجز'));
    await tester.pumpAndSettle();
    // The confirmation dialog repeats the same label.
    await tester.tap(find.text('إلغاء الحجز').last);
    await tester.pumpAndSettle();

    final stored = await repo.appointment(appointment.id);
    expect(stored!.status, AppointmentStatus.cancelled);
    final slots = await repo.slots(
      providerId: 'barber-nakheel',
      serviceId: 'barber-nakheel-s0',
      day: dayKey(now),
    );
    expect(slots.any((s) => s.startMin == 660), isTrue);
  });
}
