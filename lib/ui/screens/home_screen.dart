import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import '../widgets/common.dart';
import '../widgets/provider_card.dart';
import 'booking_detail_screen.dart';
import 'explore_screen.dart';
import 'provider_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Category>> _categories;
  late Future<List<Provider>> _providers;

  @override
  void initState() {
    super.initState();
    final repo = context.read<AppState>().repo;
    _categories = repo.categories();
    _providers = repo.providers();
  }

  String _greeting(int hour) {
    if (hour < 12) return 'صباح الخير';
    if (hour < 17) return 'مساء الخير';
    return 'مساء الخير';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final now = app.clock.now();
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          final repo = app.repo;
          setState(() {
            _categories = repo.categories();
            _providers = repo.providers();
          });
          await app.refresh();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            _Header(greeting: _greeting(now.hour), name: app.profile.name),
            const SizedBox(height: 18),
            _SearchLauncher(
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ExploreScreen())),
            ),
            const SizedBox(height: 18),
            if (app.nextBooking != null) ...[
              _NextBookingCard(
                view: app.nextBooking!,
                now: now,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BookingDetailScreen(
                      bookingId: app.nextBooking!.appointment.id,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
            ],
            const SectionHeader(title: 'إيه اللي محتاجه؟'),
            SizedBox(
              height: 96,
              child: FutureBuilder<List<Category>>(
                future: _categories,
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <Category>[];
                  if (items.isEmpty) return const SizedBox.shrink();
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final c = items[i];
                      return _CategoryTile(
                        category: c,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ExploreScreen(
                              initialCategoryId: c.id,
                              initialCategoryName: c.name,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'مختارين لك',
              action: 'شوف الكل',
              onAction: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ExploreScreen())),
            ),
            FutureBuilder<List<Provider>>(
              future: _providers,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    ),
                  );
                }
                final items = snapshot.data!;
                return Column(
                  children: [
                    for (final p in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ProviderCard(
                          provider: p,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProviderScreen(providerId: p.id),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.greeting, required this.name});

  final String greeting;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: const Text(
            'م',
            style: TextStyle(
              fontFamily: 'Plex',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting، $name',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                'احجز وقتك في ثانية',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primarySoft,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            name.isEmpty ? 'م' : name.characters.first,
            style: const TextStyle(
              fontFamily: 'Plex',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchLauncher extends StatelessWidget {
  const _SearchLauncher({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: const Row(
          children: [
            Icon(Icons.search_rounded, color: AppColors.ink3, size: 20),
            SizedBox(width: 10),
            Text(
              'دوّر على خدمة أو مكان',
              style: TextStyle(
                fontFamily: 'Plex',
                fontSize: 14,
                color: AppColors.ink3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: Icon(
                categoryIcon(category.iconKey),
                color: AppColors.primary,
                size: 25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Plex',
                fontSize: 11.5,
                color: AppColors.ink2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextBookingCard extends StatelessWidget {
  const _NextBookingCard({
    required this.view,
    required this.now,
    required this.onTap,
  });

  final BookingView view;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = view.appointment;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    untilLabel(a.startsAt, now),
                    style: const TextStyle(
                      fontFamily: 'Plex',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.event_available_rounded,
                  color: AppColors.accent,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              view.provider.name,
              style: const TextStyle(
                fontFamily: 'Messiri',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${view.service.name} · ${relativeDate(a.startsAt, now)} ${timeLabel(a.startMin)}',
              style: TextStyle(
                fontFamily: 'Plex',
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    view.provider.city,
                    style: TextStyle(
                      fontFamily: 'Plex',
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                  ),
                ),
                Text(
                  'تفاصيل الحجز',
                  style: TextStyle(
                    fontFamily: 'Plex',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_back_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
