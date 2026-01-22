import 'package:flutter/material.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';

class VideoTutoScreen extends StatefulWidget {
  const VideoTutoScreen({super.key});

  @override
  State<VideoTutoScreen> createState() => _VideoTutoScreenState();
}

class _VideoTutoScreenState extends State<VideoTutoScreen> {
  static const _accent = Color(0xFFA855F7);

  late final VideoPlayerController _videoCtrl;
  ChewieController? _chewieCtrl;

  @override
  void initState() {
    super.initState();

    // ✅ حط رابط mp4 مباشر (مش رابط يوتيوب)
    _videoCtrl = VideoPlayerController.networkUrl(
      Uri.parse('https://www.w3schools.com/html/mov_bbb.mp4'),
    );

    _videoCtrl.initialize().then((_) {
      _chewieCtrl = ChewieController(
        videoPlayerController: _videoCtrl,
        autoPlay: false,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: _accent,
          handleColor: _accent,
          bufferedColor: Colors.white24,
          backgroundColor: Colors.white12,
        ),
      );
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _chewieCtrl?.dispose();
    _videoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Video tutorial'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _chewieCtrl == null
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: _accent),
                      SizedBox(height: 12),
                      Text('Loading video...', style: TextStyle(color: Colors.white70)),
                    ],
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Chewie(controller: _chewieCtrl!),
                  ),
          ),
        ),
      ),
    );
  }
}
