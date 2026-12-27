import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../models/studio_models.dart';
import '../theme/design_tokens.dart';
import 'glass_surface.dart';

/// Full-bleed hero viewport with strictly separated vertical zones so the
/// animated caption overlay NEVER overlaps the headline, badges, or buttons.
class HeroPreview extends StatefulWidget {
  const HeroPreview({
    super.key,
    required this.project,
    required this.isConnected,
    required this.onProjectsTap,
    required this.onConnectTap,
    required this.onQuickUploadTap,
  });

  final StudioProject project;
  final bool isConnected;
  final VoidCallback onProjectsTap;
  final VoidCallback onConnectTap;
  final VoidCallback onQuickUploadTap;

  @override
  State<HeroPreview> createState() => _HeroPreviewState();
}

class _HeroPreviewState extends State<HeroPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  VideoPlayerController? _videoController;
  bool _isPlaying = true;
  String? _loadedPath;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _syncVideoController();
  }

  @override
  void didUpdateWidget(covariant HeroPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.sampleVideo?.path != widget.project.sampleVideo?.path ||
        oldWidget.project.mode != widget.project.mode) {
      _syncVideoController();
    }
  }

  Future<void> _syncVideoController() async {
    final path = widget.project.mode == CreationMode.sampleVideo
        ? widget.project.sampleVideo?.path
        : null;
    if (path == _loadedPath) return;

    await _videoController?.dispose();
    _videoController = null;
    _loadedPath = path;

    if (path == null) {
      if (mounted) setState(() {});
      return;
    }

    try {
      final file = File(path);
      if (!file.existsSync()) return;
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (_isPlaying) await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _videoController = controller);
    } catch (_) {
      if (mounted) setState(() => _videoController = null);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _anim.repeat();
        _videoController?.play();
      } else {
        _anim.stop();
        _videoController?.pause();
      }
    });
  }

  String _heroEyebrow() {
    return switch (widget.project.mode) {
      CreationMode.sampleVideo => widget.project.sampleVideo == null
          ? 'SAMPLE VIDEO STUDIO'
          : 'SAMPLE · ${widget.project.matchMode.title.toUpperCase()}',
      CreationMode.imagesToVideo =>
        'IMAGES TO VIDEO · ${widget.project.aspectRatio}',
      CreationMode.promptOnly =>
        'PROMPT TO VIDEO · ${widget.project.aspectRatio}',
    };
  }

  String _heroTitle() {
    return switch (widget.project.mode) {
      CreationMode.sampleVideo => widget.project.sampleVideo?.name ??
          'Make any clip\nlook like your sample.',
      CreationMode.imagesToVideo => widget.project.images.isEmpty
          ? 'Animate photos\nwith AI motion.'
          : '${widget.project.images.length} image${widget.project.images.length == 1 ? '' : 's'} ready',
      CreationMode.promptOnly => widget.project.prompt.trim().isEmpty
          ? 'Describe your video\nin one prompt.'
          : widget.project.prompt.trim(),
    };
  }

  String _assetCountLabel() {
    return switch (widget.project.mode) {
      CreationMode.sampleVideo =>
        '${widget.project.relatedVideos.length} clip${widget.project.relatedVideos.length == 1 ? '' : 's'}',
      CreationMode.imagesToVideo =>
        '${widget.project.images.length} photo${widget.project.images.length == 1 ? '' : 's'}',
      CreationMode.promptOnly => '${widget.project.durationSec}s',
    };
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final lut = widget.project.effects.lut;
    final hasImage = widget.project.mode == CreationMode.imagesToVideo &&
        widget.project.images.isNotEmpty &&
        File(widget.project.images.first.path).existsSync();

    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          // 1. Full-bleed background visual (video, first image, or ambient motion)
          Positioned.fill(
            child: _videoController != null &&
                    _videoController!.value.isInitialized
                ? FittedBox(
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: _videoController!.value.size.width,
                      height: _videoController!.value.size.height,
                      child: VideoPlayer(_videoController!),
                    ),
                  )
                : hasImage
                    ? Image.file(
                        File(widget.project.images.first.path),
                        fit: BoxFit.cover,
                      )
                    : AnimatedBuilder(
                        animation: _anim,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _HeroMotionPainter(
                              progress: _anim.value,
                              primary: lut.primaryGlow,
                              secondary: lut.secondaryGlow,
                              accent: lut.accentGlow,
                              beatShake: widget.project.effects.beatShake,
                            ),
                          );
                        },
                      ),
          ),

          // 2. Smooth scrim fading into obsidian canvas
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.30, 0.68, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.45),
                    Colors.transparent,
                    AppColors.canvas.withValues(
                      alpha: 0.48 + widget.project.effects.vignette * 0.30,
                    ),
                    AppColors.canvas,
                  ],
                ),
              ),
            ),
          ),

          // 3. Optional chromatic split edge tint
          if (widget.project.effects.chromaticSplit)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.cyan.withValues(alpha: 0.14),
                        Colors.transparent,
                        AppColors.coral.withValues(alpha: 0.14),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 4. Non-overlapping Column layout: Header -> Caption Stage -> Headline & Controls
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.x2,
              topPadding + AppSpacing.x1,
              AppSpacing.x2,
              AppSpacing.x2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Uniform 40px-tall glass header bar
                Row(
                  children: [
                    GlassPill(
                      onTap: widget.onProjectsTap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x1 + 4,
                      ),
                      child: SizedBox(
                        height: 40,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [lut.primaryGlow, lut.secondaryGlow],
                                ),
                              ),
                              child: const Icon(
                                Icons.folder_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x1),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 118),
                              child: Text(
                                widget.project.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelLarge,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    GlassPill(
                      onTap: widget.onConnectTap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x1 + 6,
                      ),
                      color: widget.isConnected
                          ? AppColors.emerald.withValues(alpha: 0.16)
                          : AppColors.glassFillMid,
                      borderColor: widget.isConnected
                          ? AppColors.emerald.withValues(alpha: 0.45)
                          : AppColors.glassBorder,
                      child: SizedBox(
                        height: 40,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: widget.isConnected
                                    ? AppColors.emerald
                                    : AppColors.amber,
                                boxShadow: [
                                  BoxShadow(
                                    color: (widget.isConnected
                                            ? AppColors.emerald
                                            : AppColors.amber)
                                        .withValues(alpha: 0.7),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x1),
                            Text(
                              widget.isConnected ? 'Live' : 'Connect Host',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textPrimary,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Dedicated Caption Preview Stage (never collides with title or buttons)
                SizedBox(
                  height: 156,
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x1,
                      vertical: AppSpacing.x2,
                    ),
                    child: widget.project.captions.enabled
                        ? AnimatedBuilder(
                            animation: _anim,
                            builder: (context, _) {
                              return _LiveCaptionOverlay(
                                config: widget.project.captions,
                                progress: _anim.value,
                              );
                            },
                          )
                        : const SizedBox.shrink(),
                  ),
                ),

                // Hero headline + right-aligned 40x40 action controls
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _heroEyebrow(),
                            style: AppTypography.labelSmall.copyWith(
                              color: lut.secondaryGlow,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.x05),
                          Text(
                            _heroTitle(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.displayMedium,
                          ),
                          const SizedBox(height: AppSpacing.x1 + 4),
                          Wrap(
                            spacing: AppSpacing.x1,
                            runSpacing: AppSpacing.x1,
                            children: [
                              _HeroMetaBadge(
                                icon: widget.project.mode.icon,
                                label: _assetCountLabel(),
                              ),
                              _HeroMetaBadge(
                                icon: Icons.subtitles_rounded,
                                label: widget.project.captions.enabled
                                    ? widget.project.captions.style.label
                                    : 'No Captions',
                              ),
                              _HeroMetaBadge(
                                icon: widget.project.effects.transition.icon,
                                label: widget.project.effects.lut.label,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.project.mode != CreationMode.promptOnly) ...[
                          GlassPill(
                            onTap: widget.onQuickUploadTap,
                            padding: EdgeInsets.zero,
                            child: const SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.upload_rounded,
                                size: 20,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.x1),
                        ],
                        GlassPill(
                          onTap: _togglePlay,
                          padding: EdgeInsets.zero,
                          color: lut.primaryGlow.withValues(alpha: 0.30),
                          borderColor: lut.primaryGlow.withValues(alpha: 0.55),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaBadge extends StatelessWidget {
  const _HeroMetaBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GlassPill(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x1 + 2,
        vertical: AppSpacing.x05 + 1,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textPrimary,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveCaptionOverlay extends StatelessWidget {
  const _LiveCaptionOverlay({
    required this.config,
    required this.progress,
  });

  final CaptionConfig config;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final words = config.sampleText
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const SizedBox.shrink();

    final activeIdx = (progress * words.length).floor() % words.length;
    final align = switch (config.position) {
      CaptionPosition.top => Alignment.topCenter,
      CaptionPosition.center => Alignment.center,
      CaptionPosition.bottom => Alignment.bottomCenter,
    };

    final fontSize = (16.0 * config.fontScale).clamp(12.0, 22.0);

    Widget captionContent;
    if (config.style == CaptionStyle.typewriter) {
      final shown = words.take(activeIdx + 1).join(' ');
      captionContent = Text(
        '${shown}_',
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: AppColors.textPrimary,
          shadows: [
            Shadow(
              color: config.highlightColor.withValues(alpha: 0.6),
              blurRadius: 12,
            ),
          ],
        ),
      );
    } else {
      captionContent = Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          for (var i = 0; i < words.length; i++)
            _buildWord(words[i], i == activeIdx, fontSize),
        ],
      );
    }

    if (config.style == CaptionStyle.glassPill) {
      captionContent = GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x2,
          vertical: AppSpacing.x1,
        ),
        borderRadius: AppRadii.pill,
        elevated: true,
        child: captionContent,
      );
    }

    return Align(alignment: align, child: captionContent);
  }

  Widget _buildWord(String word, bool isActive, double fontSize) {
    final highlight = config.wordByWord && isActive;
    final isNeon = config.style == CaptionStyle.neonGlow;
    final isImpact = config.style == CaptionStyle.hormoziBold;
    final isPop = config.style == CaptionStyle.kineticPop;

    final scale = highlight && (isPop || isImpact) ? 1.1 : 1.0;

    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 140),
      child: Container(
        padding: highlight && isImpact
            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
            : EdgeInsets.zero,
        decoration: highlight && isImpact
            ? BoxDecoration(
                color: config.highlightColor,
                borderRadius: AppRadii.r8,
              )
            : null,
        child: Text(
          isImpact ? word.toUpperCase() : word,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isImpact || isPop ? FontWeight.w900 : FontWeight.w700,
            color: highlight
                ? (isImpact ? Colors.black : config.highlightColor)
                : AppColors.textPrimary.withValues(
                    alpha: config.style == CaptionStyle.minimalFade && !isActive
                        ? 0.6
                        : 1.0,
                  ),
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.72),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
              if (highlight && isNeon)
                Shadow(
                  color: config.highlightColor.withValues(alpha: 0.9),
                  blurRadius: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMotionPainter extends CustomPainter {
  _HeroMotionPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.beatShake,
  });

  final double progress;
  final Color primary;
  final Color secondary;
  final Color accent;
  final bool beatShake;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = progress * math.pi * 2;
    final pulse = beatShake
        ? math.pow((math.sin(phase * 2) + 1) / 2, 4).toDouble()
        : 0.0;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(AppColors.canvas, primary, 0.34 + pulse * 0.1)!,
            AppColors.surfaceBase,
            Color.lerp(AppColors.canvas, secondary, 0.28)!,
          ],
        ).createShader(Offset.zero & size),
    );

    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.10 + pulse * 0.06),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

    final shift = math.sin(phase) * w * 0.12;
    final beamPath = Path()
      ..moveTo(w * 0.15 + shift, 0)
      ..lineTo(w * 0.45 + shift, 0)
      ..lineTo(w * 0.72 + shift, h)
      ..lineTo(w * 0.34 + shift, h)
      ..close();
    canvas.drawPath(beamPath, beamPaint);

    final center = Offset(w * 0.5, h * 0.40);
    for (var i = 0; i < 3; i++) {
      final radius = (w * (0.18 + i * 0.13)) *
          (1 + 0.04 * math.sin(phase + i) + pulse * 0.03);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (i == 0 ? secondary : (i == 1 ? primary : accent))
            .withValues(alpha: 0.24 - i * 0.05);
      canvas.drawCircle(center, radius, ringPaint);
    }

    final orbRect = Rect.fromCircle(
      center: Offset(w * (0.68 + 0.1 * math.cos(phase)), h * 0.26),
      radius: w * 0.42,
    );
    canvas.drawCircle(
      orbRect.center,
      orbRect.width / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.26 + pulse * 0.08),
            Colors.transparent,
          ],
        ).createShader(orbRect),
    );
  }

  @override
  bool shouldRepaint(covariant _HeroMotionPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.accent != accent ||
        oldDelegate.beatShake != beatShake;
  }
}
