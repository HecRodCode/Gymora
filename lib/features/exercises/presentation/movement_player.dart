import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import 'exercise_illustration.dart';

/// Alternates between the start and the end of the movement. It can be paused,
/// and it starts paused when the phone asks for less motion.
class MovementPlayer extends StatefulWidget {
  const MovementPlayer({super.key, required this.illustrations});

  final List<String> illustrations;

  @override
  State<MovementPlayer> createState() => _MovementPlayerState();
}

class _MovementPlayerState extends State<MovementPlayer> {
  static const _hold = Duration(milliseconds: 1400);
  static const _change = Duration(milliseconds: 350);

  Timer? _timer;
  int _index = 0;
  bool _started = false;

  bool get _moves => widget.illustrations.length > 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_moves) return;
    for (final path in widget.illustrations) {
      precacheImage(AssetImage(path), context);
    }
    if (!MediaQuery.disableAnimationsOf(context)) _play();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _play() => _timer = Timer.periodic(
    _hold,
    (_) => _show((_index + 1) % widget.illustrations.length),
  );

  void _pause() {
    _timer?.cancel();
    _timer = null;
  }

  void _show(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ColoredBox(
            color: AppColors.stage,
            child: AspectRatio(
              aspectRatio: 1,
              child: Semantics(
                image: true,
                label: _moves ? _positions[_index] : 'Posición',
                child: AnimatedSwitcher(
                  duration: _change,
                  // Keeps the old picture opaque below so nothing flashes.
                  switchOutCurve: const Threshold(0),
                  child: ExerciseIllustration(
                    key: ValueKey(_index),
                    path: widget.illustrations[_index],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_moves) ...[const SizedBox(height: 12), _controls()],
      ],
    );
  }

  static const _positions = ['Posición inicial', 'Posición final'];

  Widget _controls() {
    final playing = _timer != null;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            children: [
              for (final (index, label) in const ['Inicio', 'Final'].indexed)
                ChoiceChip(
                  label: Text(label),
                  selected: index == _index,
                  onSelected: (_) {
                    _pause();
                    _show(index);
                  },
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: playing ? 'Pausar' : 'Reproducir',
          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          onPressed: () => setState(playing ? _pause : _play),
        ),
      ],
    );
  }
}
