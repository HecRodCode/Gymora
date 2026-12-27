import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';

/// Shared layout for the main tabs: a large title over scrollable content.
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.margin = headerMargin,
    required this.children,
  });

  static const headerMargin = 20.0;

  final String title;
  final String? subtitle;

  /// Shown next to the title.
  final Widget? action;

  /// Space at both sides of the children.
  final double margin;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.only(top: 24, bottom: AppShell.endSpaceOf(context)),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: headerMargin),
            child: TabHeader(title: title, subtitle: subtitle, action: action),
          ),
          const SizedBox(height: 24),
          for (final child in children)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: child,
            ),
        ],
      ),
    );
  }
}

class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.subtitle, this.action});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.headlineLarge),
              ),
            ),
            ?action,
          ],
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
