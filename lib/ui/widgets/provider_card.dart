import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/booking_repository.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import 'common.dart';

/// List card for a provider: photo, name, rating, city, starting price and the
/// soonest free slot for its first service.
class ProviderCard extends StatelessWidget {
  const ProviderCard({
    super.key,
    required this.provider,
    required this.onTap,
    this.showNextSlot = true,
    this.priceFrom,
  });

  final Provider provider;
  final VoidCallback onTap;
  final bool showNextSlot;
  final int? priceFrom;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProviderPhoto(provider: provider, width: 92, height: 104, radius: 16),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        provider.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    RatingPill(rating: provider.rating, reviews: provider.reviews),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  provider.tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.place_outlined,
                        size: 14, color: AppColors.ink3),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        provider.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'Plex',
                            fontSize: 12,
                            color: AppColors.ink3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _FromPrice(providerId: provider.id, fallback: priceFrom),
                    const SizedBox(width: 8),
                    const Spacer(),
                    if (showNextSlot)
                      Flexible(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _NextSlot(providerId: provider.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FromPrice extends StatefulWidget {
  const _FromPrice({required this.providerId, this.fallback});

  final String providerId;
  final int? fallback;

  @override
  State<_FromPrice> createState() => _FromPriceState();
}

class _FromPriceState extends State<_FromPrice> {
  int? _price;

  @override
  void initState() {
    super.initState();
    _price = widget.fallback;
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final services = await repo.services(widget.providerId);
    if (!mounted || services.isEmpty) return;
    final min = services
        .map((s) => s.price)
        .reduce((a, b) => a < b ? a : b);
    setState(() => _price = min);
  }

  @override
  Widget build(BuildContext context) {
    final price = _price;
    if (price == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('من ',
            style: TextStyle(
                fontFamily: 'Plex', fontSize: 12, color: AppColors.ink3)),
        PriceTag(price: price, size: 15),
      ],
    );
  }
}

class _NextSlot extends StatefulWidget {
  const _NextSlot({required this.providerId});

  final String providerId;

  @override
  State<_NextSlot> createState() => _NextSlotState();
}

class _NextSlotState extends State<_NextSlot> {
  SlotOnDay? _next;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final services = await repo.services(widget.providerId);
    if (services.isEmpty) {
      if (mounted) setState(() => _done = true);
      return;
    }
    final next = await repo.nextAvailable(widget.providerId, services.first.id);
    if (!mounted) return;
    setState(() {
      _next = next;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_done) {
      return const SizedBox(
        width: 74,
        height: 16,
        child: LinearProgressIndicator(
          minHeight: 2,
          backgroundColor: AppColors.line,
          color: AppColors.primarySoft,
        ),
      );
    }
    if (_next == null) {
      return const StatusBadge(
        label: 'مفيش مواعيد',
        color: AppColors.ink3,
        icon: Icons.event_busy_outlined,
      );
    }
    final now = context.read<AppState>().clock.now();
    final day = parseDay(_next!.day);
    final label =
        '${relativeDate(day, now)} ${timeLabel(_next!.slot.startMin)}';
    return StatusBadge(
      label: label,
      color: AppColors.mint,
      background: AppColors.mintSoft,
      icon: Icons.schedule_rounded,
    );
  }
}
