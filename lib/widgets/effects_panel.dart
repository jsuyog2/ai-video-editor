import 'package:material_ui/material_ui.dart';

import '../models/studio_models.dart';
import '../theme/design_tokens.dart';
import 'glass_surface.dart';

class EffectsPanel extends StatelessWidget {
  const EffectsPanel({
    super.key,
    required this.config,
    required this.onChanged,
  });

  final EffectsConfig config;
  final ValueChanged<EffectsConfig> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AMBIENT COLOR LUT',
          style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
        ),
        const SizedBox(height: AppSpacing.x1),
        SizedBox(
          height: 88,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ColorLut.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.x1),
            itemBuilder: (context, index) {
              final lut = ColorLut.values[index];
              final selected = config.lut == lut;
              return SizedBox(
                width: 112,
                child: GlassCard(
                  onTap: () => onChanged(config.copyWith(lut: lut)),
                  padding: const EdgeInsets.all(AppSpacing.x1),
                  borderRadius: AppRadii.r16,
                  elevated: selected,
                  borderColor: selected
                      ? lut.secondaryGlow.withValues(alpha: 0.8)
                      : AppColors.glassBorder,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.r8,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [lut.primaryGlow, lut.secondaryGlow, lut.accentGlow],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        lut.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: selected ? Colors.white : AppColors.textSecondary,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          'TRANSITION STYLE',
          style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
        ),
        const SizedBox(height: AppSpacing.x1),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.x1,
          crossAxisSpacing: AppSpacing.x1,
          childAspectRatio: 1.18,
          children: [
            for (final preset in TransitionPreset.values)
              GlassCard(
                onTap: () => onChanged(config.copyWith(transition: preset)),
                padding: const EdgeInsets.all(AppSpacing.x1),
                borderRadius: AppRadii.r16,
                elevated: config.transition == preset,
                borderColor: config.transition == preset
                    ? config.lut.secondaryGlow.withValues(alpha: 0.72)
                    : AppColors.glassBorder,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      preset.icon,
                      size: 22,
                      color: config.transition == preset
                          ? config.lut.secondaryGlow
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      preset.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: config.transition == preset
                            ? Colors.white
                            : AppColors.textSecondary,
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
              const Text('Atmosphere & Optics', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.x2),
              _EffectSlider(
                label: 'Ambient Light',
                value: config.ambientGlow,
                onChanged: (v) => onChanged(config.copyWith(ambientGlow: v)),
              ),
              _EffectSlider(
                label: 'Motion Blur',
                value: config.motionBlur,
                onChanged: (v) => onChanged(config.copyWith(motionBlur: v)),
              ),
              _EffectSlider(
                label: 'Film Grain',
                value: config.filmGrain,
                onChanged: (v) => onChanged(config.copyWith(filmGrain: v)),
              ),
              _EffectSlider(
                label: 'Vignette Depth',
                value: config.vignette,
                onChanged: (v) => onChanged(config.copyWith(vignette: v)),
              ),
              const Divider(color: AppColors.glassBorder, height: AppSpacing.x3),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Beat Shake', style: AppTypography.bodyLarge),
                        Text('Micro-zoom punch on Demucs bass hits', style: AppTypography.bodyMedium),
                      ],
                    ),
                  ),
                  Switch(
                    value: config.beatShake,
                    onChanged: (v) => onChanged(config.copyWith(beatShake: v)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x1),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Chromatic Split', style: AppTypography.bodyLarge),
                        Text('Subtle cyan/coral RGB edge prism', style: AppTypography.bodyMedium),
                      ],
                    ),
                  ),
                  Switch(
                    value: config.chromaticSplit,
                    onChanged: (v) => onChanged(config.copyWith(chromaticSplit: v)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EffectSlider extends StatelessWidget {
  const _EffectSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTypography.bodyMedium),
            const Spacer(),
            Text('${(value * 100).round()}%', style: AppTypography.labelLarge),
          ],
        ),
        Slider(value: value, onChanged: onChanged),
      ],
    );
  }
}
