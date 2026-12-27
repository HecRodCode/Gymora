import 'package:material_ui/material_ui.dart';

/// Settings that go together, in one card.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    this.title,
    this.description,
    required this.children,
  });

  final String? title;

  /// Under the title, when the names are not enough.
  final String? description;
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
        if (description case final description?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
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
    this.value = '',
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
          if (value.isNotEmpty)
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

/// One of the values that a setting can have.
class Choice<T> {
  const Choice(this.value, this.name, [this.description]);

  final T value;
  final String name;
  final String? description;
}

/// A setting with a few values to choose from.
class ChoiceTile<T> extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.title,
    required this.selected,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final T selected;
  final List<Choice<T>> options;
  final ValueChanged<T> onChanged;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showDialog<Choice<T>>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final option in options)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(option.name),
              subtitle: switch (option.description) {
                final description? => Text(description),
                null => null,
              },
              selected: option.value == selected,
              trailing: option.value == selected
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.of(context).pop(option),
            ),
        ],
      ),
    );
    if (chosen != null) onChanged(chosen.value);
  }

  @override
  Widget build(BuildContext context) => SettingTile(
    title: title,
    value:
        options.where((option) => option.value == selected).firstOrNull?.name ??
        '',
    onTap: () => _choose(context),
  );
}
