import 'dart:async';

import 'package:material_ui/material_ui.dart';

class KitchenTimerBadge extends StatefulWidget {
  final String? creationDate;

  const KitchenTimerBadge({super.key, this.creationDate});

  @override
  State<KitchenTimerBadge> createState() => _KitchenTimerBadgeState();
}

class _KitchenTimerBadgeState extends State<KitchenTimerBadge> {
  Timer? _timer;
  late final ValueNotifier<Duration> _elapsedNotifier;

  @override
  void initState() {
    super.initState();
    _elapsedNotifier = ValueNotifier<Duration>(_computeElapsed());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _elapsedNotifier.value = _computeElapsed();
      }
    });
  }

  Duration _computeElapsed() {
    if (widget.creationDate == null) return Duration.zero;
    try {
      final created = DateTime.tryParse(widget.creationDate!);
      if (created != null) {
        return DateTime.now().difference(created);
      }
    } catch (_) {}
    return Duration.zero;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _elapsedNotifier.dispose();
    super.dispose();
  }

  Color _getBadgeColor(BuildContext context, Duration elapsed) {
    final minutes = elapsed.inMinutes;
    if (minutes < 5) {
      return Colors.green;
    } else if (minutes < 10) {
      return Colors.orange;
    } else {
      return Theme.of(context).colorScheme.error;
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Duration>(
      valueListenable: _elapsedNotifier,
      builder: (context, elapsed, _) {
        final badgeColor = _getBadgeColor(context, elapsed);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: badgeColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer_outlined, size: 14, color: badgeColor),
              const SizedBox(width: 4),
              Text(
                _formatDuration(elapsed),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
