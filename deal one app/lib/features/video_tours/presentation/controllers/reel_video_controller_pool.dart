import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';

/// Manages a bounded pool of [VideoPlayerController]s for vertical Reels.
///
/// - Preloads the active reel and the next 1–2 reels smoothly.
/// - Auto-plays only the currently visible reel.
/// - Disposes controllers outside `[activeIndex - 1, activeIndex + 2]` to
///   prevent memory leaks.
/// - Supports immediate `pauseAll()` on tab switch, route push, or
///   `AppLifecycleState.paused`.
class ReelVideoControllerPool extends ChangeNotifier {
  final Map<String, VideoPlayerController> _controllers = {};
  final Set<String> _initializing = {};
  final Set<String> _failed = {};

  String? _activeReelId;
  bool _isMuted = false;
  bool _isPausedManually = false;
  bool _disposed = false;

  bool get isMuted => _isMuted;
  bool get isPausedManually => _isPausedManually;
  String? get activeReelId => _activeReelId;

  VideoPlayerController? controllerFor(String reelId) => _controllers[reelId];

  bool isFailed(String reelId) => _failed.contains(reelId);

  bool isInitialized(String reelId) =>
      _controllers[reelId]?.value.isInitialized ?? false;

  /// Updates the active index, preloads `[activeIndex, activeIndex + 2]`,
  /// pauses non-active controllers, and disposes far-away controllers.
  Future<void> syncWindow({
    required List<VideoTourReel> reels,
    required int activeIndex,
    required bool shouldAutoPlay,
  }) async {
    if (_disposed || reels.isEmpty) return;
    final clampedIndex = activeIndex.clamp(0, reels.length - 1);
    final activeReel = reels[clampedIndex];
    _activeReelId = activeReel.id;
    _isPausedManually = false;

    final keepIds = <String>{};
    final start = (clampedIndex - 1).clamp(0, reels.length - 1);
    final end = (clampedIndex + 2).clamp(0, reels.length - 1);
    for (var i = start; i <= end; i++) {
      keepIds.add(reels[i].id);
    }

    // Dispose controllers outside the sliding window.
    final toRemove = _controllers.keys
        .where((id) => !keepIds.contains(id))
        .toList(growable: false);
    for (final id in toRemove) {
      final ctrl = _controllers.remove(id);
      _initializing.remove(id);
      _failed.remove(id);
      await ctrl?.dispose();
    }

    // Pause every non-active controller immediately.
    for (final entry in _controllers.entries) {
      if (entry.key != _activeReelId && entry.value.value.isPlaying) {
        await entry.value.pause();
      }
    }

    // Initialize and play the active reel first.
    await _ensureInitialized(activeReel, autoPlay: shouldAutoPlay);

    // Preload next 1-2 reels in the background.
    for (var i = clampedIndex + 1; i <= end; i++) {
      _ensureInitialized(reels[i], autoPlay: false);
    }

    if (!_disposed) notifyListeners();
  }

  Future<void> _ensureInitialized(
    VideoTourReel reel, {
    required bool autoPlay,
  }) async {
    if (_disposed) return;
    final url = reel.videoUrl?.trim();
    if (url == null || url.isEmpty) return;

    final existing = _controllers[reel.id];
    if (existing != null) {
      if (existing.value.isInitialized) {
        await existing.setVolume(_isMuted ? 0.0 : 1.0);
        if (autoPlay && reel.id == _activeReelId && !_isPausedManually) {
          await existing.play();
        }
      }
      return;
    }

    if (_initializing.contains(reel.id)) return;
    _initializing.add(reel.id);
    _failed.remove(reel.id);

    try {
      final uri = Uri.tryParse(url);
      if (uri == null) {
        _failed.add(reel.id);
        return;
      }
      final controller = VideoPlayerController.networkUrl(uri);
      _controllers[reel.id] = controller;
      await controller.initialize();
      if (_disposed || _controllers[reel.id] != controller) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      if (autoPlay && reel.id == _activeReelId && !_isPausedManually) {
        await controller.play();
      }
    } catch (_) {
      _failed.add(reel.id);
      final broken = _controllers.remove(reel.id);
      await broken?.dispose();
    } finally {
      _initializing.remove(reel.id);
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> retryReel(VideoTourReel reel) async {
    _failed.remove(reel.id);
    final old = _controllers.remove(reel.id);
    await old?.dispose();
    if (!_disposed) notifyListeners();
    await _ensureInitialized(reel, autoPlay: reel.id == _activeReelId);
  }

  Future<bool> togglePlayPause(String reelId) async {
    final ctrl = _controllers[reelId];
    if (ctrl == null || !ctrl.value.isInitialized) {
      _isPausedManually = !_isPausedManually;
      notifyListeners();
      return !_isPausedManually;
    }
    if (ctrl.value.isPlaying) {
      _isPausedManually = true;
      await ctrl.pause();
      notifyListeners();
      return false;
    } else {
      _isPausedManually = false;
      await ctrl.play();
      notifyListeners();
      return true;
    }
  }

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    final volume = _isMuted ? 0.0 : 1.0;
    for (final ctrl in _controllers.values) {
      if (ctrl.value.isInitialized) {
        await ctrl.setVolume(volume);
      }
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> seekTo(String reelId, Duration position) async {
    final ctrl = _controllers[reelId];
    if (ctrl == null || !ctrl.value.isInitialized) return;
    await ctrl.seekTo(position);
  }

  Future<void> pauseAll() async {
    for (final ctrl in _controllers.values) {
      if (ctrl.value.isInitialized && ctrl.value.isPlaying) {
        await ctrl.pause();
      }
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> resumeActive() async {
    if (_disposed || _isPausedManually || _activeReelId == null) return;
    final ctrl = _controllers[_activeReelId];
    if (ctrl != null && ctrl.value.isInitialized && !ctrl.value.isPlaying) {
      await ctrl.play();
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    _controllers.clear();
    _initializing.clear();
    _failed.clear();
    super.dispose();
  }
}
