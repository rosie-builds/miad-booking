import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/booking_repository.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import '../widgets/common.dart';
import 'booking_flow_screen.dart';

class ProviderScreen extends StatefulWidget {
  const ProviderScreen({super.key, required this.providerId});

  final String providerId;

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen> {
  Provider? _provider;
  List<Service> _services = const [];
  List<ProviderHours> _hours = const [];
  SlotOnDay? _next;
  String _hoursLine = '';
  String? _selectedServiceId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final provider = await app.repo.provider(widget.providerId);
    if (provider == null) return;
    final services = await app.repo.services(provider.id);
    final hours = await app.repo.weeklyHours(provider.id);
    final line = await app.hoursLine(provider);
    SlotOnDay? next;
    if (services.isNotEmpty) {
      next = await app.repo.nextAvailable(provider.id, services.first.id);
    }
    if (!mounted) return;
    setState(() {
      _provider = provider;
      _services = services;
      _hours = hours;
      _hoursLine = line;
      _next = next;
      _selectedServiceId = services.isEmpty ? null : services.first.id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      );
    }
    final app = context.watch<AppState>();
    final favorite = app.favorites.contains(provider.id);
    final selected = _services
        .where((s) => s.id == _selectedServiceId)
        .cast<Service?>()
        .firstWhere((s) => true, orElse: () => null);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppColors.paper,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _RoundIconButton(
                icon: Icons.arrow_forward_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: _RoundIconButton(
                  icon: favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: favorite ? AppColors.accent : AppColors.ink,
                  onTap: () async {
                    await app.toggleFavorite(provider.id);
                  },
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  ProviderPhoto(provider: provider, radius: 0),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.center,
                        colors: [Color(0x66000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          provider.name,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                      ),
                      RatingPill(
                          rating: provider.rating, reviews: provider.reviews),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(provider.tagline,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: _hoursLine,
                        color: _hoursLine.startsWith('مفتوح')
                            ? AppColors.mint
                            : AppColors.ink2,
                        background: _hoursLine.startsWith('مفتوح')
                            ? AppColors.mintSoft
                            : AppColors.paper,
                        icon: Icons.schedule_rounded,
                      ),
                      StatusBadge(
                        label: provider.city,
                        color: AppColors.ink2,
                        background: AppColors.paper,
                        icon: Icons.place_outlined,
                      ),
                      if (_next != null)
                        StatusBadge(
                          label:
                              'أقرب ميعاد ${relativeDate(parseDay(_next!.day), app.clock.now())} ${timeLabel(_next!.slot.startMin)}',
                          color: AppColors.primary,
                          background: AppColors.primarySoft,
                          icon: Icons.bolt_rounded,
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('عن المكان',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 6),
                  Text(provider.about,
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 18),
                  PaperCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.access_time_rounded,
                                size: 18, color: AppColors.ink2),
                            const SizedBox(width: 8),
                            Text('مواعيد العمل',
                                style: Theme.of(context).textTheme.titleMedium),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (final h in _hours)
                          _HoursRow(hours: h, today: app.clock.now().weekday),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text('الخدمات',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 10),
                  for (final s in _services)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ServiceTile(
                        service: s,
                        selected: s.id == _selectedServiceId,
                        onTap: () => setState(() => _selectedServiceId = s.id),
                      ),
                    ),
                ],
              ),
            ),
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
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selected?.name ?? 'اختار خدمة',
                      style: const TextStyle(
                        fontFamily: 'Plex',
                        fontSize: 12.5,
                        color: AppColors.ink3,
                      ),
                    ),
                    if (selected != null)
                      PriceTag(price: selected.price, size: 19),
                  ],
                ),
              ),
              SizedBox(
                width: 190,
                child: ElevatedButton(
                  onPressed: selected == null
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BookingFlowScreen(
                                provider: provider,
                                service: selected,
                              ),
                            ),
                          ),
                  child: const Text('اختار الميعاد'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.color = AppColors.ink,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}

class _HoursRow extends StatelessWidget {
  const _HoursRow({required this.hours, required this.today});

  final ProviderHours hours;
  final int today;

  @override
  Widget build(BuildContext context) {
    final isToday = hours.weekday == today;
    final value = hours.isClosed
        ? 'مقفول'
        : timeRange(hours.openMin, hours.closeMin);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Text(
              weekdayName(hours.weekday),
              style: TextStyle(
                fontFamily: 'Plex',
                fontSize: 12.5,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                color: isToday ? AppColors.primary : AppColors.ink2,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Plex',
                fontSize: 12.5,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                color: hours.isClosed ? AppColors.ink3 : AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isToday)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'النهارده',
                style: TextStyle(
                  fontFamily: 'Plex',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final Service service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.line,
                  width: 1.6,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service.name,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${durationLabel(service.durationMin)} · ${service.description}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PriceTag(price: service.price, size: 16),
          ],
        ),
      ),
    );
  }
}
