import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../core/config.dart';

/// Phat trailer la file video nam san trong app (assets/trailers/*.mp4), khong can mang.
/// Tu dung khi den giay [AppConfig.trailerPreviewSeconds] (30 giay).
class LocalTrailerPlayer extends StatefulWidget {
  const LocalTrailerPlayer({super.key, required this.asset});
  final String asset;

  @override
  State<LocalTrailerPlayer> createState() => _LocalTrailerPlayerState();
}

class _LocalTrailerPlayerState extends State<LocalTrailerPlayer> {
  static const _limit = Duration(seconds: AppConfig.trailerPreviewSeconds);

  late final VideoPlayerController _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.asset)..addListener(_onTick);
    _controller.initialize().then((_) {
      if (mounted) setState(() => _ready = true);
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  /// Chay moi khi trang thai video doi: den gioi han thi tu dung.
  void _onTick() {
    final v = _controller.value;
    if (v.isInitialized && v.isPlaying && v.position >= _limit) {
      _controller.pause();
    }
  }

  Future<void> _toggle() async {
    final v = _controller.value;
    if (v.isPlaying) {
      await _controller.pause();
      return;
    }
    // Da xem het thi phat lai tu dau.
    if (v.position >= _limit || v.position >= v.duration) {
      await _controller.seekTo(Duration.zero);
    }
    await _controller.play();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final s = d.inSeconds.clamp(0, 5999);
    return '${(s ~/ 60).toString().padLeft(1, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_failed) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text('Không phát được video trailer.', textAlign: TextAlign.center),
      );
    }
    if (!_ready) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: _controller.value.aspectRatio,
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: _controller,
          builder: (context, value, _) {
            final shown = value.position > _limit ? _limit : value.position;
            return Stack(children: [
              Positioned.fill(child: VideoPlayer(_controller)),
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: value.isPlaying ? 'Tạm dừng trailer' : 'Phát trailer',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggle,
                    child: Center(
                      child: AnimatedOpacity(
                        opacity: value.isPlaying ? 0 : 1,
                        duration: const Duration(milliseconds: 200),
                        child: const CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.play_arrow, size: 36, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: Colors.black54,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Row(children: [
                    Text('${_fmt(shown)} / ${_fmt(_limit)}',
                        style: const TextStyle(color: Colors.white, fontSize: 12)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: VideoProgressIndicator(
                        _controller,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: Colors.white,
                          bufferedColor: Colors.white38,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
