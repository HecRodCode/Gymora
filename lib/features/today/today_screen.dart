import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/tab_page.dart';
import '../auth/presentation/account_button.dart';
import 'today_workout.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  // The app can stay open from one day to the next.
  late final _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final date = DateFormat.MMMMEEEEd(locale).format(now);

    return TabPage(
      title: 'Hoy',
      subtitle: toBeginningOfSentenceCase(date, locale),
      action: const AccountButton(),
      children: [TodayWorkout(now: now)],
    );
  }
}
