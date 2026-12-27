import 'package:material_ui/material_ui.dart';

import '../models/studio_models.dart';
import '../theme/design_tokens.dart';
import 'glass_surface.dart';

class CaptionsPanel extends StatelessWidget {
  const CaptionsPanel({
    super.key,
    required this.config,
    required this.onChanged,
  });

  final CaptionConfig config;
  final ValueChanged<CaptionConfig> onChanged;

  static const _swatches = <Color>[
    AppColors.cyan,
    AppColors.violet,
    AppColors.amber,
    AppColors.coral,
    AppColors.emerald,
    Colors.white,
  ];

  static const _languages = <(String, String)>[
    ('auto', 'Auto'),
    ('en', 'English'),
    ('hi', 'Hindi'),
    ('es', 'Spanish'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: AppRadii.r16,
                  color: config.highlightColor.withValues(alpha: 0.2),
                ),
                child: Icon(
                  Icons.closed_caption_rounded,
                  color: config.highlightColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Animated Captions', style: AppTypography.titleMedium),
                    SizedBox(height: 2),
                    Text(
                      'Word-synced via Whisper large-v3',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              Switch(
                value: config.enabled,
                onChanged: (v) => onChanged(config.copyWith(enabled: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        AnimatedOpacity(
          opacity: config.enabled ? 1.0 : 0.45,
          duration: const Duration(milliseconds: 220),
          child: IgnorePointer(
            ignoring: !config.enabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CAPTION STYLE',
                  style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
                ),
                const SizedBox(height: AppSpacing.x1),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppSpacing.x1,
                  crossAxisSpacing: AppSpacing.x1,
                  childAspectRatio: 2.35,
                  children: [
                    for (final style in CaptionStyle.values)
                      GlassCard(
                        onTap: () => onChanged(config.copyWith(style: style)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x2,
                          vertical: AppSpacing.x1,
                        ),
                        borderRadius: AppRadii.r16,
                        elevated: config.style == style,
                        borderColor: config.style == style
                            ? config.highlightColor.withValues(alpha: 0.72)
                            : AppColors.glassBorder,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              style.label,
                              style: AppTypography.labelLarge.copyWith(
                                color: config.style == style
                                    ? config.highlightColor
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              style.tagline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSmall.copyWith(
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Placement & Timing', style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.x2),
                      Row(
                        children: [
                          for (final pos in CaptionPosition.values) ...[
                            Expanded(
                              child: GestureDetector(
                                onTap: () => onChanged(config.copyWith(position: pos)),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.x1,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: AppRadii.r16,
                                    color: config.position == pos
                                        ? config.highlightColor.withValues(alpha: 0.24)
                                        : Colors.white.withValues(alpha: 0.06),
                                    border: Border.all(
                                      color: config.position == pos
                                          ? config.highlightColor.withValues(alpha: 0.65)
                                          : AppColors.glassBorder,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    pos.label,
                                    style: AppTypography.labelLarge.copyWith(
                                      color: config.position == pos
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (pos != CaptionPosition.bottom)
                              const SizedBox(width: AppSpacing.x1),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Row(
                        children: [
                          const Text('Scale', style: AppTypography.bodyMedium),
                          const Spacer(),
                          Text(
                            '${(config.fontScale * 100).round()}%',
                            style: AppTypography.labelLarge,
                          ),
                        ],
                      ),
                      Slider(
                        value: config.fontScale,
                        min: 0.75,
                        max: 1.4,
                        onChanged: (v) => onChanged(config.copyWith(fontScale: v)),
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Word-by-Word Highlight', style: AppTypography.bodyLarge),
                                Text(
                                  'Emphasize active spoken word',
                                  style: AppTypography.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: config.wordByWord,
                            onChanged: (v) => onChanged(config.copyWith(wordByWord: v)),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      const Text('Highlight Color', style: AppTypography.bodyMedium),
                      const SizedBox(height: AppSpacing.x1),
                      Wrap(
                        spacing: AppSpacing.x1,
                        children: [
                          for (final color in _swatches)
                            GestureDetector(
                              onTap: () => onChanged(config.copyWith(highlightColor: color)),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                  border: Border.all(
                                    color: config.highlightColor.toARGB32() == color.toARGB32()
                                        ? Colors.white
                                        : Colors.white24,
                                    width: config.highlightColor.toARGB32() == color.toARGB32()
                                        ? 3
                                        : 1,
                                  ),
                                  boxShadow: config.highlightColor.toARGB32() == color.toARGB32()
                                      ? [
                                          BoxShadow(
                                            color: color.withValues(alpha: 0.65),
                                            blurRadius: 12,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      const Text('Whisper Language', style: AppTypography.bodyMedium),
                      const SizedBox(height: AppSpacing.x1),
                      Wrap(
                        spacing: AppSpacing.x1,
                        runSpacing: AppSpacing.x1,
                        children: [
                          for (final (code, label) in _languages)
                            ChoiceChip(
                              label: Text(label),
                              selected: config.language == code,
                              onSelected: (_) => onChanged(config.copyWith(language: code)),
                              selectedColor: AppColors.violet.withValues(alpha: 0.35),
                              backgroundColor: Colors.white.withValues(alpha: 0.06),
                              side: BorderSide(
                                color: config.language == code
                                    ? AppColors.violet
                                    : AppColors.glassBorder,
                              ),
                              labelStyle: AppTypography.labelSmall.copyWith(
                                color: config.language == code
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Preview Line', style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.x1),
                      TextFormField(
                        initialValue: config.sampleText,
                        style: AppTypography.bodyLarge.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Type text to preview on hero…',
                          hintStyle: AppTypography.bodyMedium,
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.05),
                          border: OutlineInputBorder(
                            borderRadius: AppRadii.r16,
                            borderSide: const BorderSide(color: AppColors.glassBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppRadii.r16,
                            borderSide: const BorderSide(color: AppColors.glassBorder),
                          ),
                        ),
                        onChanged: (v) => onChanged(config.copyWith(sampleText: v)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
