import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:video_player/video_player.dart';
import '../config/theme_config.dart';
import '../models/command_model.dart';
import '../widgets/animated_card.dart';
import '../widgets/glowing_button.dart';

class MediaViewerScreen extends StatefulWidget {
  final String title;
  final String mediaUrl;
  final CommandType mediaType;

  const MediaViewerScreen({
    super.key,
    required this.title,
    required this.mediaUrl,
    required this.mediaType,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  // Video player
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;

  // Audio player
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAudioPlaying = false;
  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;

  // Loading state
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeMedia();
  }

  Future<void> _initializeMedia() async {
    try {
      if (widget.mediaType == CommandType.screenshot || 
          widget.mediaType == CommandType.frontCamera || 
          widget.mediaType == CommandType.rearCamera) {
        // Just load the image - handled by Image.network
        setState(() => _isLoading = false);
      } else if (widget.mediaType == CommandType.audio) {
        await _initializeAudio();
      } else if (widget.mediaType == CommandType.screenRecord) {
        await _initializeVideo();
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load media: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeAudio() async {
    _audioPlayer.onDurationChanged.listen((duration) {
      setState(() => _audioDuration = duration);
    });

    _audioPlayer.onPositionChanged.listen((position) {
      setState(() => _audioPosition = position);
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      setState(() => _isAudioPlaying = false);
    });

    await _audioPlayer.setSourceUrl(widget.mediaUrl);
    setState(() => _isLoading = false);
  }

  Future<void> _initializeVideo() async {
    _videoController = VideoPlayerController.networkUrl(Uri.parse(widget.mediaUrl));
    await _videoController!.initialize();
    setState(() {
      _isVideoInitialized = true;
      _isLoading = false;
    });
  }

  void _toggleAudio() async {
    if (_isAudioPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.resume();
    }
    setState(() => _isAudioPlaying = !_isAudioPlaying);
  }

  void _toggleVideo() {
    if (_videoController!.value.isPlaying) {
      _videoController!.pause();
    } else {
      _videoController!.play();
    }
    setState(() {});
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: AppTheme.headingSmall.copyWith(
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _buildBody(isDark),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                boxShadow: AppTheme.glowShadow(AppTheme.primaryLight, intensity: 0.2),
              ),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryLight),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Loading media...',
              style: AppTheme.bodyMedium.copyWith(
                color: isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface,
              ),
            ),
          ],
        ).animate().fadeIn(duration: 400.ms),
      );
    }

    if (_error != null) {
      return Center(
        child: AnimatedCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: AppTheme.errorColor,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'Error Loading Media',
                style: AppTheme.headingSmall.copyWith(
                  color: isDark ? AppTheme.darkOnBackground : AppTheme.lightOnBackground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: AppTheme.bodySmall.copyWith(
                  color: (isDark ? AppTheme.darkOnSurface : AppTheme.lightOnSurface)
                      .withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    switch (widget.mediaType) {
      case CommandType.screenshot:
      case CommandType.frontCamera:
      case CommandType.rearCamera:
        return _buildScreenshotViewer(isDark);
      case CommandType.audio:
        return _buildAudioPlayer(isDark);
      case CommandType.screenRecord:
        return _buildVideoPlayer(isDark);
      case CommandType.location:
        return const SizedBox.shrink();
    }
  }

  Widget _buildScreenshotViewer(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AnimatedCard(
          padding: EdgeInsets.zero,
          borderRadius: AppTheme.radiusLarge,
          glowColor: AppTheme.primaryLight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                widget.mediaUrl,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    height: 300,
                    alignment: Alignment.center,
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryLight),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 300,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_rounded,
                          size: 48,
                          color: AppTheme.errorColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Failed to load image',
                          style: AppTheme.bodyMedium.copyWith(
                            color: isDark
                                ? AppTheme.darkOnSurface
                                : AppTheme.lightOnSurface,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)),
      ),
    );
  }

  Widget _buildAudioPlayer(bool isDark) {
    final progress = _audioDuration.inMilliseconds > 0
        ? _audioPosition.inMilliseconds / _audioDuration.inMilliseconds
        : 0.0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AnimatedCard(
          padding: const EdgeInsets.all(32),
          glowColor: AppTheme.warningColor,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Audio wave animation
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  boxShadow: _isAudioPlaying
                      ? AppTheme.glowShadow(AppTheme.warningColor, intensity: 0.4)
                      : null,
                ),
                child: Icon(
                  _isAudioPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                  size: 60,
                  color: AppTheme.warningColor,
                ),
              )
                  .animate(target: _isAudioPlaying ? 1 : 0)
                  .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1))
                  .then()
                  .scale(begin: const Offset(1.1, 1.1), end: const Offset(1, 1)),

              const SizedBox(height: 32),

              // Progress bar
              Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.warningColor),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(_audioPosition),
                        style: AppTheme.bodySmall.copyWith(
                          color: (isDark
                                  ? AppTheme.darkOnSurface
                                  : AppTheme.lightOnSurface)
                              .withValues(alpha: 0.7),
                        ),
                      ),
                      Text(
                        _formatDuration(_audioDuration),
                        style: AppTheme.bodySmall.copyWith(
                          color: (isDark
                                  ? AppTheme.darkOnSurface
                                  : AppTheme.lightOnSurface)
                              .withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Play/Pause button
              GlowingButton(
                text: _isAudioPlaying ? 'Pause' : 'Play',
                icon: _isAudioPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                onPressed: _toggleAudio,
                glowColor: AppTheme.warningColor,
                width: 160,
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms),
      ),
    );
  }

  Widget _buildVideoPlayer(bool isDark) {
    if (!_isVideoInitialized || _videoController == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: AnimatedCard(
                padding: EdgeInsets.zero,
                borderRadius: AppTheme.radiusLarge,
                glowColor: AppTheme.errorColor,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                  child: AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio,
                    child: VideoPlayer(_videoController!),
                  ),
                ),
              ).animate().fadeIn(duration: 400.ms),
            ),
          ),
        ),

        // Video controls
        AnimatedCard(
          padding: const EdgeInsets.all(20),
          borderRadius: 0,
          enableGlow: false,
          child: Column(
            children: [
              // Progress bar
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: _videoController!,
                builder: (context, value, child) {
                  final progress = value.duration.inMilliseconds > 0
                      ? value.position.inMilliseconds / value.duration.inMilliseconds
                      : 0.0;
                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: (isDark ? Colors.white : Colors.black)
                              .withValues(alpha: 0.1),
                          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.errorColor),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(value.position),
                            style: AppTheme.bodySmall.copyWith(
                              color: (isDark
                                      ? AppTheme.darkOnSurface
                                      : AppTheme.lightOnSurface)
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          Text(
                            _formatDuration(value.duration),
                            style: AppTheme.bodySmall.copyWith(
                              color: (isDark
                                      ? AppTheme.darkOnSurface
                                      : AppTheme.lightOnSurface)
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 16),

              // Play/Pause button
              GlowingButton(
                text: _videoController!.value.isPlaying ? 'Pause' : 'Play',
                icon: _videoController!.value.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                onPressed: _toggleVideo,
                glowColor: AppTheme.errorColor,
                width: 160,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
