import 'package:material_ui/material_ui.dart';

enum CreationMode {
  sampleVideo('Sample', 'Video clone', Icons.video_library_rounded),
  imagesToVideo('Images', 'Photo reel', Icons.collections_rounded),
  promptOnly('Prompt', 'Text to video', Icons.auto_awesome_rounded);

  const CreationMode(this.label, this.subtitle, this.icon);
  final String label;
  final String subtitle;
  final IconData icon;
}

class MediaItem {
  const MediaItem({
    required this.id,
    required this.name,
    required this.path,
    required this.sizeBytes,
    this.isSample = false,
    this.isImage = false,
  });

  final String id;
  final String name;
  final String path;
  final int sizeBytes;
  final bool isSample;
  final bool isImage;

  String get formattedSize {
    if (sizeBytes <= 0) return isImage ? 'Local image' : 'Local clip';
    final mb = sizeBytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    final kb = sizeBytes / 1024;
    return '${kb.toStringAsFixed(0)} KB';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'sizeBytes': sizeBytes,
        'isSample': isSample,
        'isImage': isImage,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? 'Media',
        path: json['path'] as String? ?? '',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        isSample: json['isSample'] as bool? ?? false,
        isImage: json['isImage'] as bool? ?? false,
      );
}

class StudioProject {
  const StudioProject({
    required this.id,
    required this.name,
    required this.createdAtMs,
    this.mode = CreationMode.sampleVideo,
    this.prompt = '',
    this.aspectRatio = '9:16',
    this.durationSec = 15,
    this.sampleVideo,
    this.relatedVideos = const [],
    this.images = const [],
    this.matchMode = MatchMode.cloneStyle,
    this.captions = const CaptionConfig(),
    this.effects = const EffectsConfig(),
  });

  final String id;
  final String name;
  final int createdAtMs;
  final CreationMode mode;
  final String prompt;
  final String aspectRatio;
  final int durationSec;
  final MediaItem? sampleVideo;
  final List<MediaItem> relatedVideos;
  final List<MediaItem> images;
  final MatchMode matchMode;
  final CaptionConfig captions;
  final EffectsConfig effects;

