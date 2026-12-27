import 'package:material_ui/material_ui.dart';

import '../models/studio_models.dart';
import '../theme/design_tokens.dart';
import 'glass_surface.dart';

class ProjectsSheet extends StatefulWidget {
  const ProjectsSheet({
    super.key,
    required this.projects,
    required this.activeProjectId,
    required this.onSelect,
    required this.onCreate,
    required this.onDelete,
  });

  final List<StudioProject> projects;
  final String activeProjectId;
  final ValueChanged<String> onSelect;
  final void Function(String name, CreationMode mode) onCreate;
  final ValueChanged<String> onDelete;

  @override
  State<ProjectsSheet> createState() => _ProjectsSheetState();
}

class _ProjectsSheetState extends State<ProjectsSheet> {
  final _nameController = TextEditingController();
  CreationMode _newMode = CreationMode.sampleVideo;
  bool _creating = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submitCreate() {
    final name = _nameController.text.trim().isEmpty
        ? 'Project ${widget.projects.length + 1}'
        : _nameController.text.trim();
    widget.onCreate(name, _newMode);
    Navigator.of(context).pop();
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
        color: AppColors.surfaceBase.withValues(alpha: 0.97),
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
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Projects', style: AppTypography.headlineLarge),
                      SizedBox(height: 2),
                      Text(
                        'Create, switch, or organize your video edits',
                        style: AppTypography.bodyMedium,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => setState(() => _creating = !_creating),
                  style: FilledButton.styleFrom(
                    backgroundColor: _creating
                        ? Colors.white12
                        : AppColors.violet,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.pill,
                    ),
                  ),
                  icon: Icon(
                    _creating ? Icons.close_rounded : Icons.add_rounded,
                    size: 18,
                  ),
                  label: Text(_creating ? 'Cancel' : 'New'),
                ),
              ],
            ),
            if (_creating) ...[
              const SizedBox(height: AppSpacing.x2),
              GlassCard(
                elevated: true,
                borderRadius: AppRadii.r24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('New Project', style: AppTypography.titleMedium),
                    const SizedBox(height: AppSpacing.x1),
                    TextField(
                      controller: _nameController,
                      autofocus: true,
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. Product Launch Reel',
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
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'START WITH',
                      style: AppTypography.labelSmall.copyWith(letterSpacing: 1.0),
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Row(
                      children: [
                        for (final mode in CreationMode.values) ...[
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _newMode = mode),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.x1 + 2,
                                  horizontal: AppSpacing.x1,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: AppRadii.r16,
                                  color: _newMode == mode
                                      ? AppColors.cyan.withValues(alpha: 0.22)
                                      : Colors.white.withValues(alpha: 0.06),
                                  border: Border.all(
                                    color: _newMode == mode
                                        ? AppColors.cyan.withValues(alpha: 0.7)
                                        : AppColors.glassBorder,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      mode.icon,
                                      size: 18,
                                      color: _newMode == mode
                                          ? AppColors.cyan
                                          : AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      mode.label,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: _newMode == mode
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (mode != CreationMode.promptOnly)
                            const SizedBox(width: AppSpacing.x1),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _submitCreate,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.violet,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.pill,
                          ),
                        ),
                        icon: const Icon(Icons.create_new_folder_rounded, size: 18),
                        label: const Text('Create Project', style: AppTypography.titleMedium),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.x2),
            for (final project in widget.projects) ...[
              GlassCard(
                onTap: () {
                  widget.onSelect(project.id);
                  Navigator.of(context).pop();
                },
                padding: const EdgeInsets.all(AppSpacing.x2),
                borderRadius: AppRadii.r16,
                elevated: project.id == widget.activeProjectId,
                borderColor: project.id == widget.activeProjectId
                    ? AppColors.cyan.withValues(alpha: 0.65)
                    : AppColors.glassBorder,
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.r16,
                        color: project.id == widget.activeProjectId
                            ? AppColors.cyan.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.08),
                      ),
                      child: Icon(
                        project.mode.icon,
                        color: project.id == widget.activeProjectId
                            ? AppColors.cyan
                            : AppColors.textSecondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${project.mode.label} · ${project.aspectRatio} · ${project.durationSec}s',
                            style: AppTypography.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (widget.projects.length > 1)
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        color: AppColors.textTertiary,
                        onPressed: () {
                          widget.onDelete(project.id);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
            ],
          ],
        ),
      ),
    );
  }
}
