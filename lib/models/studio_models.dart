import 'package:material_ui/material_ui.dart';

class VideoClipItem {
  const VideoClipItem({
    required this.id,
    required this.name,
    required this.path,
    required this.sizeBytes,
    this.durationSec = 0,
    this.isSample = false,
  });

  final String id;
  final String name;
  final String path;
  final int sizeBytes;
  final double durationSec;
  final bool isSample;

  String get formattedSize {
    if (sizeBytes <= 0) return 'Local clip';
    final mb = sizeBytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    final kb = sizeBytes / 1024;
    return '${kb.toStringAsFixed(0)} KB';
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
    this.position = CaptionPosition.bottom,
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
        'highlightColor': '#${highlightColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
        'wordByWord': wordByWord,
        'language': language,
      };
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

  AntigravityConfig copyWith({
    String? serverUrl,
    String? apiToken,
    String? whisperModel,
    bool? useHyperFrames,
    bool? useDemucs,
  }) {
    return AntigravityConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      apiToken: apiToken ?? this.apiToken,
      whisperModel: whisperModel ?? this.whisperModel,
      useHyperFrames: useHyperFrames ?? this.useHyperFrames,
      useDemucs: useDemucs ?? this.useDemucs,
    );
  }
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
    this.usedRemoteServer = false,
    this.outputHint,
  });

  final String stage;
  final String detail;
  final double progress;
  final bool isComplete;
  final bool usedRemoteServer;
  final String? outputHint;
}
