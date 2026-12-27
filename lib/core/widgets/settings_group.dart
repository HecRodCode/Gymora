import 'package:material_ui/material_ui.dart';

/// Settings that go together, in one card.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 12),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.headlineSmall),
            ),
          ),
        Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

/// A setting with its value, to change it by touching it.
class SettingTile extends StatelessWidget {
  const SettingTile({
    super.key,
    this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    this.trailing = const Icon(Icons.expand_more),
  });

  /// Opens another screen instead of asking for the value.
  static const opensScreen = Icon(Icons.chevron_right);

  final IconData? icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: icon == null ? null : Icon(icon),
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        children: [
          Text(title),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      trailing: trailing,
    );
  }
}
