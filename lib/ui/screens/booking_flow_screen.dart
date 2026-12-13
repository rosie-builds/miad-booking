import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/booking_repository.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import '../widgets/common.dart';
import 'bookings_screen.dart';

const List<String> _shortWeekdays = [
  '',
  'اثن',
  'ثلا',
  'أرب',
  'خمي',
  'جمع',
  'سبت',
  'أحد',
];

/// Calendar + slots + details, in one screen.
///
/// In reschedule mode ([rescheduleOf] set) the service is fixed and confirming
/// moves the existing booking instead of creating a new one.
class BookingFlowScreen extends StatefulWidget {
  const BookingFlowScreen({
    super.key,
    required this.provider,
    required this.service,
    this.rescheduleOf,
  });

  final Provider provider;
  final Service service;
  final BookingView? rescheduleOf;

  bool get isReschedule => rescheduleOf != null;

  @override
  State<BookingFlowScreen> createState() => _BookingFlowScreenState();
}

class _BookingFlowScreenState extends State<BookingFlowScreen> {
  Map<String, int> _counts = const {};
  List<Slot> _slots = const [];
  String? _day;
  Slot? _selected;
  bool _loadingDays = true;
  bool _loadingSlots = false;

  @override
  void initState() {
    super.initState();
    _loadDays();
  }

  Future<void> _loadDays() async {
    final app = context.read<AppState>();
    final counts = await app.repo.slotCounts(
      providerId: widget.provider.id,
      serviceId: widget.service.id,
      days: 30,
    );
    if (widget.isReschedule) {
      // Keep the booking's own day visible even if it is the current one.
      final own = widget.rescheduleOf!.appointment.day;
      counts.putIfAbsent(own, () => 0);
    }
    final firstFree = counts.entries.where((e) => e.value > 0).toList();
    final initial = firstFree.isNotEmpty ? firstFree.first.key : null;
    if (!mounted) return;
    setState(() {
      _counts = counts;
      _day = initial;
      _loadingDays = false;
    });
    if (initial != null) await _loadSlots(initial);
  }

  Future<void> _loadSlots(String day) async {
    setState(() {
      _loadingSlots = true;
      _slots = const [];
      _selected = null;
    });
    final app = context.read<AppState>();
    final slots = await app.repo.slots(
      providerId: widget.provider.id,
      serviceId: widget.service.id,
      day: day,
      excludeAppointmentId: widget.rescheduleOf?.appointment.id,
    );
    if (!mounted) return;
    setState(() {
      _slots = slots;
      _loadingSlots = false;
    });
  }

  void _pickDay(String day) {
    setState(() => _day = day);
    _loadSlots(day);
  }

