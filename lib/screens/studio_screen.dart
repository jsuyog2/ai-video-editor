import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/studio_models.dart';
import '../services/antigravity_service.dart';
import '../theme/design_tokens.dart';
import '../widgets/ambient_background.dart';
import '../widgets/antigravity_sheet.dart';
import '../widgets/captions_panel.dart';
import '../widgets/effects_panel.dart';
import '../widgets/glass_surface.dart';
import '../widgets/hero_preview.dart';

enum _StudioTab {
  create('Create', Icons.video_library_rounded),
  captions('Captions', Icons.closed_caption_rounded),
  effects('Effects', Icons.auto_fix_high_rounded);

  const _StudioTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final _service = AntigravityService();

  _StudioTab _tab = _StudioTab.create;
  VideoClipItem? _sampleVideo;
  final List<VideoClipItem> _relatedVideos = [];
  MatchMode _matchMode = MatchMode.cloneStyle;
  CaptionConfig _captions = const CaptionConfig();
  EffectsConfig _effects = const EffectsConfig();
  AntigravityConfig _agConfig = const AntigravityConfig();
  ServerHealth _health = const ServerHealth(
    connected: false,
    message: 'Not connected',
  );
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _loadInitialConfig();
  }

  Future<void> _loadInitialConfig() async {
    final loaded = await _service.loadConfig();
    if (!mounted) return;
    setState(() => _agConfig = loaded);
  }

  int _fileSize(String path) {
    try {
      return File(path).lengthSync();
    } catch (_) {
      return 0;
    }
  }

  Future<void> _pickSampleVideo() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.video);
      if (file == null || file.path == null) return;
      final path = file.path!;
      setState(() {
        _sampleVideo = VideoClipItem(
          id: 'sample_${DateTime.now().millisecondsSinceEpoch}',
          name: file.name,
          path: path,
          sizeBytes: _fileSize(path),
          isSample: true,
        );
      });
    } catch (e) {
      _showSnack('Could not pick sample video: $e');
    }
  }

  Future<void> _pickRelatedVideos() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.video);
      if (files.isEmpty) return;
      final added = <VideoClipItem>[];
      for (final file in files) {
        if (file.path == null) continue;
        final path = file.path!;
        added.add(
          VideoClipItem(
            id: 'clip_${DateTime.now().microsecondsSinceEpoch}_${added.length}',
            name: file.name,
            path: path,
            sizeBytes: _fileSize(path),
          ),
        );
      }
      if (added.isEmpty) return;
      setState(() => _relatedVideos.addAll(added));
    } catch (e) {
      _showSnack('Could not pick clips: $e');
    }
  }

  void _openAntigravitySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AntigravityConnectionSheet(
        initialConfig: _agConfig,
        service: _service,
        onSaved: (config, health) {
          setState(() {
            _agConfig = config;
            _health = health;
          });
        },
      ),
    );
  }

  void _startGeneration() {
    if (_isGenerating) return;
    setState(() => _isGenerating = true);

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => _GenerationProgressSheet(
        stream: _service.generateVideo(
          config: _agConfig,
          isConnected: _health.connected,
          sampleVideo: _sampleVideo,
          relatedVideos: _relatedVideos,
          matchMode: _matchMode,
          captions: _captions,
          effects: _effects,
        ),
        accentColor: _effects.lut.secondaryGlow,
        onDone: () {
          if (mounted) {
            setState(() => _isGenerating = false);
          }
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTypography.bodyMedium.copyWith(color: Colors.white)),
        backgroundColor: AppColors.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.r16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lut = _effects.lut;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: AmbientBackground(
        primaryGlow: lut.primaryGlow,
        secondaryGlow: lut.secondaryGlow,
        accentGlow: lut.accentGlow,
        intensity: _effects.ambientGlow,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.only(bottom: 120 + bottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeroPreview(
                    sampleVideo: _sampleVideo,
                    relatedCount: _relatedVideos.length,
                    matchMode: _matchMode,
                    captions: _captions,
                    effects: _effects,
                    isConnected: _health.connected,
                    onConnectTap: _openAntigravitySheet,
                    onPickSampleTap: _pickSampleVideo,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 8-point grid segmented glass navigation
                        GlassCard(
                          padding: const EdgeInsets.all(AppSpacing.x05),
                          borderRadius: AppRadii.pill,
                          child: Row(
                            children: [
                              for (final tab in _StudioTab.values)
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => _tab = tab),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 220),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppSpacing.x1 + 2,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: AppRadii.pill,
                                        gradient: _tab == tab
                                            ? LinearGradient(
                                                colors: [
                                                  lut.primaryGlow.withValues(alpha: 0.72),
                                                  lut.secondaryGlow.withValues(alpha: 0.56),
                                                ],
                                              )
                                            : null,
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            tab.icon,
                                            size: 16,
                                            color: _tab == tab
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            tab.label,
                                            style: AppTypography.labelLarge.copyWith(
                                              color: _tab == tab
                                                  ? Colors.white
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.x3),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          child: switch (_tab) {
                            _StudioTab.create => _buildCreateTab(lut),
                            _StudioTab.captions => CaptionsPanel(
                                key: const ValueKey('captions'),
                                config: _captions,
                                onChanged: (c) => setState(() => _captions = c),
                              ),
                            _StudioTab.effects => EffectsPanel(
                                key: const ValueKey('effects'),
                                config: _effects,
                                onChanged: (e) => setState(() => _effects = e),
                              ),
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Floating layered-glass bottom dock with primary Generate CTA
            Positioned(
              left: AppSpacing.x2,
              right: AppSpacing.x2,
              bottom: bottomPadding + AppSpacing.x2,
              child: GlassCard(
                padding: const EdgeInsets.all(AppSpacing.x1),
                borderRadius: AppRadii.pill,
                elevated: true,
                blur: 24,
                child: Row(
                  children: [
                    const SizedBox(width: AppSpacing.x1),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _health.connected
                                ? 'Antigravity Ready'
                                : 'Local Preview Mode',
                            style: AppTypography.labelLarge,
                          ),
                          Text(
                            _sampleVideo == null
                                ? 'Add sample & clips to start'
                                : '${_relatedVideos.length} clip${_relatedVideos.length == 1 ? '' : 's'} · ${_matchMode.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x1),
                    GestureDetector(
                      onTap: _isGenerating ? null : _startGeneration,
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x3),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.pill,
                          gradient: LinearGradient(
                            colors: [lut.primaryGlow, lut.secondaryGlow],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: lut.primaryGlow.withValues(alpha: 0.45),
                              blurRadius: 18,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            const SizedBox(width: AppSpacing.x1),
                            Text(
                              'Generate',
                              style: AppTypography.titleMedium.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateTab(ColorLut lut) {
    return Column(
      key: const ValueKey('create'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '1 · SAMPLE VIDEO (STYLE REFERENCE)',
          style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
        ),
        const SizedBox(height: AppSpacing.x1),
        GlassCard(
          onTap: _pickSampleVideo,
          elevated: _sampleVideo != null,
          borderColor: _sampleVideo != null
              ? lut.secondaryGlow.withValues(alpha: 0.65)
              : AppColors.glassBorder,
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.r16,
                  gradient: LinearGradient(
                    colors: [
                      lut.primaryGlow.withValues(alpha: 0.45),
                      lut.secondaryGlow.withValues(alpha: 0.35),
                    ],
                  ),
                ),
                child: Icon(
                  _sampleVideo == null
                      ? Icons.add_photo_alternate_rounded
                      : Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _sampleVideo?.name ?? 'Upload Sample Video',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _sampleVideo == null
                          ? 'We clone its cuts, pace, color tone & captions'
                          : '${_sampleVideo!.formattedSize} · Ready for style analysis',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x3),
        Row(
          children: [
            Text(
              '2 · RELATED VIDEOS',
              style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
            ),
            const Spacer(),
            Text(
              '${_relatedVideos.length} added',
              style: AppTypography.labelSmall.copyWith(color: lut.secondaryGlow),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x1),
        GlassCard(
          onTap: _pickRelatedVideos,
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.r16,
                  color: Colors.white.withValues(alpha: 0.08),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: const Icon(
                  Icons.video_call_rounded,
                  color: AppColors.cyan,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Add Related Clips', style: AppTypography.titleMedium),
                    SizedBox(height: 2),
                    Text(
                      'Select one or multiple videos from your phone',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.add_rounded, color: AppColors.textPrimary),
            ],
          ),
        ),
        if (_relatedVideos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x1),
          for (var i = 0; i < _relatedVideos.length; i++) ...[
            GlassCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x2,
                vertical: AppSpacing.x1,
              ),
              borderRadius: AppRadii.r16,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.r8,
                      color: lut.primaryGlow.withValues(alpha: 0.24),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AppTypography.labelLarge.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _relatedVideos[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          _relatedVideos[i].formattedSize,
                          style: AppTypography.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.textTertiary,
                    onPressed: () {
                      setState(() => _relatedVideos.removeAt(i));
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x1),
          ],
        ],
        const SizedBox(height: AppSpacing.x3),
        Text(
          '3 · MATCH MODE',
          style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
        ),
        const SizedBox(height: AppSpacing.x1),
        for (final mode in MatchMode.values) ...[
          GlassCard(
            onTap: () => setState(() => _matchMode = mode),
            padding: const EdgeInsets.all(AppSpacing.x2),
            borderRadius: AppRadii.r16,
            elevated: _matchMode == mode,
            borderColor: _matchMode == mode
                ? lut.secondaryGlow.withValues(alpha: 0.72)
                : AppColors.glassBorder,
            child: Row(
              children: [
                Icon(
                  _matchMode == mode
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: _matchMode == mode
                      ? lut.secondaryGlow
                      : AppColors.textTertiary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(mode.title, style: AppTypography.titleMedium),
                      const SizedBox(height: 2),
                      Text(mode.subtitle, style: AppTypography.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x1),
        ],
        const SizedBox(height: AppSpacing.x2),
        GlassCard(
          onTap: _openAntigravitySheet,
          borderRadius: AppRadii.r16,
          child: Row(
            children: [
              Icon(
                Icons.hub_rounded,
                color: _health.connected ? AppColors.emerald : AppColors.violet,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _health.connected
                          ? 'Connected to Antigravity'
                          : 'Connect to Antigravity',
                      style: AppTypography.titleMedium,
                    ),
                    Text(
                      _health.connected
                          ? _agConfig.serverUrl
                          : 'Render with HyperFrames, Whisper & Demucs',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.tune_rounded, color: AppColors.textSecondary, size: 20),
            ],
          ),
        ),
      ],
    );
  }
}

class _GenerationProgressSheet extends StatelessWidget {
  const _GenerationProgressSheet({
    required this.stream,
    required this.accentColor,
    required this.onDone,
  });

  final Stream<GenerationStepUpdate> stream;
  final Color accentColor;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.x3,
        AppSpacing.x3,
        AppSpacing.x3,
        AppSpacing.x3 + bottomPadding,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceBase.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: const Border(top: BorderSide(color: AppColors.glassBorderStrong)),
      ),
      child: StreamBuilder<GenerationStepUpdate>(
        stream: stream,
        builder: (context, snapshot) {
          final update = snapshot.data ??
              const GenerationStepUpdate(
                stage: 'Starting pipeline…',
                detail: 'Preparing sample & related clips',
                progress: 0.08,
              );

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    update.isComplete
                        ? Icons.check_circle_rounded
                        : Icons.auto_awesome_rounded,
                    color: update.isComplete ? AppColors.emerald : accentColor,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.x1),
                  Expanded(
                    child: Text(update.stage, style: AppTypography.headlineLarge),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(update.detail, style: AppTypography.bodyLarge),
              const SizedBox(height: AppSpacing.x2),
              ClipRRect(
                borderRadius: AppRadii.pill,
                child: LinearProgressIndicator(
                  value: update.progress,
                  minHeight: 8,
                  backgroundColor: Colors.white12,
                  color: update.isComplete ? AppColors.emerald : accentColor,
                ),
              ),
              if (update.outputHint != null) ...[
                const SizedBox(height: AppSpacing.x2),
                Text(
                  update.outputHint!,
                  style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: AppSpacing.x3),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: update.isComplete ? onDone : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.violet,
                    shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
                  ),
                  child: Text(
                    update.isComplete ? 'Done' : 'Processing…',
                    style: AppTypography.titleMedium,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
