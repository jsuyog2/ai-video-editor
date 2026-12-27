import 'package:material_ui/material_ui.dart';

import '../models/studio_models.dart';
import '../services/antigravity_service.dart';
import '../theme/design_tokens.dart';
import 'glass_surface.dart';

class AntigravityConnectionSheet extends StatefulWidget {
  const AntigravityConnectionSheet({
    super.key,
    required this.initialConfig,
    required this.service,
    required this.onSaved,
  });

  final AntigravityConfig initialConfig;
  final AntigravityService service;
  final void Function(AntigravityConfig config, ServerHealth health) onSaved;

  @override
  State<AntigravityConnectionSheet> createState() =>
      _AntigravityConnectionSheetState();
}

class _AntigravityConnectionSheetState
    extends State<AntigravityConnectionSheet> {
  late final TextEditingController _urlController;
  late final TextEditingController _tokenController;
  late String _whisperModel;
  late bool _useHyperFrames;
  late bool _useDemucs;
  bool _testing = false;
  ServerHealth? _health;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialConfig.serverUrl);
    _tokenController = TextEditingController(text: widget.initialConfig.apiToken);
    _whisperModel = widget.initialConfig.whisperModel;
    _useHyperFrames = widget.initialConfig.useHyperFrames;
    _useDemucs = widget.initialConfig.useDemucs;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  AntigravityConfig get _draft => AntigravityConfig(
        serverUrl: _urlController.text.trim(),
        apiToken: _tokenController.text.trim(),
        whisperModel: _whisperModel,
        useHyperFrames: _useHyperFrames,
        useDemucs: _useDemucs,
      );

  Future<void> _testAndSave() async {
    setState(() => _testing = true);
    final config = _draft;
    await widget.service.saveConfig(config);
    final health = await widget.service.testConnection(config);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _health = health;
    });
    widget.onSaved(config, health);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.x2,
        AppSpacing.x2,
        AppSpacing.x2,
        AppSpacing.x3 + bottomInset,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceBase.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: const Border(
          top: BorderSide(color: AppColors.glassBorderStrong),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: AppRadii.pill,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [AppColors.violet, AppColors.cyan],
                    ),
                  ),
                  child: const Icon(Icons.hub_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: AppSpacing.x2),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Connect Antigravity', style: AppTypography.headlineLarge),
                      Text(
                        'Bridge your phone to HyperFrames + Whisper',
                        style: AppTypography.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x3),
            const Text('Bridge Server URL', style: AppTypography.labelLarge),
            const SizedBox(height: AppSpacing.x1),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              style: AppTypography.bodyLarge.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'http://192.168.1.100:8787',
                hintStyle: AppTypography.bodyMedium,
                prefixIcon: const Icon(Icons.link_rounded, color: AppColors.cyan),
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
            ),
            const SizedBox(height: AppSpacing.x2),
            const Text('Access Token (optional)', style: AppTypography.labelLarge),
            const SizedBox(height: AppSpacing.x1),
            TextField(
              controller: _tokenController,
              obscureText: true,
              style: AppTypography.bodyLarge.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Bearer token for remote tunnel',
                hintStyle: AppTypography.bodyMedium,
                prefixIcon: const Icon(Icons.key_rounded, color: AppColors.violet),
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
            ),
            const SizedBox(height: AppSpacing.x2),
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.x2),
              borderRadius: AppRadii.r16,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('HyperFrames Render Engine', style: AppTypography.bodyLarge),
                      ),
                      Switch(
                        value: _useHyperFrames,
                        onChanged: (v) => setState(() => _useHyperFrames = v),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Demucs Audio Separation', style: AppTypography.bodyLarge),
                      ),
                      Switch(
                        value: _useDemucs,
                        onChanged: (v) => setState(() => _useDemucs = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Row(
                    children: [
                      const Text('Whisper Model', style: AppTypography.bodyLarge),
                      const Spacer(),
                      DropdownButton<String>(
                        value: _whisperModel,
                        dropdownColor: AppColors.surfaceElevated,
                        underline: const SizedBox.shrink(),
                        style: AppTypography.labelLarge.copyWith(color: AppColors.cyan),
                        items: const [
                          DropdownMenuItem(value: 'ggml-large-v3', child: Text('large-v3')),
                          DropdownMenuItem(value: 'ggml-medium', child: Text('medium')),
                          DropdownMenuItem(value: 'ggml-small', child: Text('small')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _whisperModel = v);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_health != null) ...[
              const SizedBox(height: AppSpacing.x2),
              GlassCard(
                padding: const EdgeInsets.all(AppSpacing.x2),
                borderRadius: AppRadii.r16,
                borderColor: (_health!.connected ? AppColors.emerald : AppColors.amber)
                    .withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _health!.connected
                              ? Icons.check_circle_rounded
                              : Icons.info_outline_rounded,
                          size: 18,
                          color: _health!.connected ? AppColors.emerald : AppColors.amber,
                        ),
                        const SizedBox(width: AppSpacing.x1),
                        Expanded(
                          child: Text(
                            _health!.message,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_health!.connected) ...[
                      const SizedBox(height: AppSpacing.x1),
                      Wrap(
                        spacing: AppSpacing.x1,
                        runSpacing: AppSpacing.x1,
                        children: [
                          _ServiceChip('HyperFrames', _health!.hyperFramesReady),
                          _ServiceChip('Whisper', _health!.whisperReady),
                          _ServiceChip('Demucs', _health!.demucsReady),
                          _ServiceChip('FFmpeg', _health!.ffmpegReady),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.x3),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                onPressed: _testing ? null : _testAndSave,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.violet,
                  shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
                ),
                icon: _testing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.bolt_rounded),
                label: Text(
                  _testing ? 'Checking Antigravity…' : 'Save & Test Connection',
                  style: AppTypography.titleMedium,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Center(
              child: Text(
                'Run `node bridge/server.mjs` on your Antigravity host',
                style: AppTypography.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip(this.label, this.ready);

  final String label;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final color = ready ? AppColors.emerald : AppColors.textTertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: AppRadii.pill,
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        ready ? '$label ✓' : label,
        style: AppTypography.labelSmall.copyWith(color: color, letterSpacing: 0.2),
      ),
    );
  }
}
