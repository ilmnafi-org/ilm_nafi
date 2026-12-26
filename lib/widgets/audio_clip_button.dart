import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/clip_audio.dart';
import '../theme/app_colors.dart';

/// Play/pause button for one adhkar or du'a audio clip.
class AudioClipButton extends StatelessWidget {
  const AudioClipButton({
    super.key,
    required this.url,
    required this.id,
    this.color = AppColors.forest,
  });

  final String url;
  final Object id;
  final Color color;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ClipAudioController.instance,
        builder: (context, _) {
          final audio = ClipAudioController.instance;
          final active = audio.url == url;
          final loading = active && audio.loading;
          final playing = active && audio.playing;
          return Tooltip(
            message: playing ? 'Pause audio' : 'Play audio',
            child: SizedBox(
              width: 36,
              height: 36,
              child: Material(
                color: color.withValues(alpha: .12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => audio.toggle(url),
                  child: Center(
                    child: loading
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2, color: color),
                          )
                        : Icon(
                            playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                            size: 15,
                            color: color,
                          ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
