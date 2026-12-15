import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/audio_manager.dart';

/// Play/pause button with a surrounding [CircularProgressIndicator] that
/// reflects [AudioManager] state for a given card's audio.
///
/// Renders nothing if [audioUrl] is null or empty.
class AudioPlayButton extends StatelessWidget {
  final String mediaId;
  final String? audioUrl;
  final String title;
  final String? album;
  final String? artist;
  final String? artUrl;
  final bool isFab;

  const AudioPlayButton({
    super.key,
    required this.mediaId,
    required this.audioUrl,
    required this.title,
    this.album,
    this.artist,
    this.artUrl,
    this.isFab = false,
  });

  const AudioPlayButton.fab({
    super.key,
    required this.mediaId,
    required this.audioUrl,
    required this.title,
    this.album,
    this.artist,
    this.artUrl,
  }) : isFab = true;

  @override
  Widget build(BuildContext context) {
    final url = audioUrl;
    if (url == null || url.isEmpty) {
      return const SizedBox.shrink();
    }

    return Consumer<AudioManager>(
      builder: (context, audioManager, _) {
        final isCurrent = audioManager.isCurrent(mediaId);
        final isPlaying = audioManager.isPlayingMedia(mediaId);
        final isLoading = audioManager.isLoadingMedia(mediaId);
        final progress = audioManager.progressFor(mediaId);
        final icon = isPlaying ? Icons.pause : Icons.play_arrow;

        void onPressed() {
          audioManager.togglePlay(
            mediaId: mediaId,
            audioUrl: url,
            title: title,
            album: album,
            artist: artist,
            artUrl: artUrl,
          );
        }

        final showProgress =
            isCurrent && (isLoading || isPlaying || progress > 0);
        final progressValue = isLoading ? null : progress;

        if (isFab) {
          return SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                FloatingActionButton(
                  elevation: 0,
                  onPressed: onPressed,
                  shape: const CircleBorder(),
                  child: Icon(icon),
                ),
                if (showProgress)
                  IgnorePointer(
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        value: progressValue,
                        strokeWidth: 3.5,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }

        return SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
                child: IconButton.filled(
                  onPressed: onPressed,
                  icon: Icon(icon),
                ),
              ),
              if (showProgress)
                IgnorePointer(
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(
                      value: progressValue,
                      strokeWidth: 3,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
