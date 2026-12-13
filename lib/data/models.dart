class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.sort,
  });

  final String id;
  final String name;
  final String iconKey;
  final int sort;

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as String,
        name: m['name'] as String,
        iconKey: m['icon_key'] as String,
        sort: m['sort'] as int,
      );
}

class Provider {
  const Provider({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.tagline,
    required this.about,
    required this.address,
    required this.city,
    required this.phone,
    required this.rating,
    required this.reviews,
    required this.photo,
    required this.accent,
    required this.slotStep,
    required this.leadMinutes,
    required this.maxDaysAhead,
  });

  final String id;
  final String categoryId;
  final String name;
  final String tagline;
  final String about;
  final String address;
  final String city;
  final String phone;
  final double rating;
  final int reviews;

  /// Asset file name (e.g. `barber.jpg`) or null for the gradient placeholder.
  final String? photo;
  final int accent;
  final int slotStep;
  final int leadMinutes;
  final int maxDaysAhead;

  String get asset => photo == null ? '' : 'assets/img/$photo';

  factory Provider.fromMap(Map<String, Object?> m) => Provider(
        id: m['id'] as String,
        categoryId: m['category_id'] as String,
        name: m['name'] as String,
        tagline: m['tagline'] as String,
        about: m['about'] as String,
        address: m['address'] as String,
        city: m['city'] as String,
        phone: m['phone'] as String,
        rating: (m['rating'] as num).toDouble(),
        reviews: m['reviews'] as int,
        photo: m['photo'] as String?,
        accent: m['accent'] as int,
        slotStep: m['slot_step'] as int,
        leadMinutes: m['lead_minutes'] as int,
        maxDaysAhead: m['max_days_ahead'] as int,
      );
}

/// Working hours for one weekday (1 = Monday … 7 = Sunday).
class ProviderHours {
  const ProviderHours({
    required this.providerId,
    required this.weekday,
    required this.openMin,
    required this.closeMin,
    this.breakStart,
    this.breakEnd,
  });

  final String providerId;
  final int weekday;
  final int openMin;
  final int closeMin;
  final int? breakStart;
  final int? breakEnd;

  bool get isClosed => openMin == closeMin;

  factory ProviderHours.fromMap(Map<String, Object?> m) => ProviderHours(
        providerId: m['provider_id'] as String,
        weekday: m['weekday'] as int,
        openMin: m['open_min'] as int,
        closeMin: m['close_min'] as int,
        breakStart: m['break_start'] as int?,
        breakEnd: m['break_end'] as int?,
      );
}

class Service {
  const Service({
    required this.id,
    required this.providerId,
    required this.name,
    required this.durationMin,
    required this.price,
    required this.description,
    required this.sort,
  });

  final String id;
  final String providerId;
  final String name;
  final int durationMin;
  final int price;
  final String description;
  final int sort;

  factory Service.fromMap(Map<String, Object?> m) => Service(
        id: m['id'] as String,
        providerId: m['provider_id'] as String,
        name: m['name'] as String,
        durationMin: m['duration_min'] as int,
        price: m['price'] as int,
        description: m['description'] as String,
        sort: m['sort'] as int,
      );
}

class Slot {
  const Slot(this.startMin, this.endMin);

  final int startMin;
  final int endMin;

  @override
  bool operator ==(Object other) =>
      other is Slot && other.startMin == startMin && other.endMin == endMin;

  @override
  int get hashCode => Object.hash(startMin, endMin);

  @override
  String toString() => 'Slot($startMin-$endMin)';
}

class AppointmentStatus {
  static const confirmed = 'confirmed';
  static const cancelled = 'cancelled';
}

class Appointment {
  const Appointment({
    required this.id,
    required this.providerId,
    required this.serviceId,
    required this.day,
    required this.startMin,
    required this.endMin,
    required this.customerName,
    required this.customerPhone,
    required this.note,
    required this.status,
    required this.reminder,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String providerId;
  final String serviceId;
  final String day;
  final int startMin;
  final int endMin;
  final String customerName;
  final String customerPhone;
  final String note;
  final String status;
  final bool reminder;
  final String createdAt;
  final String updatedAt;

  bool get isCancelled => status == AppointmentStatus.cancelled;

  DateTime get startsAt {
    final d = DateTime.parse(day);
    return DateTime(d.year, d.month, d.day, startMin ~/ 60, startMin % 60);
  }

  DateTime get endsAt {
    final d = DateTime.parse(day);
    return DateTime(d.year, d.month, d.day, endMin ~/ 60, endMin % 60);
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'provider_id': providerId,
        'service_id': serviceId,
        'day': day,
        'start_min': startMin,
        'end_min': endMin,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'note': note,
        'status': status,
        'reminder': reminder ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  factory Appointment.fromMap(Map<String, Object?> m) => Appointment(
        id: m['id'] as String,
        providerId: m['provider_id'] as String,
        serviceId: m['service_id'] as String,
        day: m['day'] as String,
        startMin: m['start_min'] as int,
        endMin: m['end_min'] as int,
        customerName: m['customer_name'] as String,
        customerPhone: m['customer_phone'] as String,
        note: (m['note'] as String?) ?? '',
        status: m['status'] as String,
        reminder: (m['reminder'] as int? ?? 1) == 1,
        createdAt: m['created_at'] as String,
        updatedAt: m['updated_at'] as String,
      );

  Appointment copyWith({
    String? day,
    int? startMin,
    int? endMin,
    String? status,
    bool? reminder,
    String? note,
    String? customerName,
    String? customerPhone,
    String? updatedAt,
  }) =>
      Appointment(
        id: id,
        providerId: providerId,
        serviceId: serviceId,
        day: day ?? this.day,
        startMin: startMin ?? this.startMin,
        endMin: endMin ?? this.endMin,
        customerName: customerName ?? this.customerName,
        customerPhone: customerPhone ?? this.customerPhone,
        note: note ?? this.note,
        status: status ?? this.status,
        reminder: reminder ?? this.reminder,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// A booking joined with its provider and service, for list rendering.
class BookingView {
  const BookingView({
    required this.appointment,
    required this.provider,
    required this.service,
  });

  final Appointment appointment;
  final Provider provider;
  final Service service;
}

class Profile {
  const Profile({
    required this.name,
    required this.phone,
    required this.email,
    required this.notify,
  });

  final String name;
  final String phone;
  final String email;
  final bool notify;

  Profile copyWith({String? name, String? phone, String? email, bool? notify}) =>
      Profile(
        name: name ?? this.name,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        notify: notify ?? this.notify,
      );
}
