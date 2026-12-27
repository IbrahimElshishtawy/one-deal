import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Module 4: Thin Interactive Amber (`#F59E0B`) Video Progress Scrubber.
///
/// Positioned cleanly just above the translucent floating Bottom NavBar,
/// displaying current time (`0:42`) and total duration (`1:15`) with smooth
/// drag-to-seek support.
class ReelInteractiveScrubber extends StatefulWidget {
  final VideoPlayerController? controller;
  final int fallbackDurationSeconds;
  final ValueChanged<Duration> onSeek;
  final VoidCallback? onInteractionStart;

  const ReelInteractiveScrubber({
    super.key,
    required this.controller,
    required this.fallbackDurationSeconds,
    required this.onSeek,
    this.onInteractionStart,
  });

  @override
  State<ReelInteractiveScrubber> createState() =>
      _ReelInteractiveScrubberState();
}

class _ReelInteractiveScrubberState extends State<ReelInteractiveScrubber> {
  double? _dragFraction;

  static const Color _amber = Color(0xFFF59E0B);

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds.clamp(0, 35999);
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    if (ctrl == null) {
      return _buildBar(
        position: Duration.zero,
        duration: Duration(seconds: widget.fallbackDurationSeconds),
      );
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: ctrl,
      builder: (context, value, _) {
        final duration = value.duration.inMilliseconds > 0
            ? value.duration
            : Duration(seconds: widget.fallbackDurationSeconds);
        final position = _dragFraction != null
            ? Duration(
                milliseconds:
                    (duration.inMilliseconds * _dragFraction!).round(),
              )
            : value.position;
        return _buildBar(position: position, duration: duration);
      },
    );
  }

  Widget _buildBar({required Duration position, required Duration duration}) {
    final totalMs = duration.inMilliseconds.clamp(1, 36000000);
    final progress = (_dragFraction ?? (position.inMilliseconds / totalMs))
        .clamp(0.0, 1.0);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Text(
              _formatDuration(position),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 5.5,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                  activeTrackColor: _amber,
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.28),
                  thumbColor: _amber,
                  overlayColor: _amber.withValues(alpha: 0.25),
                ),
                child: Slider(
                  value: progress,
                  onChangeStart: (_) {
                    widget.onInteractionStart?.call();
                    setState(() => _dragFraction = progress);
                  },
                  onChanged: (v) {
                    setState(() => _dragFraction = v);
                  },
                  onChangeEnd: (v) {
                    setState(() => _dragFraction = null);
                    widget.onSeek(
                      Duration(milliseconds: (totalMs * v).round()),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatDuration(duration),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
