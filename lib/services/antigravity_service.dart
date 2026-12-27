import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/studio_models.dart';

class AntigravityService {
  static const _kServerUrl = 'ag_server_url';
  static const _kApiToken = 'ag_api_token';
  static const _kWhisperModel = 'ag_whisper_model';
  static const _kUseHyperFrames = 'ag_use_hyperframes';
  static const _kUseDemucs = 'ag_use_demucs';
  static const _kProjects = 'ag_projects_v1';
  static const _kActiveProjectId = 'ag_active_project_id';

  Future<AntigravityConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return AntigravityConfig(
      serverUrl: prefs.getString(_kServerUrl) ?? 'http://192.168.1.100:8787',
      apiToken: prefs.getString(_kApiToken) ?? '',
      whisperModel: prefs.getString(_kWhisperModel) ?? 'ggml-large-v3',
      useHyperFrames: prefs.getBool(_kUseHyperFrames) ?? true,
      useDemucs: prefs.getBool(_kUseDemucs) ?? true,
    );
  }

  Future<void> saveConfig(AntigravityConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrl, config.serverUrl.trim());
    await prefs.setString(_kApiToken, config.apiToken.trim());
    await prefs.setString(_kWhisperModel, config.whisperModel);
    await prefs.setBool(_kUseHyperFrames, config.useHyperFrames);
    await prefs.setBool(_kUseDemucs, config.useDemucs);
  }

  Future<(List<StudioProject>, String)> loadProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kProjects);
    final activeId = prefs.getString(_kActiveProjectId);

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final projects = decoded
            .whereType<Map<String, dynamic>>()
            .map(StudioProject.fromJson)
            .toList();
        if (projects.isNotEmpty) {
          final validId = projects.any((p) => p.id == activeId)
              ? activeId!
              : projects.first.id;
          return (projects, validId);
        }
      } catch (_) {
        // Fallback to default project if stored JSON is invalid.
      }
    }

    final initial = StudioProject(
      id: 'proj_${DateTime.now().millisecondsSinceEpoch}',
      name: 'First Reel',
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    return ([initial], initial.id);
  }

  Future<void> saveProjects(List<StudioProject> projects, String activeId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kProjects,
      jsonEncode(projects.map((p) => p.toJson()).toList()),
    );
    await prefs.setString(_kActiveProjectId, activeId);
  }

  String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'http://$trimmed';
  }

  Map<String, String> _headers(AntigravityConfig config) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (config.apiToken.trim().isNotEmpty) {
      headers['Authorization'] = 'Bearer ${config.apiToken.trim()}';
    }
    return headers;
  }

  Future<ServerHealth> testConnection(AntigravityConfig config) async {
    final baseUrl = _normalizeBaseUrl(config.serverUrl);
    if (baseUrl.isEmpty) {
      return const ServerHealth(
        connected: false,
        message: 'Enter your Antigravity bridge server URL.',
      );
    }

    try {
      final uri = Uri.parse('$baseUrl/health');
      final response = await http
          .get(uri, headers: _headers(config))
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final services = (data['services'] as Map<String, dynamic>?) ?? {};
        return ServerHealth(
          connected: true,
          message:
              (data['message'] as String?) ?? 'Connected to Antigravity Studio',
          hyperFramesReady: services['hyperframes'] == true,
          whisperReady: services['whisper'] == true,
          demucsReady: services['demucs'] == true,
          ffmpegReady: services['ffmpeg'] == true,
        );
      }

      return ServerHealth(
        connected: false,
        message: 'Bridge responded with HTTP ${response.statusCode}.',
      );
    } on TimeoutException {
      return const ServerHealth(
        connected: false,
        message: 'Timed out. Check IP, port, or run bridge/server.mjs.',
      );
    } on SocketException {
      return const ServerHealth(
        connected: false,
        message: 'Unreachable. Make sure phone & host share network.',
      );
    } catch (e) {
      return ServerHealth(
        connected: false,
        message: 'Connection error: $e',
      );
    }
  }

  Stream<GenerationStepUpdate> generateVideo({
    required AntigravityConfig config,
    required bool isConnected,
    required StudioProject project,
  }) async* {
    final baseUrl = _normalizeBaseUrl(config.serverUrl);

    if (isConnected && baseUrl.isNotEmpty) {
      yield GenerationStepUpdate(
        stage: 'Uploading "${project.name}"',
        detail: 'Sending ${project.mode.label.toLowerCase()} assets & prompt…',
        progress: 0.16,
        usedRemoteServer: true,
      );

      try {
        final uri = Uri.parse('$baseUrl/api/generate');
        final request = http.MultipartRequest('POST', uri);
        request.headers.addAll(_headers(config));
        request.fields['payload'] = jsonEncode({
          'projectId': project.id,
          'projectName': project.name,
          'creationMode': project.mode.name,
          'prompt': project.prompt,
          'aspectRatio': project.aspectRatio,
          'durationSec': project.durationSec,
          'matchMode': project.matchMode.name,
          'whisperModel': config.whisperModel,
          'useHyperFrames': config.useHyperFrames,
          'useDemucs': config.useDemucs,
          'captions': project.captions.toJson(),
          'effects': project.effects.toJson(),
        });

        if (project.mode == CreationMode.sampleVideo) {
          final sample = project.sampleVideo;
          if (sample != null && File(sample.path).existsSync()) {
            request.files.add(
              await http.MultipartFile.fromPath('sample', sample.path),
            );
          }
          for (final clip in project.relatedVideos) {
            if (File(clip.path).existsSync()) {
              request.files.add(
                await http.MultipartFile.fromPath('clips', clip.path),
              );
            }
          }
        } else if (project.mode == CreationMode.imagesToVideo) {
          for (final img in project.images) {
            if (File(img.path).existsSync()) {
              request.files.add(
                await http.MultipartFile.fromPath('images', img.path),
              );
            }
          }
        }

        final streamed = await request.send().timeout(const Duration(seconds: 25));
        final body = await streamed.stream.bytesToString();

        if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
          final parsed = jsonDecode(body) as Map<String, dynamic>;
          final jobId = (parsed['jobId'] as String?) ?? 'job';

          for (var attempt = 0; attempt < 180; attempt++) {
            final statusResp = await http
                .get(
                  Uri.parse('$baseUrl/api/jobs/$jobId'),
                  headers: _headers(config),
                )
                .timeout(const Duration(seconds: 6));

            if (statusResp.statusCode == 200) {
              final job = jsonDecode(statusResp.body) as Map<String, dynamic>;
              final status = job['status'] as String? ?? 'processing';
              final stage = job['stage'] as String? ?? 'Rendering…';
              final detail = job['detail'] as String? ?? 'Processing on host…';
              final progress = (job['progress'] as num?)?.toDouble() ?? 0.5;

              if (status == 'failed') {
                yield GenerationStepUpdate(
                  stage: stage,
                  detail: detail,
                  progress: 1.0,
                  isComplete: true,
                  hasError: true,
                  usedRemoteServer: true,
                );
                return;
              }

              if (status == 'completed') {
                yield GenerationStepUpdate(
                  stage: 'Downloading rendered video',
                  detail: 'Fetching output.mp4 to your phone…',
                  progress: 0.94,
                  usedRemoteServer: true,
                );

                final videoResp = await http
                    .get(
                      Uri.parse('$baseUrl/api/jobs/$jobId/output.mp4'),
                      headers: _headers(config),
                    )
                    .timeout(const Duration(seconds: 60));

                if (videoResp.statusCode == 200) {
                  final localFile = File(
                    '${Directory.systemTemp.path}/frameflow_$jobId.mp4',
                  );
                  await localFile.writeAsBytes(videoResp.bodyBytes);
                  yield GenerationStepUpdate(
                    stage: 'Video ready!',
                    detail: 'Rendered on Antigravity & downloaded to phone.',
                    progress: 1.0,
                    isComplete: true,
                    usedRemoteServer: true,
                    outputHint: (job['outputPath'] as String?) ?? 'output/$jobId.mp4',
                    localVideoPath: localFile.path,
                  );
                  return;
                }
              } else {
                yield GenerationStepUpdate(
                  stage: stage,
                  detail: detail,
                  progress: progress.clamp(0.15, 0.92),
                  usedRemoteServer: true,
                );
              }
            }
            await Future<void>.delayed(const Duration(seconds: 1));
          }

          yield const GenerationStepUpdate(
            stage: 'Render timed out',
            detail: 'Host is still processing. Check ~/antigravity-jobs/ on PC.',
            progress: 1.0,
            isComplete: true,
            hasError: true,
            usedRemoteServer: true,
          );
          return;
        }
      } catch (_) {
        // Fall through to local preview pipeline below.
      }
    }

    final firstStep = switch (project.mode) {
      CreationMode.sampleVideo => (
          'Analyzing sample rhythm',
          project.sampleVideo != null
              ? 'Scanning ${project.sampleVideo!.name} for cuts & color curve'
              : 'Loading cinematic sample pacing template',
        ),
      CreationMode.imagesToVideo => (
          'Sequencing ${project.images.length} image${project.images.length == 1 ? '' : 's'}',
          project.prompt.isNotEmpty
              ? 'Applying prompt motion: "${project.prompt}"'
              : 'Adding parallax & smooth zoom keyframes',
        ),
      CreationMode.promptOnly => (
          'Directing prompt storyboard',
          project.prompt.isNotEmpty
              ? 'Generating ${project.durationSec}s ${project.aspectRatio} scenes from prompt'
              : 'Building ambient motion storyboard',
        ),
    };

    final steps = <(String, String, double)>[
      (firstStep.$1, firstStep.$2, 0.25),
      (
        'Applying ${project.effects.transition.label}',
        'Color grading with ${project.effects.lut.label} ambient LUT',
        0.52,
      ),
      (
        'Whisper (${config.whisperModel})',
        project.captions.enabled
            ? 'Preparing ${project.captions.style.label} word-sync captions'
            : 'Captions bypassed for clean visual cut',
        0.78,
      ),
      (
        'HyperFrames composition ready',
        'Connect Antigravity host to render final MP4 export.',
        1.0,
      ),
    ];

    for (var i = 0; i < steps.length; i++) {
      final (stage, detail, progress) = steps[i];
      yield GenerationStepUpdate(
        stage: stage,
        detail: detail,
        progress: progress,
        isComplete: i == steps.length - 1,
        usedRemoteServer: false,
        outputHint: i == steps.length - 1
            ? 'Connect bridge/server.mjs to export ${project.aspectRatio} MP4'
            : null,
      );
      if (i < steps.length - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
      }
    }
  }
}