  StudioProject copyWith({
    String? name,
    CreationMode? mode,
    String? prompt,
    String? aspectRatio,
    int? durationSec,
    MediaItem? sampleVideo,
    bool clearSampleVideo = false,
    List<MediaItem>? relatedVideos,
    List<MediaItem>? images,
    MatchMode? matchMode,
    CaptionConfig? captions,
    EffectsConfig? effects,
  }) {
    return StudioProject(
      id: id,
      name: name ?? this.name,
      createdAtMs: createdAtMs,
      mode: mode ?? this.mode,
      prompt: prompt ?? this.prompt,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      durationSec: durationSec ?? this.durationSec,
      sampleVideo: clearSampleVideo ? null : (sampleVideo ?? this.sampleVideo),
      relatedVideos: relatedVideos ?? this.relatedVideos,
      images: images ?? this.images,
      matchMode: matchMode ?? this.matchMode,
      captions: captions ?? this.captions,
      effects: effects ?? this.effects,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAtMs': createdAtMs,
        'mode': mode.name,
        'prompt': prompt,
        'aspectRatio': aspectRatio,
        'durationSec': durationSec,
        'sampleVideo': sampleVideo?.toJson(),
        'relatedVideos': relatedVideos.map((e) => e.toJson()).toList(),
        'images': images.map((e) => e.toJson()).toList(),
        'matchMode': matchMode.name,
        'captions': captions.toJson(),
        'effects': effects.toJson(),
      };

  factory StudioProject.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String?;
    final matchName = json['matchMode'] as String?;
    return StudioProject(
      id: json['id'] as String? ?? 'proj_default',
      name: json['name'] as String? ?? 'Untitled Project',
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      mode: CreationMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => CreationMode.sampleVideo,
      ),
      prompt: json['prompt'] as String? ?? '',
      aspectRatio: json['aspectRatio'] as String? ?? '9:16',
      durationSec: (json['durationSec'] as num?)?.toInt() ?? 15,
      sampleVideo: json['sampleVideo'] is Map<String, dynamic>
          ? MediaItem.fromJson(json['sampleVideo'] as Map<String, dynamic>)
          : null,
      relatedVideos: ((json['relatedVideos'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MediaItem.fromJson)
          .toList(),
      images: ((json['images'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MediaItem.fromJson)
          .toList(),
      matchMode: MatchMode.values.firstWhere(
        (m) => m.name == matchName,
        orElse: () => MatchMode.cloneStyle,
      ),
      captions: json['captions'] is Map<String, dynamic>
          ? CaptionConfig.fromJson(json['captions'] as Map<String, dynamic>)
          : const CaptionConfig(),
      effects: json['effects'] is Map<String, dynamic>
          ? EffectsConfig.fromJson(json['effects'] as Map<String, dynamic>)
          : const EffectsConfig(),
    );
  }
}

enum MatchMode {
  cloneStyle('Clone Style', 'Match cuts, pacing, colors & captions from sample'),
  exactTemplate('Exact Match', 'Mirror sample timing frame-by-frame with your clips'),
  beatSync('Beat Remix', 'Demucs stem separation + beat-locked HyperFrames cuts');

  const MatchMode(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

enum CaptionStyle {
  kineticPop('Kinetic Pop', 'Punchy word bounce'),
  neonGlow('Neon Glow', 'Vibrant luminous edge'),
  hormoziBold('Impact Bold', 'High-retention creator'),
  typewriter('Typewriter', 'Crisp sequential reveal'),
  glassPill('Glass Pill', 'Frosted subtitle capsule'),
  minimalFade('Minimal Fade', 'Editorial clean motion');

  const CaptionStyle(this.label, this.tagline);
  final String label;
  final String tagline;
}

enum CaptionPosition {
  top('Top'),
  center('Center'),
  bottom('Bottom');

  const CaptionPosition(this.label);
  final String label;
}

enum TransitionPreset {
  smoothZoom('Smooth Zoom', Icons.zoom_in_rounded),
  whipPan('Whip Pan', Icons.swipe_rounded),
  glitchCut('Glitch Cut', Icons.graphic_eq_rounded),
  flashPulse('Flash Pulse', Icons.flash_on_rounded),
  filmBurn('Film Burn', Icons.local_fire_department_rounded),
  crossDissolve('Dissolve', Icons.blur_on_rounded);

  const TransitionPreset(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum ColorLut {
  cinematic(
    'Cinematic',
    Color(0xFF8B5CF6),
    Color(0xFF22D3EE),
    Color(0xFFFB7185),
  ),
  cyber(
    'Cyber',
    Color(0xFF06B6D4),
    Color(0xFFD946EF),
    Color(0xFF38BDF8),
  ),
  warmGlass(
    'Warm Glass',
    Color(0xFFF59E0B),
    Color(0xFFFB7185),
    Color(0xFF8B5CF6),
  ),
  vibrant(
    'Vibrant',
    Color(0xFF10B981),
    Color(0xFF22D3EE),
    Color(0xFFFBBF24),
  ),
  noir(
    'Noir',
    Color(0xFF94A3B8),
    Color(0xFF475569),
    Color(0xFFCBD5E1),
  );

  const ColorLut(this.label, this.primaryGlow, this.secondaryGlow, this.accentGlow);
  final String label;
  final Color primaryGlow;
  final Color secondaryGlow;
  final Color accentGlow;
}

class CaptionConfig {
  const CaptionConfig({
    this.enabled = true,
    this.style = CaptionStyle.kineticPop,
    this.position = CaptionPosition.center,
    this.fontScale = 1.0,
    this.highlightColor = const Color(0xFF22D3EE),
    this.wordByWord = true,
    this.language = 'auto',
    this.sampleText = 'Create studio reels powered by Antigravity',
  });

  final bool enabled;
  final CaptionStyle style;
  final CaptionPosition position;
  final double fontScale;
  final Color highlightColor;
  final bool wordByWord;
  final String language;
  final String sampleText;

  CaptionConfig copyWith({
    bool? enabled,
    CaptionStyle? style,
    CaptionPosition? position,
    double? fontScale,
    Color? highlightColor,
    bool? wordByWord,
    String? language,
    String? sampleText,
  }) {
    return CaptionConfig(
      enabled: enabled ?? this.enabled,
      style: style ?? this.style,
      position: position ?? this.position,
      fontScale: fontScale ?? this.fontScale,
      highlightColor: highlightColor ?? this.highlightColor,
      wordByWord: wordByWord ?? this.wordByWord,
      language: language ?? this.language,
      sampleText: sampleText ?? this.sampleText,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'style': style.name,
        'position': position.name,
        'fontScale': fontScale,
        'highlightColor':
            '#${highlightColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
        'wordByWord': wordByWord,
        'language': language,
        'sampleText': sampleText,
      };

  factory CaptionConfig.fromJson(Map<String, dynamic> json) {
    final styleName = json['style'] as String?;
    final posName = json['position'] as String?;
    final hex = (json['highlightColor'] as String?)?.replaceAll('#', '');
    final parsedColor = hex != null && hex.length == 6
        ? Color(int.parse('FF$hex', radix: 16))
        : const Color(0xFF22D3EE);
    return CaptionConfig(
      enabled: json['enabled'] as bool? ?? true,
      style: CaptionStyle.values.firstWhere(
        (s) => s.name == styleName,
        orElse: () => CaptionStyle.kineticPop,
      ),
      position: CaptionPosition.values.firstWhere(
        (p) => p.name == posName,
        orElse: () => CaptionPosition.center,
      ),
      fontScale: (json['fontScale'] as num?)?.toDouble() ?? 1.0,
      highlightColor: parsedColor,
      wordByWord: json['wordByWord'] as bool? ?? true,
      language: json['language'] as String? ?? 'auto',
      sampleText: json['sampleText'] as String? ??
          'Create studio reels powered by Antigravity',
    );
  }
}

class EffectsConfig {
  const EffectsConfig({
    this.transition = TransitionPreset.smoothZoom,
    this.lut = ColorLut.cinematic,
    this.ambientGlow = 0.72,
    this.motionBlur = 0.35,
    this.filmGrain = 0.18,
    this.vignette = 0.42,
    this.chromaticSplit = false,
    this.beatShake = true,
  });

  final TransitionPreset transition;
  final ColorLut lut;
  final double ambientGlow;
  final double motionBlur;
  final double filmGrain;
  final double vignette;
  final bool chromaticSplit;
  final bool beatShake;

  EffectsConfig copyWith({
    TransitionPreset? transition,
    ColorLut? lut,
    double? ambientGlow,
    double? motionBlur,
    double? filmGrain,
    double? vignette,
    bool? chromaticSplit,
    bool? beatShake,
  }) {
    return EffectsConfig(
      transition: transition ?? this.transition,
      lut: lut ?? this.lut,
      ambientGlow: ambientGlow ?? this.ambientGlow,
      motionBlur: motionBlur ?? this.motionBlur,
      filmGrain: filmGrain ?? this.filmGrain,
      vignette: vignette ?? this.vignette,
      chromaticSplit: chromaticSplit ?? this.chromaticSplit,
      beatShake: beatShake ?? this.beatShake,
    );
  }

  Map<String, dynamic> toJson() => {
        'transition': transition.name,
        'lut': lut.name,
        'ambientGlow': ambientGlow,
        'motionBlur': motionBlur,
        'filmGrain': filmGrain,
        'vignette': vignette,
        'chromaticSplit': chromaticSplit,
        'beatShake': beatShake,
      };

  factory EffectsConfig.fromJson(Map<String, dynamic> json) {
    final tName = json['transition'] as String?;
    final lName = json['lut'] as String?;
    return EffectsConfig(
      transition: TransitionPreset.values.firstWhere(
        (t) => t.name == tName,
        orElse: () => TransitionPreset.smoothZoom,
      ),
      lut: ColorLut.values.firstWhere(
        (l) => l.name == lName,
        orElse: () => ColorLut.cinematic,
      ),
      ambientGlow: (json['ambientGlow'] as num?)?.toDouble() ?? 0.72,
      motionBlur: (json['motionBlur'] as num?)?.toDouble() ?? 0.35,
      filmGrain: (json['filmGrain'] as num?)?.toDouble() ?? 0.18,
      vignette: (json['vignette'] as num?)?.toDouble() ?? 0.42,
      chromaticSplit: json['chromaticSplit'] as bool? ?? false,
      beatShake: json['beatShake'] as bool? ?? true,
    );
  }
}

class AntigravityConfig {
  const AntigravityConfig({
    this.serverUrl = 'http://192.168.1.100:8787',
    this.apiToken = '',
    this.whisperModel = 'ggml-large-v3',
    this.useHyperFrames = true,
    this.useDemucs = true,
  });

  final String serverUrl;
  final String apiToken;
  final String whisperModel;
  final bool useHyperFrames;
  final bool useDemucs;
}

class ServerHealth {
  const ServerHealth({
    required this.connected,
    required this.message,
    this.hyperFramesReady = false,
    this.whisperReady = false,
    this.demucsReady = false,
    this.ffmpegReady = false,
  });

  final bool connected;
  final String message;
  final bool hyperFramesReady;
  final bool whisperReady;
  final bool demucsReady;
  final bool ffmpegReady;
}

class GenerationStepUpdate {
  const GenerationStepUpdate({
    required this.stage,
    required this.detail,
    required this.progress,
    this.isComplete = false,
    this.hasError = false,
    this.usedRemoteServer = false,
    this.outputHint,
    this.localVideoPath,
  });

  final String stage;
  final String detail;
  final double progress;
  final bool isComplete;
  final bool hasError;
  final bool usedRemoteServer;
  final String? outputHint;
  final String? localVideoPath;
}
