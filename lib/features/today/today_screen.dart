import 'package:material_ui/material_ui.dart';

import '../../core/widgets/now_builder.dart';
import '../../core/widgets/tab_page.dart';
import '../auth/presentation/account_button.dart';
import '../calendar/presentation/day_text.dart';
import 'today_workout.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) => NowBuilder(
    builder: (context, now) => TabPage(
      title: 'Hoy',
      subtitle: dayTitle(now),
      action: const AccountButton(),
      children: [TodayWorkout(now: now)],
    ),
  );
}
