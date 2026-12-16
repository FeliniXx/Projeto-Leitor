import 'package:material_ui/material_ui.dart';

import '../../domain/curator_avatar_config.dart';

/// What the Curator is doing, shown as a ring around its portrait.
enum CuratorExpression { idle, listening, thinking, happy, emptyHint }

/// The chosen character's portrait in a circle.
///
/// While listening the ring glows; while thinking it turns.
class CuratorAvatarWidget extends StatefulWidget {
  const CuratorAvatarWidget({
    super.key,
    required this.config,
    this.expression = CuratorExpression.idle,
    this.size = 84,
  });

  final CuratorAvatarConfig config;
  final CuratorExpression expression;
  final double size;

  @override
  State<CuratorAvatarWidget> createState() => _CuratorAvatarWidgetState();
}

class _CuratorAvatarWidgetState extends State<CuratorAvatarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  bool get _active =>
      widget.expression == CuratorExpression.listening ||
      widget.expression == CuratorExpression.thinking;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant CuratorAvatarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expression != widget.expression) _sync();
  }

  void _sync() {
    if (_active) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final character = widget.config.character;
    final size = widget.size;
    return Semantics(
      image: true,
      label: character.label,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size * 0.04),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              width: size * 0.03,
              color: _active
                  ? Color.lerp(
                      scheme.primary.withValues(alpha: 0.35),
                      scheme.primary,
                      _pulse.value,
                    )!
                  : scheme.outlineVariant,
            ),
          ),
          child: child,
        ),
        child: ClipOval(
          child: Image.asset(
            character.portraitAsset,
            key: ValueKey('curator-portrait-${character.storageValue}'),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stack) => ColoredBox(
              color: scheme.surfaceContainerHighest,
              child: Icon(Icons.person_outline, size: size * 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