  Future<void> _continue() async {
    final day = _day;
    final slot = _selected;
    if (day == null || slot == null) return;
    final booked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingConfirmScreen(
          provider: widget.provider,
          service: widget.service,
          day: day,
          slot: slot,
          rescheduleOf: widget.rescheduleOf,
        ),
      ),
    );
    if (!mounted) return;
    if (booked == true) {
      Navigator.of(context).pop(true);
      return;
    }
    // A slot may have been taken while the confirm sheet was open.
    await _loadDays();
  }

  @override
  Widget build(BuildContext context) {
    final now = context.read<AppState>().clock.now();
    final days = _counts.keys.toList()..sort();
    final groups = <String, List<Slot>>{
      'صباحًا': _slots.where((s) => s.startMin < 720).toList(),
      'بعد الظهر': _slots.where((s) => s.startMin >= 720 && s.startMin < 1020).toList(),
      'مساءً': _slots.where((s) => s.startMin >= 1020).toList(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isReschedule ? 'تأجيل الحجز' : 'اختار الميعاد',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          PaperCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ProviderPhoto(
                    provider: widget.provider, width: 54, height: 54, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.service.name,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.provider.name} · ${durationLabel(widget.service.durationMin)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PriceTag(price: widget.service.price, size: 17),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'اختار اليوم'),
          if (_loadingDays)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            )
          else
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: days.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final key = days[i];
                  final date = parseDay(key);
                  final free = _counts[key] ?? 0;
                  final selected = key == _day;
                  return _DayTile(
                    date: date,
                    free: free,
                    selected: selected,
                    isToday: dateOnly(date) == dateOnly(now),
                    onTap: free == 0 ? null : () => _pickDay(key),
                  );
                },
              ),
            ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'المواعيد المتاحة'),
          if (_loadingSlots)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            )
          else if (_slots.isEmpty)
            PaperCard(
              color: AppColors.paper,
              child: Row(
                children: [
                  const Icon(Icons.event_busy_outlined,
                      color: AppColors.ink3, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _day == null
                          ? 'مفيش مواعيد فاضية في الفترة الجاية. جرّب مكان تاني أو خدمة أقصر.'
                          : 'اليوم ده مفيش فيه مواعيد فاضية. اختار يوم تاني.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final entry in groups.entries)
              if (entry.value.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    entry.key,
                    style: const TextStyle(
                      fontFamily: 'Plex',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink3,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in entry.value)
                      _SlotChip(
                        label: timeLabel(slot.startMin),
                        selected: slot == _selected,
                        onTap: () => setState(() => _selected = slot),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
          const SizedBox(height: 8),
          Text(
            'المواعيد اللي بتشوفها هي الفاضية فعلاً — أي ميعاد بيتحجز بيختفي على طول.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: ElevatedButton(
            onPressed: _selected == null ? null : _continue,
            child: Text(
              _selected == null
                  ? 'اختار ميعاد'
                  : 'متابعة · ${timeLabel(_selected!.startMin)}',
            ),
          ),
        ),
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.date,
    required this.free,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final int free;
  final bool selected;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final bg = selected
        ? AppColors.primary
        : disabled
            ? AppColors.paper
            : Colors.white;
    final fg = selected
        ? Colors.white
        : disabled
            ? AppColors.ink3
            : AppColors.ink;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isToday ? 'اليوم' : _shortWeekdays[date.weekday],
              style: TextStyle(
                fontFamily: 'Plex',
                fontSize: 11,
                color: selected ? Colors.white70 : AppColors.ink3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: TextStyle(
                fontFamily: 'Messiri',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: free == 0
                    ? Colors.transparent
                    : selected
                        ? AppColors.accent
                        : AppColors.mint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Plex',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

/// Step 2: review the slot, add name/phone/note, confirm.
class BookingConfirmScreen extends StatefulWidget {
  const BookingConfirmScreen({
    super.key,
    required this.provider,
    required this.service,
    required this.day,
    required this.slot,
    this.rescheduleOf,
  });

  final Provider provider;
  final Service service;
  final String day;
  final Slot slot;
  final BookingView? rescheduleOf;

  @override
  State<BookingConfirmScreen> createState() => _BookingConfirmScreenState();
}

class _BookingConfirmScreenState extends State<BookingConfirmScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final TextEditingController _note = TextEditingController();
  bool _reminder = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    _name = TextEditingController(text: app.profile.name);
    _phone = TextEditingController(text: app.profile.phone);
    _reminder = widget.rescheduleOf?.appointment.reminder ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final app = context.read<AppState>();
    try {
      if (widget.rescheduleOf != null) {
        await app.reschedule(
          appointment: widget.rescheduleOf!.appointment,
          day: widget.day,
          startMin: widget.slot.startMin,
        );
        if (!mounted) return;
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اتأجل الحجز للميعاد الجديد.')),
        );
        return;
      }
      final appointment = await app.book(
        providerId: widget.provider.id,
        serviceId: widget.service.id,
        day: widget.day,
        startMin: widget.slot.startMin,
        name: _name.text,
        phone: _phone.text,
        note: _note.text,
        reminder: _reminder,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(
            provider: widget.provider,
            service: widget.service,
            appointment: appointment,
          ),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on BookingException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      Navigator.of(context).pop(false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('حصلت مشكلة: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = parseDay(widget.day);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.rescheduleOf != null ? 'تأكيد التأجيل' : 'تأكيد الحجز',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          children: [
            PaperCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      ProviderPhoto(
                          provider: widget.provider,
                          width: 56,
                          height: 56,
                          radius: 14),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.provider.name,
                                style: Theme.of(context).textTheme.titleLarge),
                            Text(widget.provider.city,
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 26),
                  InfoRow(
                    icon: Icons.design_services_outlined,
                    label: 'الخدمة',
                    value: widget.service.name,
                  ),
                  InfoRow(
                    icon: Icons.event_outlined,
                    label: 'اليوم',
                    value: fullDate(date),
                  ),
                  InfoRow(
                    icon: Icons.schedule_rounded,
                    label: 'الميعاد',
                    value: timeRange(widget.slot.startMin, widget.slot.endMin),
                  ),
                  InfoRow(
                    icon: Icons.timelapse_rounded,
                    label: 'المدة',
                    value: durationLabel(widget.service.durationMin),
                  ),
                  const Divider(height: 26),
                  Row(
                    children: [
                      const Text('الإجمالي',
                          style: TextStyle(
                              fontFamily: 'Plex',
                              fontSize: 13,
                              color: AppColors.ink2)),
                      const Spacer(),
                      PriceTag(price: widget.service.price, size: 22),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'بياناتك'),
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'الاسم',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'اكتب اسمك' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              // Phone numbers stay left-to-right inside the RTL form.
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                labelText: 'رقم الموبايل',
                prefixIcon: Icon(Icons.phone_outlined, size: 20),
              ),
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'رقم الموبايل مش مظبوط'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'ملاحظة للمكان (اختياري)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            PaperCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _reminder,
                activeThumbColor: AppColors.primary,
                title: const Text(
                  'فكّرني قبل الميعاد',
                  style: TextStyle(
                      fontFamily: 'Plex',
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'إشعار على الموبايل قبل الميعاد بساعة',
                  style: TextStyle(fontFamily: 'Plex', fontSize: 12),
                ),
                onChanged: (v) => setState(() => _reminder = v),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white),
                  )
                : Text(widget.rescheduleOf != null
                    ? 'تأكيد التأجيل'
                    : 'تأكيد الحجز'),
          ),
        ),
      ),
    );
  }
}

class BookingSuccessScreen extends StatelessWidget {
  const BookingSuccessScreen({
    super.key,
    required this.provider,
    required this.service,
    required this.appointment,
  });

  final Provider provider;
  final Service service;
  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final date = parseDay(appointment.day);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    size: 46, color: AppColors.mint),
              ),
              const SizedBox(height: 22),
              Text('تم الحجز',
                  style: Theme.of(context).textTheme.displayMedium),
              const SizedBox(height: 8),
              Text(
                '${provider.name} · ${service.name}\n${fullDate(date)} الساعة ${timeLabel(appointment.startMin)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              if (appointment.reminder)
                const StatusBadge(
                  label: 'هنفكرك قبل الميعاد بساعة',
                  color: AppColors.primary,
                  background: AppColors.primarySoft,
                  icon: Icons.notifications_active_outlined,
                ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const BookingsScreen(),
                  ));
                },
                child: const Text('شوف حجوزاتي'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('تمام'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
