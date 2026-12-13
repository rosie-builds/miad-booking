import 'package:sqflite/sqflite.dart';

/// Demo catalogue: nine categories and ten providers with real working hours.
/// Times are minutes from midnight; weekday follows [DateTime.weekday]
/// (1 = Monday … 7 = Sunday).
class _SeedProvider {
  const _SeedProvider({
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
    required this.accent,
    required this.photo,
    required this.services,
    required this.hours,
    this.slotStep = 30,
    this.leadMinutes = 60,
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
  final int accent;
  final String? photo;
  final List<List<Object>> services; // [name, minutes, price, description]
  final Map<int, List<int>> hours; // weekday -> [open, close, breakStart?, breakEnd?]
  final int slotStep;
  final int leadMinutes;
}

Map<int, List<int>> _weekdays(
  List<int> days,
  int open,
  int close, {
  int? breakStart,
  int? breakEnd,
}) {
  final map = <int, List<int>>{};
  for (var d = 1; d <= 7; d++) {
    map[d] = days.contains(d)
        ? [open, close, breakStart ?? -1, breakEnd ?? -1]
        : const [0, 0];
  }
  return map;
}

final List<_SeedProvider> _providers = [
  _SeedProvider(
    id: 'barber-nakheel',
    categoryId: 'barber',
    name: 'حلاق النخيل',
    tagline: 'حلاقة رجالي على الطلب',
    about:
        'حلاق هادي في المعادي، شغل بمقص وماكينة واحدة للفرد. بنحجز لك وقتك ومش بتستنى دور، وكل أدوات الشغل بتتعقم قبل كل عميل.',
    address: '7 شارع 9، المعادي',
    city: 'المعادي، القاهرة',
    phone: '0100 123 4567',
    rating: 4.8,
    reviews: 312,
    accent: 0xFF8A5A2B,
    photo: 'barber.jpg',
    slotStep: 30,
    leadMinutes: 30,
    hours: _weekdays([1, 2, 3, 4, 6, 7], 600, 1320,
        breakStart: 900, breakEnd: 960),
    services: [
      ['حلاقة شعر', 45, 150, 'قص وتصفيف بالمقص والماكينة، غسيل وتجفيف.'],
      ['حلاقة دقن', 30, 90, 'تحديد وتشذيب الدقن بالشفرة الساخنة.'],
      ['حلاقة شعر ودقن', 60, 200, 'الباكدج الكامل مع مساج للرأس.'],
      ['ماسك وترطيب', 25, 120, 'ماسك فحم وترطيب للبشرة.'],
    ],
  ),
  _SeedProvider(
    id: 'salon-layla',
    categoryId: 'salon',
    name: 'صالون ليلى',
    tagline: 'شعر ومكياج وتجميل',
    about:
        'صالون نسائي في مدينة نصر، فريق متخصص في القص والصبغات والبروتين ومكياج المناسبات. الشغل بيبدأ بوقت محجوز ليكي، ومفيش زحمة.',
    address: '12 شارع عباس العقاد، مدينة نصر',
    city: 'مدينة نصر، القاهرة',
    phone: '0111 456 7890',
    rating: 4.7,
    reviews: 198,
    accent: 0xFFB05C7A,
    photo: 'salon.jpg',
    hours: _weekdays([1, 2, 3, 4, 5, 6], 660, 1200,
        breakStart: 900, breakEnd: 960),
    services: [
      ['قص وتصفيف', 60, 350, 'استشارة شكل، قص، وسشوار.'],
      ['بروتين', 180, 1800, 'بروتين خالي من الفورمالين مع ضمان 3 شهور.'],
      ['مكياج سهرة', 90, 900, 'مكياج كامل مع رموش.'],
      ['مانيكير وبديكير', 45, 250, 'تنظيف وتشكيل وتلوين.'],
    ],
  ),
  _SeedProvider(
    id: 'smile-dental',
    categoryId: 'clinic',
    name: 'عيادة سمايل',
    tagline: 'أسنان تجميلي وعلاجي',
    about:
        'عيادة أسنان في مصر الجديدة، تعقيم كامل وأجهزة تصوير رقمية. الكشف بياخد وقته، والخطة والسعر بيتقالوا قبل أي شغل.',
    address: '45 شارع الحجاز، مصر الجديدة',
    city: 'مصر الجديدة، القاهرة',
    phone: '0102 555 1122',
    rating: 4.9,
    reviews: 421,
    accent: 0xFF2F7C8C,
    photo: 'dental.jpg',
    hours: _weekdays([1, 2, 3, 4, 5, 6], 540, 1020,
        breakStart: 780, breakEnd: 840),
    services: [
      ['كشف', 20, 200, 'فحص كامل وأشعة بانوراما لو محتاجة.'],
      ['تنظيف جير', 40, 600, 'تنظيف وتلميع فوق وتحت اللثة.'],
      ['حشو تجميلي', 45, 800, 'حشو كومبوزيت بلون السن.'],
      ['تبييض بالليزر', 60, 2500, 'جلسة تبييض واحدة في العيادة.'],
    ],
  ),
  _SeedProvider(
    id: 'gym-plus',
    categoryId: 'fitness',
    name: 'جيم بلس',
    tagline: 'تدريب شخصي وحصص',
    about:
        'جيم في التجمع الخامس بأجهزة جديدة ومدربين معتمدين. بتحجز حصتك مع المدرب اللي تختاره، والحصة ساعة كاملة ليك لوحدك.',
    address: '88 التسعين الشمالي، التجمع الخامس',
    city: 'التجمع الخامس، القاهرة',
    phone: '0128 700 3344',
    rating: 4.6,
    reviews: 143,
    accent: 0xFF2E6B4F,
    photo: 'gym.jpg',
    slotStep: 60,
    leadMinutes: 120,
    hours: _weekdays([1, 2, 3, 4, 5, 6, 7], 360, 1380),
    services: [
      ['تدريب شخصي', 60, 400, 'حصة فردية مع مدرب معتمد.'],
      ['تقييم لياقة', 30, 150, 'قياسات وتحليل دهون وخطة.'],
      ['حصة زومبا', 45, 100, 'حصة جماعية بحد أقصى 12 فرد.'],
    ],
  ),
  _SeedProvider(
    id: 'nour-studio',
    categoryId: 'photo',
    name: 'استوديو نور',
    tagline: 'تصوير بورتريه ومنتجات',
    about:
        'استوديو تصوير في الزمالك بإضاءة احترافية وخلفيات متعددة. الجلسة بتشمل التعديل الأساسي وتسليم الصور على لينك.',
    address: '3 شارع البرازيل، الزمالك',
    city: 'الزمالك، القاهرة',
    phone: '0106 900 7788',
    rating: 4.8,
    reviews: 87,
    accent: 0xFF5B5B70,
    photo: 'studio.jpg',
    hours: _weekdays([1, 2, 3, 4, 5, 6], 600, 1140),
    services: [
      ['جلسة بورتريه', 60, 1200, 'ساعة تصوير، 15 صورة معدلة.'],
      ['تصوير منتجات', 90, 2000, 'حتى 20 منتج بخلفية بيضاء.'],
      ['جلسة عائلية', 75, 1600, 'جلسة لخمس أفراد.'],
    ],
  ),
  _SeedProvider(
    id: 'mechanica-24',
    categoryId: 'auto',
    name: 'ميكانيكا 24',
    tagline: 'صيانة سيارات سريعة',
    about:
        'ورشة في شبرا الخيمة بميكانيكا وكهرباء. بتحجز دور، والعربية بتدخل في معادها، وبتستلم تقرير بالشغل اللي اتعمل.',
    address: '15 شارع المطار، شبرا الخيمة',
    city: 'شبرا الخيمة، القليوبية',
    phone: '0115 220 9911',
    rating: 4.5,
    reviews: 264,
    accent: 0xFF3D4C63,
    photo: 'auto.jpg',
    hours: _weekdays([1, 2, 3, 4, 6, 7], 480, 1080,
        breakStart: 780, breakEnd: 840),
    services: [
      ['تغيير زيت', 30, 350, 'زيت وفلتر، مصنعية شاملة.'],
      ['فحص كامل', 45, 250, 'فحص 20 نقطة مع تقرير.'],
      ['ترصيص وتوازن', 40, 300, 'ترصيص أربع عجلات.'],
    ],
  ),
  _SeedProvider(
    id: 'luxor-spa',
    categoryId: 'spa',
    name: 'سبا الأقصر',
    tagline: 'مساج واسترخاء',
    about:
        'سبا في الشيخ زايد، غرف هادية ومعالجين متخصصين. كل جلسة بتبدأ بمشروب دافي وسؤال عن المناطق اللي محتاجة شغل.',
    address: '6 شارع النخيل، الشيخ زايد',
    city: 'الشيخ زايد، الجيزة',
    phone: '0122 344 5566',
    rating: 4.7,
    reviews: 119,
    accent: 0xFF7A5C3E,
    photo: 'spa.jpg',
    hours: _weekdays([1, 2, 3, 4, 5, 6, 7], 720, 1320),
    services: [
      ['مساج استرخاء', 60, 900, 'مساج سويدي كامل للجسم.'],
      ['مساج بالحجارة الساخنة', 75, 1200, 'حجارة بازلتية وزيوت دافية.'],
      ['عناية بالوجه', 45, 700, 'تنظيف وترطيب وماسك.'],
    ],
  ),
  _SeedProvider(
    id: 'sound-house',
    categoryId: 'music',
    name: 'بيت الصوت',
    tagline: 'تسجيل وميكس',
    about:
        'استوديو تسجيل في المهندسين بميكسر وهيدفونز احترافية. بتحجز الساعة، والمهندس معاك طول الجلسة.',
    address: '21 شارع جامعة الدول، المهندسين',
    city: 'المهندسين، الجيزة',
    phone: '0114 665 2211',
    rating: 4.9,
    reviews: 56,
    accent: 0xFF4A3A6B,
    photo: 'music.jpg',
    slotStep: 60,
    leadMinutes: 180,
    hours: _weekdays([1, 2, 3, 4, 5, 6], 720, 1320),
    services: [
      ['تسجيل أغنية', 90, 1500, 'تسجيل صوتي كامل مع مهندس.'],
      ['ميكس وماستر', 120, 2000, 'ميكس احترافي وماستر نهائي.'],
      ['تسجيل بودكاست', 60, 800, 'حلقة واحدة بحد أقصى 3 أصوات.'],
    ],
  ),
  _SeedProvider(
    id: 'masar-center',
    categoryId: 'tutor',
    name: 'مركز المسار',
    tagline: 'دروس رياضيات وفيزياء',
    about:
        'مركز دروس في فيصل لمدارس ثانوي. حصص فردية أو مجموعات صغيرة، والمدرس بيكتب تقرير بعد كل حصة.',
    address: '9 شارع الملك فيصل، فيصل',
    city: 'فيصل، الجيزة',
    phone: '0109 887 6655',
    rating: 4.4,
    reviews: 73,
    accent: 0xFF3A6B5E,
    photo: null,
    slotStep: 60,
    leadMinutes: 120,
    hours: _weekdays([1, 2, 3, 4, 6, 7], 960, 1260),
    services: [
      ['حصة رياضيات', 60, 250, 'شرح وحل مسائل مع متابعة.'],
      ['مراجعة فيزياء', 90, 350, 'مراجعة فصل كامل وأسئلة امتحانات.'],
      ['حصة إنجليزي', 60, 220, 'قواعد ومحادثة.'],
    ],
  ),
  _SeedProvider(
    id: 'shorouk-eye',
    categoryId: 'clinic',
    name: 'عيادة نظر الشروق',
    tagline: 'كشف نظارة وقياس نظر',
    about:
        'عيادة رمد في الشروق بجهاز قياس نظر رقمي. الكشف بيشمل قياس النظر وضغط العين، والتقرير بيطلع معاك مطبوع.',
    address: '32 المحور المركزي، الشروق',
    city: 'الشروق، القاهرة',
    phone: '0127 445 8899',
    rating: 4.6,
    reviews: 38,
    accent: 0xFF35527A,
    photo: null,
    hours: _weekdays([7, 1, 2, 3, 4], 600, 1080),
    services: [
      ['كشف عيون', 25, 250, 'قياس نظر وضغط عين.'],
      ['قياس نظر للأطفال', 30, 300, 'قياس مع توسيع حدقة لو لازم.'],
    ],
  ),
];

Future<void> seedDatabase(DatabaseExecutor db) async {
  const categories = [
    ['barber', 'حلاقة وعناية', 'cut', 1],
    ['salon', 'صالون وتجميل', 'spa', 2],
    ['clinic', 'عيادات', 'medical', 3],
    ['fitness', 'رياضة ولياقة', 'fitness', 4],
    ['spa', 'سبا واسترخاء', 'leaf', 5],
    ['photo', 'تصوير', 'camera', 6],
    ['auto', 'سيارات', 'car', 7],
    ['tutor', 'تعليم ودروس', 'school', 8],
    ['music', 'صوت وموسيقى', 'music', 9],
  ];

  for (final c in categories) {
    await db.insert('categories', {
      'id': c[0],
      'name': c[1],
      'icon_key': c[2],
      'sort': c[3],
    });
  }

  for (final p in _providers) {
    await db.insert('providers', {
      'id': p.id,
      'category_id': p.categoryId,
      'name': p.name,
      'tagline': p.tagline,
      'about': p.about,
      'address': p.address,
      'city': p.city,
      'phone': p.phone,
      'rating': p.rating,
      'reviews': p.reviews,
      'photo': p.photo,
      'accent': p.accent,
      'slot_step': p.slotStep,
      'lead_minutes': p.leadMinutes,
      'max_days_ahead': 30,
    });

    for (var weekday = 1; weekday <= 7; weekday++) {
      final h = p.hours[weekday] ?? const [0, 0];
      final open = h[0];
      final close = h.length > 1 ? h[1] : 0;
      final bs = h.length > 2 && h[2] >= 0 ? h[2] : null;
      final be = h.length > 3 && h[3] >= 0 ? h[3] : null;
      await db.insert('provider_hours', {
        'provider_id': p.id,
        'weekday': weekday,
        'open_min': open,
        'close_min': close,
        'break_start': bs,
        'break_end': be,
      });
    }

    var sort = 0;
    for (final s in p.services) {
      await db.insert('services', {
        'id': '${p.id}-s$sort',
        'provider_id': p.id,
        'name': s[0],
        'duration_min': s[1],
        'price': s[2],
        'description': s[3],
        'sort': sort,
      });
      sort++;
    }
  }

  await db.insert('profile', {
    'id': 1,
    'name': 'محمد',
    'phone': '+20 100 000 0000',
    'email': '',
    'notify': 1,
  });
}
