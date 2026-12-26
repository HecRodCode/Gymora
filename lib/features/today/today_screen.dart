import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/tab_page.dart';
import '../auth/presentation/account_button.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.MMMMEEEEd(locale).format(DateTime.now());

    return TabPage(
      title: 'Hoy',
      subtitle: toBeginningOfSentenceCase(date, locale),
      action: const AccountButton(),
      children: const [
        EmptyState(
          title: 'Sin rutina para hoy',
          message: 'Aquí vas a registrar tus series, repeticiones y peso.',
        ),
      ],
    );
  }
}
