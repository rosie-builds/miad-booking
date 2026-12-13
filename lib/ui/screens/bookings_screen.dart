import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import '../widgets/common.dart';
import 'booking_detail_screen.dart';
import 'explore_screen.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  bool _upcoming = true;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = _upcoming ? app.upcoming : app.past;
    final now = app.clock.now();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Row(
              children: [
                Text('حجوزاتي',
                    style: Theme.of(context).textTheme.displaySmall),
                const Spacer(),
                Text(
                  'عندك ${app.upcoming.length} حجز قادم',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _Segmented(
              left: 'القادمة',
              right: 'السابقة',
              upcomingSelected: _upcoming,
              onChanged: (v) => setState(() => _upcoming = v),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.event_note_outlined,
                    title: _upcoming ? 'مفيش حجوزات جاية' : 'مفيش حجوزات فاتت',
                    message: _upcoming
                        ? 'اختار خدمة وحدد ميعادك، وهتلاقي كل حجوزاتك هنا.'
                        : 'أي حجز يخلص هيتنقل هنا لوحده.',
                    action: _upcoming
                        ? SizedBox(
                            width: 180,
                            child: ElevatedButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const ExploreScreen()),
                              ),
                              child: const Text('ابدأ حجز'),
                            ),
                          )
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _BookingCard(
                      view: items[i],
                      now: now,
                      isUpcoming: _upcoming,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              BookingDetailScreen(bookingId: items[i].appointment.id),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.left,
    required this.right,
    required this.upcomingSelected,
    required this.onChanged,
  });

  final String left;
  final String right;
  final bool upcomingSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tab(left, upcomingSelected, () => onChanged(true)),
          ),
          Expanded(
            child: _tab(right, !upcomingSelected, () => onChanged(false)),
          ),
        ],
      ),
    );
  }

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Plex',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink2,
          ),
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.view,
    required this.now,
    required this.isUpcoming,
    required this.onTap,
  });

  final BookingView view;
  final DateTime now;
  final bool isUpcoming;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = view.appointment;
    return PaperCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProviderPhoto(
                  provider: view.provider, width: 58, height: 58, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(view.provider.name,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(
                      view.service.name,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              PriceTag(price: view.service.price, size: 15),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(Icons.event_outlined,
                  size: 16, color: AppColors.ink3),
              const SizedBox(width: 6),
              Text(
                '${relativeDate(a.startsAt, now)} · ${timeLabel(a.startMin)}',
                style: const TextStyle(
                  fontFamily: 'Plex',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              if (isUpcoming)
                StatusBadge(
                  label: untilLabel(a.startsAt, now),
                  color: AppColors.mint,
                  background: AppColors.mintSoft,
                  icon: Icons.timer_outlined,
                )
              else
                const StatusBadge(
                  label: 'خلص',
                  color: AppColors.ink3,
                  background: AppColors.paper,
                  icon: Icons.check_circle_outline,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
