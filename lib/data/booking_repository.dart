import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../services/clock.dart';
import '../util/fmt.dart';
import 'models.dart';

/// Base class for anything that stops a booking from being written.
class BookingException implements Exception {
  BookingException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The slot was taken between showing it and confirming it.
class SlotTakenException extends BookingException {
  SlotTakenException()
      : super('الوقت ده اتحجز قبل ما تأكد. اختار ميعاد تاني من المواعيد الفاضية.');
}

/// The requested time is outside the provider's working hours, inside a break,
/// in the past, or too close to now.
class SlotUnavailableException extends BookingException {
  SlotUnavailableException(super.message);
}

class AppointmentNotFoundException extends BookingException {
  AppointmentNotFoundException() : super('الحجز مش موجود أو اتلغى قبل كده.');
}

/// All reads and writes for providers, availability and bookings.
///
/// The availability model is the heart of the app:
///  * a provider works on a weekly schedule, with one optional daily break;
///  * a slot starts on the provider's grid (slot_step) and lasts the service
///    duration, so a 60-minute service occupies two 30-minute cells;
///  * a slot is free only if it fits inside opening hours, avoids the break,
///    does not overlap any confirmed booking, and is at least lead_minutes
///    away from now;
///  * [book] and [reschedule] re-check everything inside a single SQLite
///    transaction and refuse overlaps, so two people can never hold the same
///    provider time.
class BookingRepository {
  BookingRepository(this.db, {this.clock = const Clock()});

  final Database db;
  final Clock clock;

  // ---------------------------------------------------------------- catalogue

  Future<List<Category>> categories() async {
    final rows = await db.query('categories', orderBy: 'sort');
    return rows.map(Category.fromMap).toList();
  }

