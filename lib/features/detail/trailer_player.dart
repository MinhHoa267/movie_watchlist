import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../core/config.dart';

/// Phat trailer YouTube nhung trong app, CHI PHAT [AppConfig.trailerPreviewSeconds] giay dau
/// (startSeconds = 0, endSeconds = 30). Den giay 30 player tu dung.
class TrailerPlayer extends StatefulWidget {
  const TrailerPlayer({super.key, required this.videoId});
  final String videoId;

  @override
  State<TrailerPlayer> createState() => _TrailerPlayerState();
}

class _TrailerPlayerState extends State<TrailerPlayer> {
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: false,
      startSeconds: 0,
      endSeconds: AppConfig.trailerPreviewSeconds.toDouble(),
      params: const YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
      ),
    );
  }

  @override
  void dispose() {
    _controller.close(); // giai phong WebView
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Trình phát trailer ${AppConfig.trailerPreviewSeconds} giây',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: YoutubePlayer(controller: _controller, aspectRatio: 16 / 9),
      ),
    );
  }
}
