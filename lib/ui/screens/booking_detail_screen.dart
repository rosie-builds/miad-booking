import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/booking_repository.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import '../widgets/common.dart';
import 'booking_flow_screen.dart';

class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  BookingView? _view;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    await app.refresh();
    final all = await app.repo.bookings();
    final match = all
        .where((b) => b.appointment.id == widget.bookingId)
        .cast<BookingView?>()
        .firstWhere((b) => true, orElse: () => null);
    if (!mounted) return;
    setState(() {
      _view = match;
      _loading = false;
    });
  }

  Future<void> _cancel(BookingView view) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('تلغي الحجز؟',
            style: TextStyle(fontFamily: 'Messiri', fontWeight: FontWeight.w700)),
        content: Text(
          'الميعاد ${fullDate(view.appointment.startsAt)} الساعة ${timeLabel(view.appointment.startMin)} هيرجع فاضي تاني ومش هتقدر ترجعه.',
          style: const TextStyle(fontFamily: 'Plex', fontSize: 14, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFC13515)),
            child: const Text('إلغاء الحجز'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _working = true);
    try {
      await context.read<AppState>().cancel(view.appointment);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اتلغى الحجز والميعاد رجع فاضي.')),
      );
    } on BookingException catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _reschedule(BookingView view) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingFlowScreen(
          provider: view.provider,
          service: view.service,
          rescheduleOf: view,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    }
    if (view == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: const EmptyState(
          icon: Icons.event_busy_outlined,
          title: 'الحجز مش موجود',
          message: 'يمكن اتلغى أو خلص. شوف حجوزاتك تاني.',
        ),
      );
    }
    final app = context.watch<AppState>();
    final a = view.appointment;
    final now = app.clock.now();
    final upcoming = a.endsAt.isAfter(now);

    return Scaffold(
      appBar: AppBar(
        title: Text('تفاصيل الحجز',
            style: Theme.of(context).textTheme.headlineSmall),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          PaperCard(
            child: Column(
              children: [
                Row(
                  children: [
                    ProviderPhoto(
                        provider: view.provider,
                        width: 64,
                        height: 64,
                        radius: 16),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(view.provider.name,
                              style: Theme.of(context).textTheme.titleLarge),
                          Text(view.provider.tagline,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    upcoming
                        ? StatusBadge(
                            label: untilLabel(a.startsAt, now),
                            color: AppColors.mint,
                            background: AppColors.mintSoft,
                            icon: Icons.timer_outlined,
                          )
                        : const StatusBadge(
                            label: 'خلص',
                            color: AppColors.ink3,
                            background: AppColors.paper,
                          ),
                  ],
                ),
                const Divider(height: 26),
                InfoRow(
                  icon: Icons.design_services_outlined,
                  label: 'الخدمة',
                  value: view.service.name,
                ),
                InfoRow(
                  icon: Icons.event_outlined,
                  label: 'اليوم',
                  value: fullDate(a.startsAt),
                ),
                InfoRow(
                  icon: Icons.schedule_rounded,
                  label: 'الميعاد',
                  value: timeRange(a.startMin, a.endMin),
                ),
                InfoRow(
                  icon: Icons.timelapse_rounded,
                  label: 'المدة',
                  value: durationLabel(view.service.durationMin),
                ),
                InfoRow(
                  icon: Icons.place_outlined,
                  label: 'العنوان',
                  value: view.provider.address,
                ),
                InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'تليفون المكان',
                  value: view.provider.phone,
                  ltr: true,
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
                    PriceTag(price: view.service.price, size: 22),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_outline_rounded,
                        size: 18, color: AppColors.ink2),
                    const SizedBox(width: 8),
                    Text('بياناتك',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 8),
                InfoRow(
                  icon: Icons.badge_outlined,
                  label: 'الاسم',
                  value: a.customerName,
                ),
                InfoRow(
                  icon: Icons.call_outlined,
                  label: 'الموبايل',
                  value: a.customerPhone,
                  ltr: true,
                ),
                if (a.note.isNotEmpty)
                  InfoRow(
                    icon: Icons.sticky_note_2_outlined,
                    label: 'ملاحظة',
                    value: a.note,
                  ),
              ],
            ),
          ),
          if (upcoming) ...[
            const SizedBox(height: 16),
            PaperCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: a.reminder,
                activeThumbColor: AppColors.primary,
                title: const Text('تذكير قبل الميعاد',
                    style: TextStyle(
                        fontFamily: 'Plex',
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                subtitle: const Text('إشعار على الموبايل قبل الميعاد بساعة',
                    style: TextStyle(fontFamily: 'Plex', fontSize: 12)),
                onChanged: _working
                    ? null
                    : (v) async {
                        setState(() => _working = true);
                        await app.setReminder(a, v);
                        await _load();
                        if (mounted) setState(() => _working = false);
                      },
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _working ? null : () => _reschedule(view),
              icon: const Icon(Icons.update_rounded, size: 18),
              label: const Text('تأجيل لميعاد تاني'),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _working ? null : () => _cancel(view),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFC13515),
                minimumSize: const Size.fromHeight(46),
              ),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const Text('إلغاء الحجز'),
            ),
          ],
        ],
      ),
    );
  }
}
