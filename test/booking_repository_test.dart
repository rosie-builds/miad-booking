import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:miad/data/booking_repository.dart';
import 'package:miad/data/db.dart';
import 'package:miad/data/models.dart';
import 'package:miad/services/clock.dart';
import 'package:miad/util/fmt.dart';

/// Monday 14 December 2026, 09:00. The barber is open Mon 10:00–22:00 with a
/// break 15:00–16:00 and a 30-minute grid, which makes every expectation below
/// readable.
final DateTime monday = DateTime(2026, 12, 14, 9, 0);

const barber = 'barber-nakheel'; // Mon 10:00-22:00, break 15:00-16:00, step 30
const barberHaircut = 'barber-nakheel-s0'; // 45 minutes, 150 EGP
const barberShave = 'barber-nakheel-s1'; // 30 minutes
const barberFull = 'barber-nakheel-s2'; // 60 minutes

void main() {
  late Database db;
  late BookingRepository repo;

  setUp(() async {
    sqfliteFfiInit();
    db = await openMiadDb(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = BookingRepository(db, clock: FixedClock(monday));
  });

  tearDown(() async {
    await db.close();
  });

  group('catalogue', () {
    test('seeds nine categories and ten providers', () async {
      expect((await repo.categories()).length, 9);
      expect((await repo.providers()).length, 10);
      expect((await repo.services(barber)).length, 4);
      final profile = await repo.profile();
      expect(profile.name, isNotEmpty);
    });

    test('search matches provider names, cities and service names', () async {
      expect((await repo.providers(query: 'حلاق')).single.id, barber);
      expect((await repo.providers(query: 'المعادي')).single.id, barber);
      expect((await repo.providers(query: 'تبييض')).single.id, 'smile-dental');
      expect(await repo.providers(query: 'حاجة مش موجودة'), isEmpty);
    });

    test('filters by category', () async {
      final clinics = await repo.providers(categoryId: 'clinic');
      expect(clinics.map((p) => p.id), containsAll(['smile-dental', 'shorouk-eye']));
    });
  });

  group('availability', () {
    test('slots sit inside opening hours and on the grid', () async {
      final slots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      expect(slots, isNotEmpty);
      expect(slots.first.startMin, 600); // 10:00
      for (final s in slots) {
        expect(s.startMin >= 600, isTrue);
        expect(s.endMin <= 1320, isTrue); // closes 22:00
        expect((s.startMin - 600) % 30, 0);
        expect(s.endMin - s.startMin, 45);
      }
      // 45-minute service on a 30-minute grid: the last start that fits is 21:00.
      expect(slots.last.startMin, 1260);
    });

    test('the daily break is never offered', () async {
      final slots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      for (final s in slots) {
        final overlapsBreak = s.startMin < 960 && s.endMin > 900;
        expect(overlapsBreak, isFalse, reason: 'slot $s overlaps 15:00-16:00');
      }
      expect(slots.any((s) => s.startMin == 900), isFalse);
      expect(slots.any((s) => s.startMin == 960), isTrue);
    });

    test('closed weekdays have no slots', () async {
      final friday = DateTime(2026, 12, 18, 9, 0); // barber closed on Friday
      expect(dayKey(friday), '2026-12-18');
      final slots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: '2026-12-18');
      expect(slots, isEmpty);
    });

    test('past days and days beyond the booking window have no slots', () async {
      expect(
        await repo.slots(
            providerId: barber, serviceId: barberHaircut, day: '2026-12-13'),
        isEmpty,
      );
      expect(
        await repo.slots(
            providerId: barber, serviceId: barberHaircut, day: '2027-03-01'),
        isEmpty,
      );
    });

    test('today only offers slots after the lead time', () async {
      final late = DateTime(2026, 12, 14, 12, 10); // 10 minutes before 12:20
      final lateRepo = BookingRepository(db, clock: FixedClock(late));
      final slots = await lateRepo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(late));
      // lead is 30 minutes, so 12:10 + 30 = 12:40; on the 30-minute grid the
      // first offer is 13:00 and 12:00/12:30 are both gone.
      expect(slots.first.startMin, 780);
      expect(slots.any((s) => s.startMin == 720), isFalse);
      expect(slots.any((s) => s.startMin == 750), isFalse);
    });

    test('slot counts follow the same rules', () async {
      final counts = await repo.slotCounts(
          providerId: barber, serviceId: barberHaircut, days: 7);
      expect(counts.keys.first, dayKey(monday));
      expect(counts[dayKey(monday)], greaterThan(0));
      expect(counts['2026-12-18'], 0); // Friday
    });

    test('next available finds the soonest slot', () async {
      final next = await repo.nextAvailable(barber, barberHaircut);
      expect(next, isNotNull);
      expect(next!.day, dayKey(monday));
      expect(next.slot.startMin, 600);
    });
  });

  group('booking', () {
    test('booking a slot removes it from availability', () async {
      final before = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      expect(before.any((s) => s.startMin == 600), isTrue);

      final appointment = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );

      expect(appointment.startMin, 600);
      expect(appointment.endMin, 645);
      expect(appointment.status, AppointmentStatus.confirmed);

      final after = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      expect(after.any((s) => s.startMin == 600), isFalse);
      // 10:30 would run into the 10:00 booking, so it is gone too.
      expect(after.any((s) => s.startMin == 630), isFalse);
      // 11:00 is still free.
      expect(after.any((s) => s.startMin == 660), isTrue);
    });

    test('double booking the same slot is refused', () async {
      await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      expect(
        () => repo.book(
          providerId: barber,
          serviceId: barberShave,
          day: dayKey(monday),
          startMin: 600,
          customerName: 'سارة',
          customerPhone: '01111111111',
        ),
        throwsA(isA<SlotTakenException>()),
      );
      expect(await repo.bookingCount(), 1);
    });

    test('an overlapping booking with a different start is refused', () async {
      await repo.book(
        providerId: barber,
        serviceId: barberFull, // 10:00-11:00
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      expect(
        () => repo.book(
          providerId: barber,
          serviceId: barberHaircut,
          day: dayKey(monday),
          startMin: 630, // 10:30-11:15 overlaps
          customerName: 'سارة',
          customerPhone: '01111111111',
        ),
        throwsA(isA<SlotTakenException>()),
      );
      // 11:00 starts exactly when the first booking ends — allowed.
      final ok = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 660,
        customerName: 'سارة',
        customerPhone: '01111111111',
      );
      expect(ok.startMin, 660);
    });

    test('two parallel bookings for one slot: exactly one wins', () async {
      final attempts = await Future.wait([
        repo
            .book(
              providerId: barber,
              serviceId: barberHaircut,
              day: dayKey(monday),
              startMin: 660,
              customerName: 'أ',
              customerPhone: '01000000001',
            )
            .then<Object>((a) => a)
            .catchError((Object e) => e),
        repo
            .book(
              providerId: barber,
              serviceId: barberHaircut,
              day: dayKey(monday),
              startMin: 660,
              customerName: 'ب',
              customerPhone: '01000000002',
            )
            .then<Object>((a) => a)
            .catchError((Object e) => e),
      ]);
      final successes = attempts.whereType<Appointment>().length;
      final failures = attempts.whereType<SlotTakenException>().length;
      expect(successes, 1);
      expect(failures, 1);
      expect(await repo.bookingCount(), 1);
    });

    test('the database itself refuses two confirmed bookings at one start', () async {
      await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      await expectLater(
        db.insert('appointments', {
          'id': 'manual-1',
          'provider_id': barber,
          'service_id': barberShave,
          'day': dayKey(monday),
          'start_min': 600,
          'end_min': 630,
          'customer_name': 'يدوي',
          'customer_phone': '0100',
          'note': '',
          'status': 'confirmed',
          'reminder': 1,
          'created_at': monday.toIso8601String(),
          'updated_at': monday.toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('refuses times outside hours, inside the break, or off the grid', () async {
      Future<void> expectRefused(int start, String reason) async {
        await expectLater(
          repo.book(
            providerId: barber,
            serviceId: barberHaircut,
            day: dayKey(monday),
            startMin: start,
            customerName: 'محمد',
            customerPhone: '01000000000',
          ),
          throwsA(isA<SlotUnavailableException>()),
          reason: reason,
        );
      }

      await expectRefused(540, 'before opening');
      await expectRefused(1290, 'ends after closing');
      await expectRefused(900, 'inside the break');
      await expectRefused(905, 'off the 30-minute grid');
      expect(await repo.bookingCount(), 0);
    });

    test('refuses a closed day, a past day and a day too far ahead', () async {
      Future<void> expectRefused(String day) async {
        await expectLater(
          repo.book(
            providerId: barber,
            serviceId: barberHaircut,
            day: day,
            startMin: 600,
            customerName: 'محمد',
            customerPhone: '01000000000',
          ),
          throwsA(isA<BookingException>()),
        );
      }

      await expectRefused('2026-12-18'); // Friday
      await expectRefused('2026-12-13'); // yesterday
      await expectRefused('2027-03-01'); // beyond 30 days
      expect(await repo.bookingCount(), 0);
    });

    test('refuses empty name or a short phone number', () async {
      await expectLater(
        repo.book(
          providerId: barber,
          serviceId: barberHaircut,
          day: dayKey(monday),
          startMin: 600,
          customerName: '  ',
          customerPhone: '01000000000',
        ),
        throwsA(isA<SlotUnavailableException>()),
      );
      await expectLater(
        repo.book(
          providerId: barber,
          serviceId: barberHaircut,
          day: dayKey(monday),
          startMin: 600,
          customerName: 'محمد',
          customerPhone: '010',
        ),
        throwsA(isA<SlotUnavailableException>()),
      );
    });
  });

  group('cancel and reschedule', () {
    test('cancelling a booking puts the slot back', () async {
      final appointment = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      var slots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      expect(slots.any((s) => s.startMin == 600), isFalse);

      await repo.cancel(appointment.id);

      slots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      expect(slots.any((s) => s.startMin == 600), isTrue);
      expect(await repo.bookingCount(), 0);
      expect(await repo.bookings(), isEmpty);
    });

    test('cancelling twice is refused', () async {
      final appointment = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      await repo.cancel(appointment.id);
      await expectLater(
        repo.cancel(appointment.id),
        throwsA(isA<AppointmentNotFoundException>()),
      );
    });

    test('rescheduling frees the old slot and holds the new one', () async {
      final appointment = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      final moved = await repo.reschedule(
        appointmentId: appointment.id,
        day: '2026-12-15',
        startMin: 660,
      );
      expect(moved.day, '2026-12-15');
      expect(moved.startMin, 660);
      expect(moved.endMin, 705);

      final mondaySlots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: dayKey(monday));
      expect(mondaySlots.any((s) => s.startMin == 600), isTrue);

      final tuesdaySlots = await repo.slots(
          providerId: barber, serviceId: barberHaircut, day: '2026-12-15');
      expect(tuesdaySlots.any((s) => s.startMin == 660), isFalse);
      expect(await repo.bookingCount(), 1);
    });

    test('rescheduling onto a taken slot is refused and changes nothing', () async {
      final mine = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 750,
        customerName: 'سارة',
        customerPhone: '01111111111',
      );
      await expectLater(
        repo.reschedule(
            appointmentId: mine.id, day: dayKey(monday), startMin: 750),
        throwsA(isA<SlotTakenException>()),
      );
      final stored = await repo.appointment(mine.id);
      expect(stored!.startMin, 600);
      expect(stored.day, dayKey(monday));
    });

    test('rescheduling keeps its own slot available to itself', () async {
      final appointment = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      final slots = await repo.slots(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        excludeAppointmentId: appointment.id,
      );
      expect(slots.any((s) => s.startMin == 600), isTrue);
    });

    test('reminder flag can be toggled', () async {
      final appointment = await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      expect(appointment.reminder, isTrue);
      await repo.setReminder(appointment.id, false);
      expect((await repo.appointment(appointment.id))!.reminder, isFalse);
    });
  });

  group('bookings list and favourites', () {
    test('lists confirmed bookings joined with provider and service', () async {
      await repo.book(
        providerId: barber,
        serviceId: barberHaircut,
        day: dayKey(monday),
        startMin: 600,
        customerName: 'محمد',
        customerPhone: '01000000000',
      );
      final list = await repo.bookings();
      expect(list, hasLength(1));
      expect(list.first.provider.name, 'حلاق النخيل');
      expect(list.first.service.name, 'حلاقة شعر');
      expect(list.first.appointment.customerName, 'محمد');
    });

    test('favourites toggle on and off', () async {
      expect(await repo.favoriteIds(), isEmpty);
      expect(await repo.toggleFavorite(barber), isTrue);
      expect((await repo.favorites()).single.id, barber);
      expect(await repo.toggleFavorite(barber), isFalse);
      expect(await repo.favorites(), isEmpty);
    });
  });
}
