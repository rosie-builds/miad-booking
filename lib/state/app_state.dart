import 'package:flutter/foundation.dart';

import '../data/booking_repository.dart';
import '../data/models.dart';
import '../services/clock.dart';
import '../services/reminders.dart';
import '../util/fmt.dart';

/// Everything the screens read: profile, bookings and favourites, kept in sync
/// with the SQLite repository.
class AppState extends ChangeNotifier {
  AppState(this.repo, {this.reminders});

  final BookingRepository repo;
  final ReminderService? reminders;

  Profile profile = const Profile(name: 'محمد', phone: '', email: '', notify: true);
  List<BookingView> bookings = const [];
  Set<String> favorites = {};
  bool loading = true;

  Clock get clock => repo.clock;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    profile = await repo.profile();
    bookings = await repo.bookings();
    favorites = await repo.favoriteIds();
    loading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    bookings = await repo.bookings();
    favorites = await repo.favoriteIds();
    notifyListeners();
  }

  List<BookingView> get upcoming {
    final now = clock.now();
    return bookings
        .where((b) => b.appointment.endsAt.isAfter(now))
        .toList(growable: false);
  }

  List<BookingView> get past {
    final now = clock.now();
    return bookings
        .where((b) => !b.appointment.endsAt.isAfter(now))
        .toList()
        .reversed
        .toList(growable: false);
  }

  BookingView? get nextBooking => upcoming.isEmpty ? null : upcoming.first;

  Future<Appointment> book({
    required String providerId,
    required String serviceId,
    required String day,
    required int startMin,
    required String name,
    required String phone,
    required String note,
    required bool reminder,
  }) async {
    final appointment = await repo.book(
      providerId: providerId,
      serviceId: serviceId,
      day: day,
      startMin: startMin,
      customerName: name,
      customerPhone: phone,
      note: note,
      reminder: reminder,
    );
    final provider = await repo.provider(providerId);
    final service = await repo.service(serviceId);
    if (provider != null && service != null) {
      await reminders?.schedule(appointment, provider, service);
    }
    await refresh();
    return appointment;
  }

  Future<void> cancel(Appointment appointment) async {
    await repo.cancel(appointment.id);
    await reminders?.cancel(appointment.id);
    await refresh();
  }

  Future<Appointment> reschedule({
    required Appointment appointment,
    required String day,
    required int startMin,
  }) async {
    final updated = await repo.reschedule(
      appointmentId: appointment.id,
      day: day,
      startMin: startMin,
    );
    await reminders?.cancel(appointment.id);
    final provider = await repo.provider(updated.providerId);
    final service = await repo.service(updated.serviceId);
    if (provider != null && service != null) {
      await reminders?.schedule(updated, provider, service);
    }
    await refresh();
    return updated;
  }

  Future<void> setReminder(Appointment appointment, bool enabled) async {
    await repo.setReminder(appointment.id, enabled);
    final updated = appointment.copyWith(reminder: enabled);
    if (enabled) {
      final provider = await repo.provider(appointment.providerId);
      final service = await repo.service(appointment.serviceId);
      if (provider != null && service != null) {
        await reminders?.schedule(updated, provider, service);
      }
    } else {
      await reminders?.cancel(appointment.id);
    }
    await refresh();
  }

  Future<bool> toggleFavorite(String providerId) async {
    final isFavorite = await repo.toggleFavorite(providerId);
    favorites = await repo.favoriteIds();
    notifyListeners();
    return isFavorite;
  }

  Future<void> saveProfile(Profile next) async {
    profile = next;
    await repo.saveProfile(next);
    notifyListeners();
  }

  Future<void> clearBookings() async {
    await repo.clearBookings();
    await refresh();
  }

  /// "Today's hours" line for a provider header.
  Future<String> hoursLine(Provider provider) async {
    final now = clock.now();
    final hours = await repo.hoursFor(provider.id, now.weekday);
    if (hours == null || hours.isClosed) return 'مقفول اليوم';
    final nowMin = minutesOfDay(now);
    if (nowMin < hours.openMin) {
      return 'يفتح ${timeLabel(hours.openMin)}';
    }
    if (nowMin >= hours.closeMin) return 'قفل اليوم';
    return 'مفتوح لحد ${timeLabel(hours.closeMin)}';
  }
}