  Future<Category?> category(String id) async {
    final rows =
        await db.query('categories', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Category.fromMap(rows.first);
  }

  Future<List<Provider>> providers({String? categoryId, String? query}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    final q = (query ?? '').trim();
    if (q.isNotEmpty) {
      where.add(
          '(name LIKE ? OR tagline LIKE ? OR city LIKE ? OR about LIKE ? OR id IN (SELECT provider_id FROM services WHERE name LIKE ?))');
      final like = '%$q%';
      args.addAll([like, like, like, like, like]);
    }
    final rows = await db.query(
      'providers',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'rating DESC, reviews DESC',
    );
    return rows.map(Provider.fromMap).toList();
  }

  Future<Provider?> provider(String id) async {
    final rows =
        await db.query('providers', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Provider.fromMap(rows.first);
  }

  Future<List<Service>> services(String providerId) async {
    final rows = await db.query('services',
        where: 'provider_id = ?', whereArgs: [providerId], orderBy: 'sort');
    return rows.map(Service.fromMap).toList();
  }

  Future<Service?> service(String id) async {
    final rows =
        await db.query('services', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Service.fromMap(rows.first);
  }

  Future<List<ProviderHours>> weeklyHours(String providerId) async {
    final rows = await db.query('provider_hours',
        where: 'provider_id = ?', whereArgs: [providerId], orderBy: 'weekday');
    return rows.map(ProviderHours.fromMap).toList();
  }

  Future<ProviderHours?> hoursFor(String providerId, int weekday) async {
    final rows = await db.query('provider_hours',
        where: 'provider_id = ? AND weekday = ?',
        whereArgs: [providerId, weekday],
        limit: 1);
    return rows.isEmpty ? null : ProviderHours.fromMap(rows.first);
  }

  // ------------------------------------------------------------- availability

  /// Every start time on [day] where [serviceId] can actually be booked.
  ///
  /// [excludeAppointmentId] lets a reschedule see the slot it currently holds.
  Future<List<Slot>> slots({
    required String providerId,
    required String serviceId,
    required String day,
    String? excludeAppointmentId,
  }) async {
    final provider = await this.provider(providerId);
    final service = await this.service(serviceId);
    if (provider == null || service == null) return const [];

    final date = parseDay(day);
    final now = clock.now();
    final today = dateOnly(now);
    final target = dateOnly(date);
    if (target.isBefore(today)) return const [];
    if (target.difference(today).inDays > provider.maxDaysAhead) return const [];

    final hours = await hoursFor(providerId, date.weekday);
    if (hours == null || hours.isClosed) return const [];

    final rows = await db.query(
      'appointments',
      columns: ['id', 'start_min', 'end_min'],
      where: 'provider_id = ? AND day = ? AND status = ?',
      whereArgs: [providerId, day, AppointmentStatus.confirmed],
    );

    final busy = <List<int>>[];
    for (final r in rows) {
      if (r['id'] == excludeAppointmentId) continue;
      busy.add([r['start_min'] as int, r['end_min'] as int]);
    }

    final earliest = target == today
        ? minutesOfDay(now) + provider.leadMinutes
        : -1;

    final result = <Slot>[];
    final duration = service.durationMin;
    for (var start = hours.openMin;
        start + duration <= hours.closeMin;
        start += provider.slotStep) {
      final end = start + duration;
      if (start < earliest) continue;
      if (hours.breakStart != null &&
          hours.breakEnd != null &&
          start < hours.breakEnd! &&
          end > hours.breakStart!) {
        continue;
      }
      var clash = false;
      for (final b in busy) {
        if (b[0] < end && b[1] > start) {
          clash = true;
          break;
        }
      }
      if (clash) continue;
      result.add(Slot(start, end));
    }
    return result;
  }

  /// Free-slot count per day, used by the calendar strip.
  Future<Map<String, int>> slotCounts({
    required String providerId,
    required String serviceId,
    required int days,
  }) async {
    final now = clock.now();
    final counts = <String, int>{};
    for (var i = 0; i < days; i++) {
      final day = dateOnly(now).add(Duration(days: i));
      final key = dayKey(day);
      final daySlots = await slots(
        providerId: providerId,
        serviceId: serviceId,
        day: key,
      );
      counts[key] = daySlots.length;
    }
    return counts;
  }

  /// The soonest bookable slot for a service, or null if nothing is free in
  /// the provider's booking window.
  Future<SlotOnDay?> nextAvailable(String providerId, String serviceId) async {
    final provider = await this.provider(providerId);
    if (provider == null) return null;
    final now = clock.now();
    for (var i = 0; i <= provider.maxDaysAhead; i++) {
      final day = dateOnly(now).add(Duration(days: i));
      final key = dayKey(day);
      final daySlots = await slots(
        providerId: providerId,
        serviceId: serviceId,
        day: key,
      );
      if (daySlots.isNotEmpty) return SlotOnDay(day: key, slot: daySlots.first);
    }
    return null;
  }

  // ----------------------------------------------------------------- bookings

  Future<Appointment> book({
    required String providerId,
    required String serviceId,
    required String day,
    required int startMin,
    required String customerName,
    required String customerPhone,
    String note = '',
    bool reminder = true,
  }) async {
    final provider = await this.provider(providerId);
    final service = await this.service(serviceId);
    if (provider == null || service == null || service.providerId != providerId) {
      throw SlotUnavailableException('الخدمة مش متاحة مع المكان ده.');
    }
    if (customerName.trim().isEmpty) {
      throw SlotUnavailableException('اكتب اسمك عشان الحجز يتم.');
    }
    if (customerPhone.trim().length < 8) {
      throw SlotUnavailableException('رقم الموبايل مش مظبوط.');
    }

    final end = startMin + service.durationMin;
    final now = clock.now();
    final timestamp = now.toIso8601String();
    final appointment = Appointment(
      id: _newId(),
      providerId: providerId,
      serviceId: serviceId,
      day: day,
      startMin: startMin,
      endMin: end,
      customerName: customerName.trim(),
      customerPhone: customerPhone.trim(),
      note: note.trim(),
      status: AppointmentStatus.confirmed,
      reminder: reminder,
      createdAt: timestamp,
      updatedAt: timestamp,
    );

    try {
      await db.transaction((txn) async {
        await _assertBookable(
          txn,
          provider: provider,
          service: service,
          day: day,
          startMin: startMin,
          endMin: end,
        );
        await txn.insert('appointments', appointment.toMap(),
            conflictAlgorithm: ConflictAlgorithm.abort);
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw SlotTakenException();
      rethrow;
    }
    return appointment;
  }

  /// Moves a booking to a new day/start, keeping its duration and details.
  Future<Appointment> reschedule({
    required String appointmentId,
    required String day,
    required int startMin,
  }) async {
    final current = await appointment(appointmentId);
    if (current == null || current.isCancelled) {
      throw AppointmentNotFoundException();
    }
    final provider = await this.provider(current.providerId);
    final service = await this.service(current.serviceId);
    if (provider == null || service == null) {
      throw AppointmentNotFoundException();
    }
    final end = startMin + service.durationMin;
    final updated = current.copyWith(
      day: day,
      startMin: startMin,
      endMin: end,
      updatedAt: clock.now().toIso8601String(),
    );

    try {
      await db.transaction((txn) async {
        await _assertBookable(
          txn,
          provider: provider,
          service: service,
          day: day,
          startMin: startMin,
          endMin: end,
          excludeAppointmentId: appointmentId,
        );
        final count = await txn.update(
          'appointments',
          {
            'day': day,
            'start_min': startMin,
            'end_min': end,
            'updated_at': updated.updatedAt,
          },
          where: 'id = ?',
          whereArgs: [appointmentId],
        );
        if (count != 1) throw AppointmentNotFoundException();
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw SlotTakenException();
      rethrow;
    }
    return updated;
  }

  Future<void> cancel(String appointmentId) async {
    final count = await db.update(
      'appointments',
      {
        'status': AppointmentStatus.cancelled,
        'updated_at': clock.now().toIso8601String(),
      },
      where: 'id = ? AND status = ?',
      whereArgs: [appointmentId, AppointmentStatus.confirmed],
    );
    if (count != 1) throw AppointmentNotFoundException();
  }

  Future<void> setReminder(String appointmentId, bool enabled) async {
    await db.update(
      'appointments',
      {'reminder': enabled ? 1 : 0, 'updated_at': clock.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [appointmentId],
    );
  }

  Future<Appointment?> appointment(String id) async {
    final rows = await db
        .query('appointments', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Appointment.fromMap(rows.first);
  }

  /// Confirmed bookings joined with provider and service, soonest first.
  Future<List<BookingView>> bookings() async {
    final rows = await db.rawQuery('''
      SELECT a.id AS a_id, a.provider_id AS a_provider, a.service_id AS a_service,
             a.day AS a_day, a.start_min AS a_start, a.end_min AS a_end,
             a.customer_name AS a_name, a.customer_phone AS a_phone,
             a.note AS a_note, a.status AS a_status, a.reminder AS a_reminder,
             a.created_at AS a_created, a.updated_at AS a_updated,
             p.id AS p_id, p.category_id AS p_category, p.name AS p_name,
             p.tagline AS p_tagline, p.about AS p_about, p.address AS p_address,
             p.city AS p_city, p.phone AS p_phone, p.rating AS p_rating,
             p.reviews AS p_reviews, p.photo AS p_photo, p.accent AS p_accent,
             p.slot_step AS p_step, p.lead_minutes AS p_lead,
             p.max_days_ahead AS p_maxdays,
             s.id AS s_id, s.provider_id AS s_provider, s.name AS s_name,
             s.duration_min AS s_duration, s.price AS s_price,
             s.description AS s_desc, s.sort AS s_sort
      FROM appointments a
      JOIN providers p ON p.id = a.provider_id
      JOIN services s ON s.id = a.service_id
      WHERE a.status = 'confirmed'
      ORDER BY a.day ASC, a.start_min ASC
    ''');

    return rows.map((r) {
      final appointment = Appointment.fromMap({
        'id': r['a_id'],
        'provider_id': r['a_provider'],
        'service_id': r['a_service'],
        'day': r['a_day'],
        'start_min': r['a_start'],
        'end_min': r['a_end'],
        'customer_name': r['a_name'],
        'customer_phone': r['a_phone'],
        'note': r['a_note'],
        'status': r['a_status'],
        'reminder': r['a_reminder'],
        'created_at': r['a_created'],
        'updated_at': r['a_updated'],
      });
      final provider = Provider.fromMap({
        'id': r['p_id'],
        'category_id': r['p_category'],
        'name': r['p_name'],
        'tagline': r['p_tagline'],
        'about': r['p_about'],
        'address': r['p_address'],
        'city': r['p_city'],
        'phone': r['p_phone'],
        'rating': r['p_rating'],
        'reviews': r['p_reviews'],
        'photo': r['p_photo'],
        'accent': r['p_accent'],
        'slot_step': r['p_step'],
        'lead_minutes': r['p_lead'],
        'max_days_ahead': r['p_maxdays'],
      });
      final service = Service.fromMap({
        'id': r['s_id'],
        'provider_id': r['s_provider'],
        'name': r['s_name'],
        'duration_min': r['s_duration'],
        'price': r['s_price'],
        'description': r['s_desc'],
        'sort': r['s_sort'],
      });
      return BookingView(
        appointment: appointment,
        provider: provider,
        service: service,
      );
    }).toList();
  }

  Future<int> bookingCount() async {
    final rows = await db.rawQuery(
        "SELECT COUNT(*) AS c FROM appointments WHERE status = 'confirmed'");
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<void> clearBookings() async {
    await db.delete('appointments');
  }

  // ---------------------------------------------------------------- favorites

  Future<Set<String>> favoriteIds() async {
    final rows = await db.query('favorites', columns: ['provider_id']);
    return rows.map((r) => r['provider_id'] as String).toSet();
  }

  Future<bool> toggleFavorite(String providerId) async {
    final existing = await db.query('favorites',
        where: 'provider_id = ?', whereArgs: [providerId], limit: 1);
    if (existing.isEmpty) {
      await db.insert('favorites', {
        'provider_id': providerId,
        'created_at': clock.now().toIso8601String(),
      });
      return true;
    }
    await db.delete('favorites', where: 'provider_id = ?', whereArgs: [providerId]);
    return false;
  }

  Future<List<Provider>> favorites() async {
    final rows = await db.rawQuery('''
      SELECT p.* FROM providers p
      JOIN favorites f ON f.provider_id = p.id
      ORDER BY f.created_at DESC
    ''');
    return rows.map(Provider.fromMap).toList();
  }

  // ------------------------------------------------------------------ profile

  Future<Profile> profile() async {
    final rows = await db.query('profile', limit: 1);
    if (rows.isEmpty) {
      return const Profile(name: 'ضيف', phone: '', email: '', notify: true);
    }
    final r = rows.first;
    return Profile(
      name: r['name'] as String,
      phone: r['phone'] as String,
      email: r['email'] as String,
      notify: (r['notify'] as int? ?? 1) == 1,
    );
  }

  Future<void> saveProfile(Profile profile) async {
    await db.update(
      'profile',
      {
        'name': profile.name,
        'phone': profile.phone,
        'email': profile.email,
        'notify': profile.notify ? 1 : 0,
      },
      where: 'id = 1',
    );
  }

  // ------------------------------------------------------------------ helpers

  /// Throws a [BookingException] unless [startMin]..[endMin] can be booked.
  /// Runs inside the caller's transaction so the check and the write are one
  /// atomic step.
  Future<void> _assertBookable(
    DatabaseExecutor txn, {
    required Provider provider,
    required Service service,
    required String day,
    required int startMin,
    required int endMin,
    String? excludeAppointmentId,
  }) async {
    final now = clock.now();
    final date = parseDay(day);
    final today = dateOnly(now);
    final target = dateOnly(date);

    if (target.isBefore(today)) {
      throw SlotUnavailableException('اليوم ده عدى، اختار يوم تاني.');
    }
    if (target.difference(today).inDays > provider.maxDaysAhead) {
      throw SlotUnavailableException(
          'الحجز متاح لحد ${provider.maxDaysAhead} يوم قدام بس.');
    }

    final hoursRows = await txn.query('provider_hours',
        where: 'provider_id = ? AND weekday = ?',
        whereArgs: [provider.id, date.weekday],
        limit: 1);
    if (hoursRows.isEmpty) {
      throw SlotUnavailableException('المكان مقفول اليوم ده.');
    }
    final hours = ProviderHours.fromMap(hoursRows.first);
    if (hours.isClosed) {
      throw SlotUnavailableException('المكان مقفول اليوم ده.');
    }
    if (startMin < hours.openMin || endMin > hours.closeMin) {
      throw SlotUnavailableException('الوقت ده بره مواعيد العمل.');
    }
    if ((startMin - hours.openMin) % provider.slotStep != 0) {
      throw SlotUnavailableException('الوقت ده مش من ضمن المواعيد المتاحة.');
    }
    if (hours.breakStart != null &&
        hours.breakEnd != null &&
        startMin < hours.breakEnd! &&
        endMin > hours.breakStart!) {
      throw SlotUnavailableException('الوقت ده واقع في فترة الراحة.');
    }
    if (target == today && startMin < minutesOfDay(now) + provider.leadMinutes) {
      throw SlotUnavailableException(
          'الميعاد ده قريب أوي. لازم تحجز قبلها ${provider.leadMinutes} دقيقة على الأقل.');
    }

    final clash = await txn.query(
      'appointments',
      columns: ['id'],
      where:
          'provider_id = ? AND day = ? AND status = ? AND start_min < ? AND end_min > ? AND id != ?',
      whereArgs: [
        provider.id,
        day,
        AppointmentStatus.confirmed,
        endMin,
        startMin,
        excludeAppointmentId ?? '',
      ],
      limit: 1,
    );
    if (clash.isNotEmpty) throw SlotTakenException();
  }

  static final Random _random = Random();

  static String _newId() {
    final now = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(1 << 32).toRadixString(36);
    return 'ap-$now-$salt';
  }
}

/// A bookable time on a specific day.
class SlotOnDay {
  const SlotOnDay({required this.day, required this.slot});

  final String day;
  final Slot slot;

  DateTime get startsAt {
    final d = DateTime.parse(day);
    return DateTime(d.year, d.month, d.day, slot.startMin ~/ 60, slot.startMin % 60);
  }
}
