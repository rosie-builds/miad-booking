import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' hide Provider;

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../util/fmt.dart';
import '../widgets/common.dart';
import 'provider_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  List<Provider> _favorites = const [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final list = await context.read<AppState>().repo.favorites();
    if (!mounted) return;
    setState(() => _favorites = list);
  }

  Future<void> _editProfile() async {
    final app = context.read<AppState>();
    final name = TextEditingController(text: app.profile.name);
    final phone = TextEditingController(text: app.profile.phone);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('بياناتك',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'الاسم'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(labelText: 'رقم الموبايل'),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await app.saveProfile(
        app.profile.copyWith(name: name.text.trim(), phone: phone.text.trim()),
      );
    }
    name.dispose();
    phone.dispose();
  }

  Future<void> _clearBookings() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('مسح كل الحجوزات؟',
            style: TextStyle(fontFamily: 'Messiri', fontWeight: FontWeight.w700)),
        content: const Text(
          'ده بيمسح كل الحجوزات من الداتابيز المحلية، وكل المواعيد ترجع فاضية.',
          style: TextStyle(fontFamily: 'Plex', fontSize: 14, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFC13515)),
            child: const Text('امسح'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<AppState>().clearBookings();
    await _loadFavorites();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profile = app.profile;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          Text('حسابي', style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 16),
          PaperCard(
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    profile.name.isEmpty ? 'م' : profile.name.characters.first,
                    style: const TextStyle(
                      fontFamily: 'Plex',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.name,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        profile.phone.isEmpty
                            ? 'ضيف رقمك عشان الحجز يبقى أسرع'
                            : ltr(profile.phone),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit_outlined,
                      size: 20, color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  value: '${app.upcoming.length}',
                  label: 'حجوزات جاية',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  value: '${_favorites.length}',
                  label: 'في المفضلة',
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'المفضلة'),
          if (_favorites.isEmpty)
            PaperCard(
              color: AppColors.paper,
              child: Text(
                'لسه مفيش أماكن في المفضلة. اضغط القلب في صفحة أي مكان.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            for (final p in _favorites)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PaperCard(
                  padding: const EdgeInsets.all(10),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProviderScreen(providerId: p.id),
                      ),
                    );
                    await _loadFavorites();
                  },
                  child: Row(
                    children: [
                      ProviderPhoto(provider: p, width: 48, height: 48, radius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(p.tagline,
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_back_rounded,
                          size: 16, color: AppColors.ink3),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'الإعدادات'),
          PaperCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: profile.notify,
                  activeThumbColor: AppColors.primary,
                  title: const Text('تنبيهات المواعيد',
                      style: TextStyle(
                          fontFamily: 'Plex',
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  subtitle: const Text('تذكير قبل الحجز بساعة',
                      style: TextStyle(fontFamily: 'Plex', fontSize: 12)),
                  onChanged: (v) => app.saveProfile(profile.copyWith(notify: v)),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline_rounded,
                      size: 20, color: AppColors.ink2),
                  title: const Text('عن التطبيق',
                      style: TextStyle(
                          fontFamily: 'Plex',
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.arrow_back_rounded,
                      size: 16, color: AppColors.ink3),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'ميعاد',
                    applicationVersion: '1.0.0',
                    applicationLegalese:
                        'تطبيق حجز عام — أي خدمة، أي مكان، ميعاد واحد.\nكل البيانات محفوظة على جهازك في SQLite، وشغال أوفلاين.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_sweep_outlined,
                      size: 20, color: Color(0xFFC13515)),
                  title: const Text('مسح حجوزات التجربة',
                      style: TextStyle(
                          fontFamily: 'Plex',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFC13515))),
                  onTap: _clearBookings,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'الإصدار 1.0.0',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                fontFamily: 'Messiri',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              )),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
