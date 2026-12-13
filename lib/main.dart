import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/booking_repository.dart';
import 'data/db.dart';
import 'services/reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openMiadDb();
  final reminders = ReminderService();
  await reminders.init();
  runApp(
    MiadApp(
      repo: BookingRepository(db),
      reminders: reminders,
    ),
  );
}
