import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_picker.dart';
import '../../calendar/presentation/day_text.dart';
import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'photo_providers.dart';
import 'photo_text.dart';

/// Two months side by side: the first and the last one, unless others are
/// chosen.
class PhotoComparisonScreen extends ConsumerStatefulWidget {
  const PhotoComparisonScreen({super.key});

  @override
  ConsumerState<PhotoComparisonScreen> createState() =>
      _PhotoComparisonScreenState();
}

class _PhotoComparisonScreenState extends ConsumerState<PhotoComparisonScreen> {
  PhotoPose _pose = PhotoPose.front;
  DateTime? _before;
  DateTime? _after;

  @override
  Widget build(BuildContext context) {
    // Newest first.
    final months = [
      for (final month
          in ref.watch(photoMonthsProvider).value ?? const <PhotoMonth>[])
        if (month.photos.containsKey(_pose)) month,
    ];

    PhotoMonth find(DateTime? month, PhotoMonth other) =>
        months.where((each) => each.month == month).firstOrNull ?? other;

    return Scaffold(
      appBar: AppBar(title: const Text('Comparar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            SectionPicker(
              sections: {for (final pose in PhotoPose.values) pose: pose.label},
              selected: _pose,
              onChanged: (pose) => setState(() => _pose = pose),
            ),
            if (months.length < 2)
              EmptyState(
                title: 'Falta otro mes',
                message:
                    'Necesitas dos fotos ${_pose.title.toLowerCase()}, de '
                    'meses distintos.',
              )
            else
              Row(
                spacing: 8,
                children: [
                  for (final (name, month, onChanged) in [
                    (
                      'Antes',
                      find(_before, months.last),
                      (DateTime month) => _before = month,
                    ),
                    (
                      'Después',
                      find(_after, months.first),
                      (DateTime month) => _after = month,
                    ),
                  ])
                    Expanded(
                      child: _Side(
                        name: name,
                        photo: month.photos[_pose]!,
                        onChangeMonth: () async {
                          final chosen = await _chooseMonth(months, month);
                          if (chosen != null) {
                            setState(() => onChanged(chosen));
                          }
                        },
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<DateTime?> _chooseMonth(
    List<PhotoMonth> months,
    PhotoMonth selected,
  ) => showModalBottomSheet<DateTime>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final PhotoMonth(:month) in months)
            ListTile(
              title: Text(monthTitle(month)),
              trailing: month == selected.month
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.of(context).pop(month),
            ),
        ],
      ),
    ),
  );
}

class _Side extends StatelessWidget {
  const _Side({
    required this.name,
    required this.photo,
    required this.onChangeMonth,
  });

  final String name;
  final ProgressPhoto photo;
  final VoidCallback onChangeMonth;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(
        name,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      PhotoFrame(child: PhotoImage(photo)),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        onPressed: onChangeMonth,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: Text(photoMonth(photo.day))),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    ],
  );
}
