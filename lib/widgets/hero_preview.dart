import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../models/studio_models.dart';
import '../theme/design_tokens.dart';
import 'glass_surface.dart';

/// Full-bleed hero viewport that bleeds behind the status bar and top glass
/// header. Plays the uploaded sample video when available, or renders a live
/// ambient motion preview with animated captions and FX overlays.
class HeroPreview extends StatefulWidget {
  const HeroPreview({
    super.key,
    required this.sampleVideo,
    required this.relatedCount,
    required this.matchMode,
    required this.captions,
    required this.effects,
    required this.isConnected,
    required this.onConnectTap,
    required this.onPickSampleTap,
  });

  final VideoClipItem? sampleVideo;
  final int relatedCount;
  final MatchMode matchMode;
  final CaptionConfig captions;
  final EffectsConfig effects;
  final bool isConnected;
  final VoidCallback onConnectTap;
  final VoidCallback onPickSampleTap;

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
    if (oldWidget.sampleVideo?.path != widget.sampleVideo?.path) {
      _syncVideoController();
    }
  }

  Future<void> _syncVideoController() async {
    final path = widget.sampleVideo?.path;
    if (path == null || path == _loadedPath) return;

    await _videoController?.dispose();
    _videoController = null;
    _loadedPath = path;

    try {
      final file = File(path);
      if (!file.existsSync()) return;
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (_isPlaying) {
        await controller.play();
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _videoController = controller);
    } catch (_) {
      // Fallback cleanly to animated preview canvas if codec/path unsupported.
      if (mounted) {
        setState(() => _videoController = null);
      }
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

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final screenHeight = MediaQuery.of(context).size.height;
    final heroHeight = (screenHeight * 0.44).clamp(320.0, 424.0);
    final lut = widget.effects.lut;

    return SizedBox(
      height: heroHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Live Video or Dynamic Motion Graphics Backdrop
          if (_videoController != null && _videoController!.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: _videoController!.value.size.width,
                height: _videoController!.value.size.height,
                child: VideoPlayer(_videoController!),
              ),
            )
          else
            AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                return CustomPaint(
                  painter: _HeroMotionPainter(
                    progress: _anim.value,
                    primary: lut.primaryGlow,
                    secondary: lut.secondaryGlow,
                    accent: lut.accentGlow,
                    transition: widget.effects.transition,
                    beatShake: widget.effects.beatShake,
                  ),
                );
              },
            ),

          // 2. Vignette & bottom fade into app canvas for crisp visual hierarchy
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.28, 0.68, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.48),
                  Colors.transparent,
                  AppColors.canvas.withValues(alpha: 0.35 + widget.effects.vignette * 0.35),
                  AppColors.canvas,
                ],
              ),
            ),
          ),

          // 3. Subtle chromatic split edge tint when enabled
          if (widget.effects.chromaticSplit)
            IgnorePointer(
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

          // 4. Live animated captions preview
          if (widget.captions.enabled)
            Positioned.fill(
              top: topPadding + AppSpacing.x7,
              bottom: AppSpacing.x8 + AppSpacing.x2,
              left: AppSpacing.x3,
              right: AppSpacing.x3,
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) {
                  return _LiveCaptionOverlay(
                    config: widget.captions,
                    progress: _anim.value,
                  );
                },
              ),
            ),

          // 5. Floating top glass header
          Positioned(
            top: topPadding + AppSpacing.x1,
            left: AppSpacing.x2,
            right: AppSpacing.x2,
            child: Row(
              children: [
                GlassPill(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2,
                    vertical: AppSpacing.x1,
                  ),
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
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x1),
                      const Text(
                        'FrameFlow',
                        style: AppTypography.labelLarge,
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GlassPill(
                  onTap: widget.onConnectTap,
                  color: widget.isConnected
                      ? AppColors.emerald.withValues(alpha: 0.16)
                      : AppColors.glassFillMid,
                  borderColor: widget.isConnected
                      ? AppColors.emerald.withValues(alpha: 0.45)
                      : AppColors.glassBorder,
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
                        widget.isConnected ? 'Antigravity Live' : 'Connect Host',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textPrimary,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 6. Hero copy & primary quick controls anchored cleanly on the 8-pt grid
          Positioned(
            left: AppSpacing.x2,
            right: AppSpacing.x2,
            bottom: AppSpacing.x2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.sampleVideo == null
                            ? 'STYLE REPLICATION STUDIO'
                            : 'SAMPLE LOADED · ${widget.matchMode.title.toUpperCase()}',
                        style: AppTypography.labelSmall.copyWith(
                          color: lut.secondaryGlow,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x05),
                      Text(
                        widget.sampleVideo == null
                            ? 'Make any clip\nlook like your sample.'
                            : widget.sampleVideo!.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.displayMedium,
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Wrap(
                        spacing: AppSpacing.x1,
                        runSpacing: AppSpacing.x1,
                        children: [
                          _HeroMetaBadge(
                            icon: Icons.layers_rounded,
                            label: '${widget.relatedCount} clip${widget.relatedCount == 1 ? '' : 's'}',
                          ),
                          _HeroMetaBadge(
                            icon: Icons.subtitles_rounded,
                            label: widget.captions.enabled
                                ? widget.captions.style.label
                                : 'No Captions',
                          ),
                          _HeroMetaBadge(
                            icon: widget.effects.transition.icon,
                            label: widget.effects.lut.label,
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
                    GlassPill(
                      onTap: widget.onPickSampleTap,
                      padding: const EdgeInsets.all(AppSpacing.x1 + 2),
                      child: const Icon(
                        Icons.upload_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    GlassPill(
                      onTap: _togglePlay,
                      padding: const EdgeInsets.all(AppSpacing.x1 + 2),
                      color: lut.primaryGlow.withValues(alpha: 0.28),
                      borderColor: lut.primaryGlow.withValues(alpha: 0.55),
                      child: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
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

    final fontSize = (18.0 * config.fontScale).clamp(13.0, 28.0);

    Widget captionContent;
    if (config.style == CaptionStyle.typewriter) {
      final shown = words.take(activeIdx + 1).join(' ');
      captionContent = Text(
        '${shown}_',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: AppColors.textPrimary,
          shadows: [
            Shadow(color: config.highlightColor.withValues(alpha: 0.6), blurRadius: 12),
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

    final scale = highlight && (isPop || isImpact) ? 1.12 : 1.0;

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
    required this.transition,
    required this.beatShake,
  });

  final double progress;
  final Color primary;
  final Color secondary;
  final Color accent;
  final TransitionPreset transition;
  final bool beatShake;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = progress * math.pi * 2;
    final pulse = beatShake ? math.pow((math.sin(phase * 2) + 1) / 2, 4).toDouble() : 0.0;

    // Base rich gradient canvas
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

    // Subtle diagonal light beams simulating cinematic studio lighting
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

    // Ambient geometric glass rings inspired by HyperFrames keyframes
    final center = Offset(w * 0.5, h * 0.44);
    for (var i = 0; i < 3; i++) {
      final radius = (w * (0.20 + i * 0.14)) * (1 + 0.04 * math.sin(phase + i) + pulse * 0.03);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = (i == 0 ? secondary : (i == 1 ? primary : accent))
            .withValues(alpha: 0.24 - i * 0.05);
      canvas.drawCircle(center, radius, ringPaint);
    }

    // Subtle horizon glow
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
