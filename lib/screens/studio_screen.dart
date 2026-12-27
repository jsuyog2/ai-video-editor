import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../models/studio_models.dart';
import '../services/antigravity_service.dart';
import '../theme/design_tokens.dart';
import '../widgets/ambient_background.dart';
import '../widgets/antigravity_sheet.dart';
import '../widgets/captions_panel.dart';
import '../widgets/effects_panel.dart';
import '../widgets/glass_surface.dart';
import '../widgets/hero_preview.dart';
import '../widgets/projects_sheet.dart';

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
  final _promptController = TextEditingController();

  _StudioTab _tab = _StudioTab.create;
  List<StudioProject> _projects = [
    StudioProject(
      id: 'proj_initial',
      name: 'First Reel',
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    ),
  ];
  String _activeProjectId = 'proj_initial';
  AntigravityConfig _agConfig = const AntigravityConfig();
  ServerHealth _health = const ServerHealth(
    connected: false,
    message: 'Not connected',
  );
  bool _isGenerating = false;

  static const _promptIdeas = <String>[
    'Cinematic neon city night montage with fast beat cuts',
    'Minimal luxury product launch reveal with soft glass glow',
    'High-energy travel highlights with kinetic bold captions',
    'Motivational sunrise reel with slow zoom & warm tones',
  ];

  static const _ratios = <String>['9:16', '16:9', '1:1'];
  static const _durations = <int>[10, 15, 30, 60];

  StudioProject get _activeProject {
    return _projects.firstWhere(
      (p) => p.id == _activeProjectId,
      orElse: () => _projects.first,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialState() async {
    final config = await _service.loadConfig();
    final (projects, activeId) = await _service.loadProjects();
    if (!mounted) return;
    setState(() {
      _agConfig = config;
      _projects = projects;
      _activeProjectId = activeId;
      _promptController.text = _activeProject.prompt;
    });
  }

  void _updateActiveProject(StudioProject updated) {
    final next = _projects
        .map((p) => p.id == _activeProjectId ? updated : p)
        .toList();
    setState(() => _projects = next);
    _service.saveProjects(next, _activeProjectId);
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
      _updateActiveProject(
        _activeProject.copyWith(
          sampleVideo: MediaItem(
            id: 'sample_${DateTime.now().millisecondsSinceEpoch}',
            name: file.name,
            path: path,
            sizeBytes: _fileSize(path),
            isSample: true,
          ),
        ),
      );
    } catch (e) {
      _showSnack('Could not pick sample video: $e');
    }
  }

  Future<void> _pickRelatedVideos() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.video);
      if (files.isEmpty) return;
      final added = <MediaItem>[];
      for (final file in files) {
        if (file.path == null) continue;
        final path = file.path!;
        added.add(
          MediaItem(
            id: 'clip_${DateTime.now().microsecondsSinceEpoch}_${added.length}',
            name: file.name,
            path: path,
            sizeBytes: _fileSize(path),
          ),
        );
      }
      if (added.isEmpty) return;
      _updateActiveProject(
        _activeProject.copyWith(
          relatedVideos: [..._activeProject.relatedVideos, ...added],
        ),
      );
    } catch (e) {
      _showSnack('Could not pick clips: $e');
    }
  }

  Future<void> _pickImages() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty) return;
      final added = <MediaItem>[];
      for (final file in files) {
        if (file.path == null) continue;
        final path = file.path!;
        added.add(
          MediaItem(
            id: 'img_${DateTime.now().microsecondsSinceEpoch}_${added.length}',
            name: file.name,
            path: path,
            sizeBytes: _fileSize(path),
            isImage: true,
          ),
        );
      }
      if (added.isEmpty) return;
      _updateActiveProject(
        _activeProject.copyWith(
          images: [..._activeProject.images, ...added],
        ),
      );
    } catch (e) {
      _showSnack('Could not pick images: $e');
    }
  }

  void _openProjectsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProjectsSheet(
        projects: _projects,
        activeProjectId: _activeProjectId,
        onSelect: (id) {
          setState(() {
            _activeProjectId = id;
            _promptController.text = _activeProject.prompt;
          });
          _service.saveProjects(_projects, id);
        },
        onCreate: (name, mode) {
          final created = StudioProject(
            id: 'proj_${DateTime.now().millisecondsSinceEpoch}',
            name: name,
            createdAtMs: DateTime.now().millisecondsSinceEpoch,
            mode: mode,
          );
          final next = [created, ..._projects];
          setState(() {
            _projects = next;
            _activeProjectId = created.id;
            _promptController.text = '';
          });
          _service.saveProjects(next, created.id);
        },
        onDelete: (id) {
          if (_projects.length <= 1) return;
          final next = _projects.where((p) => p.id != id).toList();
          final nextActive =
              _activeProjectId == id ? next.first.id : _activeProjectId;
          setState(() {
            _projects = next;
            _activeProjectId = nextActive;
            _promptController.text = _activeProject.prompt;
          });
          _service.saveProjects(next, nextActive);
        },
      ),
    );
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
          project: _activeProject,
        ),
        accentColor: _activeProject.effects.lut.secondaryGlow,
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
        content: Text(
          message,
          style: AppTypography.bodyMedium.copyWith(color: Colors.white),
        ),
        backgroundColor: AppColors.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.r16),
      ),
    );
  }

  String _dockSummary(StudioProject project) {
    return switch (project.mode) {
      CreationMode.sampleVideo => project.sampleVideo == null
          ? 'Sample mode · Add clips'
          : '${project.relatedVideos.length} clip${project.relatedVideos.length == 1 ? '' : 's'} · ${project.matchMode.title}',
      CreationMode.imagesToVideo =>
        '${project.images.length} image${project.images.length == 1 ? '' : 's'} · ${project.aspectRatio}',
      CreationMode.promptOnly =>
        'Prompt · ${project.aspectRatio} · ${project.durationSec}s',
    };
  }

  @override
  Widget build(BuildContext context) {
    final project = _activeProject;
    final lut = project.effects.lut;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: AmbientBackground(
        primaryGlow: lut.primaryGlow,
        secondaryGlow: lut.secondaryGlow,
        accentGlow: lut.accentGlow,
        intensity: project.effects.ambientGlow,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.only(bottom: 120 + bottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeroPreview(
                    project: project,
                    isConnected: _health.connected,
                    onProjectsTap: _openProjectsSheet,
                    onConnectTap: _openAntigravitySheet,
                    onQuickUploadTap: () {
                      if (project.mode == CreationMode.imagesToVideo) {
                        _pickImages();
                      } else {
                        _pickSampleVideo();
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                            _StudioTab.create => _buildCreateTab(project, lut),
                            _StudioTab.captions => CaptionsPanel(
                                key: const ValueKey('captions'),
                                config: project.captions,
                                onChanged: (c) => _updateActiveProject(
                                  project.copyWith(captions: c),
                                ),
                              ),
                            _StudioTab.effects => EffectsPanel(
                                key: const ValueKey('effects'),
                                config: project.effects,
                                onChanged: (e) => _updateActiveProject(
                                  project.copyWith(effects: e),
                                ),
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
                            _dockSummary(project),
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

  Widget _buildCreateTab(StudioProject project, ColorLut lut) {
    return Column(
      key: const ValueKey('create'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Creation Mode Selector: Sample Video | Images | Prompt Only
        Row(
          children: [
            Text(
              'CREATION MODE',
              style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _openProjectsSheet,
              child: Text(
                '+ New Project',
                style: AppTypography.labelSmall.copyWith(
                  color: lut.secondaryGlow,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x1),
        Row(
          children: [
            for (final mode in CreationMode.values) ...[
              Expanded(
                child: GlassCard(
                  onTap: () => _updateActiveProject(project.copyWith(mode: mode)),
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.x1 + 4,
                    horizontal: AppSpacing.x1,
                  ),
                  borderRadius: AppRadii.r16,
                  elevated: project.mode == mode,
                  borderColor: project.mode == mode
                      ? lut.secondaryGlow.withValues(alpha: 0.8)
                      : AppColors.glassBorder,
                  child: Column(
                    children: [
                      Icon(
                        mode.icon,
                        size: 20,
                        color: project.mode == mode
                            ? lut.secondaryGlow
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mode.label,
                        style: AppTypography.labelLarge.copyWith(
                          color: project.mode == mode
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        mode.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 10,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (mode != CreationMode.promptOnly)
                const SizedBox(width: AppSpacing.x1),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.x3),

        if (project.mode == CreationMode.sampleVideo)
          _buildSampleVideoSection(project, lut)
        else if (project.mode == CreationMode.imagesToVideo)
          _buildImagesSection(project, lut)
        else
          _buildPromptOnlySection(project, lut),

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

  Widget _buildSampleVideoSection(StudioProject project, ColorLut lut) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '1 · SAMPLE VIDEO (STYLE REFERENCE)',
          style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
        ),
        const SizedBox(height: AppSpacing.x1),
        GlassCard(
          onTap: _pickSampleVideo,
          elevated: project.sampleVideo != null,
          borderColor: project.sampleVideo != null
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
                  project.sampleVideo == null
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
                      project.sampleVideo?.name ?? 'Upload Sample Video',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      project.sampleVideo == null
                          ? 'We clone its cuts, pace, color tone & captions'
                          : '${project.sampleVideo!.formattedSize} · Ready for style analysis',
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
              '${project.relatedVideos.length} added',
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
        if (project.relatedVideos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x1),
          for (var i = 0; i < project.relatedVideos.length; i++) ...[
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
                          project.relatedVideos[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          project.relatedVideos[i].formattedSize,
                          style: AppTypography.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.textTertiary,
                    onPressed: () {
                      final next = [...project.relatedVideos]..removeAt(i);
                      _updateActiveProject(project.copyWith(relatedVideos: next));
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
            onTap: () => _updateActiveProject(project.copyWith(matchMode: mode)),
            padding: const EdgeInsets.all(AppSpacing.x2),
            borderRadius: AppRadii.r16,
            elevated: project.matchMode == mode,
            borderColor: project.matchMode == mode
                ? lut.secondaryGlow.withValues(alpha: 0.72)
                : AppColors.glassBorder,
            child: Row(
              children: [
                Icon(
                  project.matchMode == mode
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: project.matchMode == mode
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
      ],
    );
  }

  Widget _buildImagesSection(StudioProject project, ColorLut lut) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '1 · UPLOAD IMAGES',
              style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
            ),
            const Spacer(),
            Text(
              '${project.images.length} selected',
              style: AppTypography.labelSmall.copyWith(color: lut.secondaryGlow),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x1),
        GlassCard(
          onTap: _pickImages,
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
                child: const Icon(
                  Icons.add_photo_alternate_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pick Photos to Animate', style: AppTypography.titleMedium),
                    SizedBox(height: 2),
                    Text(
                      'We turn your images into a smooth HyperFrames reel',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.add_rounded, color: AppColors.textPrimary),
            ],
          ),
        ),
        if (project.images.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.x1),
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: project.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.x1),
              itemBuilder: (context, i) {
                final img = project.images[i];
                final exists = File(img.path).existsSync();
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: AppRadii.r16,
                      child: Container(
                        width: 72,
                        height: 88,
                        color: Colors.white10,
                        child: exists
                            ? Image.file(File(img.path), fit: BoxFit.cover)
                            : const Icon(Icons.image_rounded, color: Colors.white54),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () {
                          final next = [...project.images]..removeAt(i);
                          _updateActiveProject(project.copyWith(images: next));
                        },
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black87,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.x3),
        _buildPromptCard(project, lut, optional: true),
        const SizedBox(height: AppSpacing.x2),
        _buildFormatCard(project, lut),
      ],
    );
  }

  Widget _buildPromptOnlySection(StudioProject project, ColorLut lut) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPromptCard(project, lut, optional: false),
        const SizedBox(height: AppSpacing.x2),
        _buildFormatCard(project, lut),
      ],
    );
  }

  Widget _buildPromptCard(
    StudioProject project,
    ColorLut lut, {
    required bool optional,
  }) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            optional ? 'MOTION & STYLE PROMPT (OPTIONAL)' : 'DESCRIBE YOUR VIDEO',
            style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
          ),
          const SizedBox(height: AppSpacing.x1),
          TextField(
            controller: _promptController,
            maxLines: 3,
            style: AppTypography.bodyLarge.copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: optional
                  ? 'e.g. Slow parallax zoom, soft cyan glow, beat-synced cuts…'
                  : 'e.g. Futuristic product reveal in dark glass studio with neon captions…',
              hintStyle: AppTypography.bodyMedium,
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.06),
              border: OutlineInputBorder(
                borderRadius: AppRadii.r16,
                borderSide: const BorderSide(color: AppColors.glassBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadii.r16,
                borderSide: const BorderSide(color: AppColors.glassBorder),
              ),
            ),
            onChanged: (v) => _updateActiveProject(project.copyWith(prompt: v)),
          ),
          const SizedBox(height: AppSpacing.x1 + 4),
          Wrap(
            spacing: AppSpacing.x1,
            runSpacing: AppSpacing.x1,
            children: [
              for (final idea in _promptIdeas)
                ActionChip(
                  label: Text(
                    idea,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  side: const BorderSide(color: AppColors.glassBorder),
                  labelStyle: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 0.1,
                  ),
                  onPressed: () {
                    _promptController.text = idea;
                    _updateActiveProject(project.copyWith(prompt: idea));
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormatCard(StudioProject project, ColorLut lut) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Format & Length', style: AppTypography.titleMedium),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              for (final ratio in _ratios) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => _updateActiveProject(
                      project.copyWith(aspectRatio: ratio),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.r16,
                        color: project.aspectRatio == ratio
                            ? lut.secondaryGlow.withValues(alpha: 0.24)
                            : Colors.white.withValues(alpha: 0.06),
                        border: Border.all(
                          color: project.aspectRatio == ratio
                              ? lut.secondaryGlow.withValues(alpha: 0.7)
                              : AppColors.glassBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        ratio,
                        style: AppTypography.labelLarge.copyWith(
                          color: project.aspectRatio == ratio
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (ratio != _ratios.last) const SizedBox(width: AppSpacing.x1),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Row(
            children: [
              for (final sec in _durations) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => _updateActiveProject(
                      project.copyWith(durationSec: sec),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.r16,
                        color: project.durationSec == sec
                            ? lut.primaryGlow.withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.06),
                        border: Border.all(
                          color: project.durationSec == sec
                              ? lut.primaryGlow.withValues(alpha: 0.75)
                              : AppColors.glassBorder,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${sec}s',
                        style: AppTypography.labelLarge.copyWith(
                          color: project.durationSec == sec
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (sec != _durations.last) const SizedBox(width: AppSpacing.x1),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _GenerationProgressSheet extends StatefulWidget {
  const _GenerationProgressSheet({
    required this.stream,
    required this.accentColor,
    required this.onDone,
  });

  final Stream<GenerationStepUpdate> stream;
  final Color accentColor;
  final VoidCallback onDone;

  @override
  State<_GenerationProgressSheet> createState() =>
      _GenerationProgressSheetState();
}

class _GenerationProgressSheetState extends State<_GenerationProgressSheet> {
  VideoPlayerController? _controller;
  String? _loadedPath;
  bool _saving = false;
  String? _savedNote;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _initPreview(String path) async {
    if (_loadedPath == path) return;
    _loadedPath = path;
    try {
      final ctrl = VideoPlayerController.file(File(path));
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.play();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() => _controller = ctrl);
    } catch (_) {
      // Ignore if device codec cannot preview inline; Save MP4 still works.
    }
  }

  Future<void> _saveToPhone(String path) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final bytes = await File(path).readAsBytes();
      final outPath = await FilePicker.saveFile(
        dialogTitle: 'Save Rendered Video',
        fileName: 'frameflow_${DateTime.now().millisecondsSinceEpoch}.mp4',
        bytes: bytes,
      );
      if (mounted) {
        setState(() {
          _savedNote = outPath != null ? 'Saved to phone!' : null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _savedNote = 'Save failed: $e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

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
        stream: widget.stream,
        builder: (context, snapshot) {
          final update = snapshot.data ??
              const GenerationStepUpdate(
                stage: 'Starting pipeline…',
                detail: 'Preparing project assets',
                progress: 0.08,
              );

          if (update.localVideoPath != null &&
              _loadedPath != update.localVideoPath) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _initPreview(update.localVideoPath!);
            });
          }

          final statusColor = update.hasError
              ? AppColors.coral
              : (update.isComplete ? AppColors.emerald : widget.accentColor);

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      update.hasError
                          ? Icons.error_outline_rounded
                          : (update.isComplete
                              ? Icons.check_circle_rounded
                              : Icons.auto_awesome_rounded),
                      color: statusColor,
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
                    color: statusColor,
                  ),
                ),
                if (_controller != null && _controller!.value.isInitialized) ...[
                  const SizedBox(height: AppSpacing.x2),
                  ClipRRect(
                    borderRadius: AppRadii.r16,
                    child: SizedBox(
                      height: 220,
                      width: double.infinity,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          width: _controller!.value.size.width,
                          height: _controller!.value.size.height,
                          child: VideoPlayer(_controller!),
                        ),
                      ),
                    ),
                  ),
                ],
                if (_savedNote != null) ...[
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    _savedNote!,
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.emerald,
                    ),
                  ),
                ] else if (update.outputHint != null) ...[
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    update.outputHint!,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.x3),
                Row(
                  children: [
                    if (update.localVideoPath != null) ...[
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _saveToPhone(update.localVideoPath!),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.cyan,
                              foregroundColor: Colors.black,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadii.pill,
                              ),
                            ),
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              _saving ? 'Saving…' : 'Save MP4',
                              style: AppTypography.titleMedium.copyWith(
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x1),
                    ],
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: update.isComplete ? widget.onDone : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.violet,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadii.pill,
                            ),
                          ),
                          child: Text(
                            update.isComplete ? 'Done' : 'Processing…',
                            style: AppTypography.titleMedium,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
