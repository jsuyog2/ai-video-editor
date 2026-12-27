import http from 'node:http';
import { execFile, execSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { promisify } from 'node:util';

const execFileAsync = promisify(execFile);

const PORT = Number(process.env.PORT || 8787);
const TOKEN = process.env.ANTIGRAVITY_TOKEN || '';
const JOBS_DIR = path.join(os.homedir(), 'antigravity-jobs');

fs.mkdirSync(JOBS_DIR, { recursive: true });

const jobs = new Map();

function hasCmd(cmd) {
  try {
    const check = process.platform === 'win32' ? `where ${cmd}` : `command -v ${cmd}`;
    execSync(check, { stdio: 'ignore' });
    return true;
  } catch {
    return false;
  }
}

function sendJson(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  });
  res.end(JSON.stringify(data, null, 2));
}

function authorized(req) {
  if (!TOKEN) return true;
  const auth = req.headers.authorization || '';
  return auth === `Bearer ${TOKEN}`;
}

/**
 * Zero-dependency multipart/form-data parser using latin1 binary strings.
 */
function parseMultipart(buffer, contentType) {
  const match = /boundary=(?:"([^"]+)"|([^;\s]+))/i.exec(contentType || '');
  if (!match) {
    throw new Error('Missing multipart boundary');
  }
  const boundary = match[1] || match[2];
  const raw = buffer.toString('latin1');
  const delimiter = `--${boundary}`;
  const parts = raw.split(delimiter).slice(1, -1);

  const fields = {};
  const files = [];

  for (const part of parts) {
    const cleaned = part.startsWith('\r\n') ? part.slice(2) : part;
    const headerEnd = cleaned.indexOf('\r\n\r\n');
    if (headerEnd === -1) continue;

    const headerStr = cleaned.slice(0, headerEnd);
    let bodyStr = cleaned.slice(headerEnd + 4);
    if (bodyStr.endsWith('\r\n')) {
      bodyStr = bodyStr.slice(0, -2);
    }

    const nameMatch = /name="([^"]+)"/i.exec(headerStr);
    if (!nameMatch) continue;
    const fieldName = nameMatch[1];

    const fileMatch = /filename="([^"]*)"/i.exec(headerStr);
    if (fileMatch && fileMatch[1]) {
      files.push({
        fieldName,
        filename: path.basename(fileMatch[1]),
        data: Buffer.from(bodyStr, 'latin1'),
      });
    } else {
      fields[fieldName] = Buffer.from(bodyStr, 'latin1').toString('utf8');
    }
  }

  return { fields, files };
}

function dimensionsForAspect(aspectRatio) {
  switch (aspectRatio) {
    case '16:9':
      return { width: 1280, height: 720 };
    case '1:1':
      return { width: 1080, height: 1080 };
    case '9:16':
    default:
      return { width: 720, height: 1280 };
  }
}

function lutFilterFor(effects = {}) {
  switch (effects.lut) {
    case 'cyber':
      return 'eq=contrast=1.14:saturation=1.35:brightness=0.02,colorbalance=bs=0.12:gm=-0.04:bh=0.10';
    case 'warmGlass':
      return 'eq=contrast=1.08:saturation=1.18,colorbalance=rs=0.10:gs=0.03:bs=-0.08';
    case 'vibrant':
      return 'eq=contrast=1.12:saturation=1.42:brightness=0.03';
    case 'noir':
      return 'hue=s=0,eq=contrast=1.25:brightness=-0.03';
    case 'cinematic':
    default:
      return 'eq=contrast=1.10:saturation=1.16,colorbalance=rs=-0.03:bs=0.08';
  }
}

function hexToAssColor(hex = '#22D3EE') {
  const clean = hex.replace('#', '');
  if (clean.length !== 6) return '&H00EED322';
  const r = clean.slice(0, 2);
  const g = clean.slice(2, 4);
  const b = clean.slice(4, 6);
  return `&H00${b}${g}${r}`.toUpperCase();
}

function formatAssTime(sec) {
  const h = Math.floor(sec / 3600);
  const m = Math.floor((sec % 3600) / 60);
  const s = Math.floor(sec % 60);
  const cs = Math.floor((sec % 1) * 100);
  return `${h}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}.${String(cs).padStart(2, '0')}`;
}

function writeAssSubtitles(assPath, text, durationSec, captions = {}, width = 720, height = 1280) {
  const words = (text || 'Created with Antigravity & HyperFrames')
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (words.length === 0) return null;

  const primary = hexToAssColor(captions.highlightColor || '#22D3EE');
  const scale = Number(captions.fontScale || 1.0);
  const fontSize = Math.round(44 * scale);
  const alignment = captions.position === 'top' ? 8 : captions.position === 'bottom' ? 2 : 5;
  const marginV = captions.position === 'center' ? 0 : 90;

  const chunkSize = captions.wordByWord ? 2 : 4;
  const chunks = [];
  for (let i = 0; i < words.length; i += chunkSize) {
    chunks.push(words.slice(i, i + chunkSize).join(' '));
  }

  const total = Math.max(durationSec, 3);
  const step = total / chunks.length;

  const lines = [
    '[Script Info]',
    'ScriptType: v4.00+',
    `PlayResX: ${width}`,
    `PlayResY: ${height}`,
    '',
    '[V4+ Styles]',
    'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding',
    `Style: Default,DejaVu Sans,${fontSize},${primary},&H00FFFFFF,&H00000000,&H80000000,1,0,0,0,100,100,0,0,1,3,1,${alignment},40,40,${marginV},1`,
    '',
    '[Events]',
    'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text',
  ];

  chunks.forEach((chunk, idx) => {
    const start = formatAssTime(idx * step);
    const end = formatAssTime(Math.min(total, (idx + 1) * step));
    const display = captions.style === 'hormoziBold' ? chunk.toUpperCase() : chunk;
    lines.push(`Dialogue: 0,${start},${end},Default,,0,0,0,,${display}`);
  });

  fs.writeFileSync(assPath, lines.join('\n'), 'utf8');
  return assPath;
}

async function runFfmpeg(args, cwd) {
  await execFileAsync('ffmpeg', ['-y', ...args], {
    cwd,
    maxBuffer: 1024 * 1024 * 20,
  });
}

async function probeDuration(filePath) {
  try {
    const { stdout } = await execFileAsync('ffprobe', [
      '-v', 'error',
      '-show_entries', 'format=duration',
      '-of', 'default=noprint_wrappers=1:nokey=1',
      filePath,
    ]);
    const val = parseFloat(stdout.trim());
    return Number.isFinite(val) && val > 0 ? val : 5;
  } catch {
    return 5;
  }
}

async function tryWhisperTranscript(mediaPath, jobDir, modelName = 'ggml-large-v3') {
  const modelFile = path.join(os.homedir(), 'whisper.cpp', 'models', `${modelName}.bin`);
  if (!hasCmd('whisper-cli') || !fs.existsSync(modelFile)) return null;

  const wavPath = path.join(jobDir, 'audio.wav');
  try {
    await runFfmpeg(['-i', mediaPath, '-vn', '-acodec', 'pcm_s16le', '-ar', '16000', '-ac', '1', wavPath], jobDir);
    const { stdout } = await execFileAsync('whisper-cli', [
      '-m', modelFile,
      '-f', wavPath,
      '--no-timestamps',
      '-nt',
    ], { maxBuffer: 1024 * 1024 * 10 });
    const text = stdout.replace(/\s+/g, ' ').trim();
    return text.length > 0 ? text : null;
  } catch {
    return null;
  }
}

async function processJob(jobId, jobDir, payload, savedFiles) {
  const update = (patch) => {
    const cur = jobs.get(jobId) || {};
    jobs.set(jobId, { ...cur, ...patch });
  };

  try {
    const mode = payload.creationMode || 'sampleVideo';
    const aspectRatio = payload.aspectRatio || '9:16';
    const { width, height } = dimensionsForAspect(aspectRatio);
    const captions = payload.captions || {};
    const effects = payload.effects || {};
    const targetDuration = Number(payload.durationSec || 12);
    const outputPath = path.join(jobDir, 'output.mp4');

    const sampleFile = savedFiles.find((f) => f.fieldName === 'sample');
    const clipFiles = savedFiles.filter((f) => f.fieldName === 'clips');
    const imageFiles = savedFiles.filter((f) => f.fieldName === 'images');

    update({
      status: 'processing',
      stage: 'Analyzing inputs',
      detail: `Preparing ${mode} pipeline (${width}x${height})…`,
      progress: 0.2,
    });

    const lutFilter = lutFilterFor(effects);
    const vignetteFilter = Number(effects.vignette || 0) > 0.1
      ? `,vignette=angle=PI/${(5 - Math.min(3.5, Number(effects.vignette) * 3)).toFixed(2)}`
      : '';
    const baseVideoFilter = `scale=${width}:${height}:force_original_aspect_ratio=increase,crop=${width}:${height},setsar=1,fps=30,${lutFilter}${vignetteFilter}`;

    let rawVideoPath = path.join(jobDir, 'base.mp4');
    let totalDuration = targetDuration;

    if (mode === 'sampleVideo' && (clipFiles.length > 0 || sampleFile)) {
      const inputs = clipFiles.length > 0 ? clipFiles : [sampleFile];
      const sampleDur = sampleFile ? await probeDuration(sampleFile.savedPath) : 0;

      update({
        stage: 'Normalizing & cutting clips',
        detail: `Processing ${inputs.length} video clip${inputs.length === 1 ? '' : 's'}…`,
        progress: 0.42,
      });

      const normalized = [];
      for (let i = 0; i < inputs.length; i++) {
        const outSeg = path.join(jobDir, `seg_${i}.mp4`);
        const segArgs = ['-i', inputs[i].savedPath, '-vf', baseVideoFilter];
        if (payload.matchMode === 'exactTemplate' && sampleDur > 0) {
          segArgs.push('-t', String(Math.max(2, sampleDur / inputs.length)));
        }
        segArgs.push('-c:v', 'libx264', '-preset', 'veryfast', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-ar', '44100', '-ac', '2', outSeg);
        await runFfmpeg(segArgs, jobDir);
        normalized.push(outSeg);
      }

      if (normalized.length === 1) {
        rawVideoPath = normalized[0];
      } else {
        const listFile = path.join(jobDir, 'concat.txt');
        fs.writeFileSync(
          listFile,
          normalized.map((p) => `file '${p.replace(/'/g, "'\\''")}'`).join('\n'),
        );
        await runFfmpeg(['-f', 'concat', '-safe', '0', '-i', listFile, '-c', 'copy', rawVideoPath], jobDir);
      }
      totalDuration = await probeDuration(rawVideoPath);
    } else if (mode === 'imagesToVideo' && imageFiles.length > 0) {
      update({
        stage: 'Animating photos',
        detail: `Applying smooth zoom & transitions to ${imageFiles.length} image(s)…`,
        progress: 0.48,
      });

      const perImage = Math.max(2, targetDuration / imageFiles.length);
      const frames = Math.round(perImage * 30);
      const animatedSegs = [];

      for (let i = 0; i < imageFiles.length; i++) {
        const outSeg = path.join(jobDir, `img_${i}.mp4`);
        await runFfmpeg([
          '-loop', '1',
          '-i', imageFiles[i].savedPath,
          '-vf', `scale=${width * 2}:${height * 2}:force_original_aspect_ratio=increase,crop=${width * 2}:${height * 2},zoompan=z='min(zoom+0.0012,1.18)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=${frames}:s=${width}x${height}:fps=30,${lutFilter}${vignetteFilter}`,
          '-t', String(perImage),
          '-c:v', 'libx264',
          '-preset', 'veryfast',
          '-pix_fmt', 'yuv420p',
          outSeg,
        ], jobDir);
        animatedSegs.push(outSeg);
      }

      if (animatedSegs.length === 1) {
        rawVideoPath = animatedSegs[0];
      } else {
        const listFile = path.join(jobDir, 'img_concat.txt');
        fs.writeFileSync(
          listFile,
          animatedSegs.map((p) => `file '${p.replace(/'/g, "'\\''")}'`).join('\n'),
        );
        await runFfmpeg(['-f', 'concat', '-safe', '0', '-i', listFile, '-c', 'copy', rawVideoPath], jobDir);
      }
      totalDuration = await probeDuration(rawVideoPath);
    } else {
      update({
        stage: 'Rendering prompt composition',
        detail: `Generating ${targetDuration}s ${aspectRatio} motion backdrop…`,
        progress: 0.5,
      });

      const bgColor = effects.lut === 'cyber'
        ? '#081826'
        : effects.lut === 'warmGlass'
          ? '#1F1118'
          : effects.lut === 'noir'
            ? '#0B0D12'
            : '#0B0B1D';

      await runFfmpeg([
        '-f', 'lavfi',
        '-i', `color=c=${bgColor}:s=${width}x${height}:d=${targetDuration}:r=30`,
        '-vf', `${lutFilter}${vignetteFilter}`,
        '-c:v', 'libx264',
        '-preset', 'veryfast',
        '-pix_fmt', 'yuv420p',
        rawVideoPath,
      ], jobDir);
      totalDuration = targetDuration;
    }

    let captionText = payload.prompt || captions.sampleText || 'Created with Antigravity';
    if (captions.enabled && mode === 'sampleVideo') {
      update({
        stage: 'Transcribing with Whisper',
        detail: `Running ${payload.whisperModel || 'ggml-large-v3'}…`,
        progress: 0.72,
      });
      const transcript = await tryWhisperTranscript(rawVideoPath, jobDir, payload.whisperModel);
      if (transcript) captionText = transcript;
    }

    if (captions.enabled) {
      update({
        stage: 'Burning animated captions',
        detail: `Applying ${captions.style || 'kineticPop'} style…`,
        progress: 0.88,
      });
      const assPath = writeAssSubtitles(
        path.join(jobDir, 'captions.ass'),
        captionText,
        totalDuration,
        captions,
        width,
        height,
      );
      if (assPath) {
        await runFfmpeg([
          '-i', rawVideoPath,
          '-vf', 'ass=captions.ass',
          '-c:v', 'libx264',
          '-preset', 'veryfast',
          '-pix_fmt', 'yuv420p',
          '-c:a', 'copy',
          outputPath,
        ], jobDir);
      } else {
        fs.copyFileSync(rawVideoPath, outputPath);
      }
    } else {
      fs.copyFileSync(rawVideoPath, outputPath);
    }

    update({
      status: 'completed',
      stage: 'Render complete',
      detail: 'Ready to preview & download on your phone.',
      progress: 1.0,
      outputPath,
      downloadUrl: `/api/jobs/${jobId}/output.mp4`,
    });
  } catch (err) {
    update({
      status: 'failed',
      stage: 'Render failed',
      detail: String(err?.message || err),
      progress: 1.0,
      error: String(err?.message || err),
    });
  }
}

const server = http.createServer((req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    });
    res.end();
    return;
  }

  if (!authorized(req)) {
    sendJson(res, 401, { error: 'Unauthorized' });
    return;
  }

  if (req.method === 'GET' && req.url === '/health') {
    const demucsBin = path.join(os.homedir(), 'video-tools', 'bin', 'demucs');
    const whisperModel = path.join(os.homedir(), 'whisper.cpp', 'models', 'ggml-large-v3.bin');
    sendJson(res, 200, {
      message: 'Connected to Antigravity Video Host',
      services: {
        ffmpeg: hasCmd('ffmpeg'),
        whisper: hasCmd('whisper-cli') && fs.existsSync(whisperModel),
        demucs: fs.existsSync(demucsBin),
        hyperframes: hasCmd('npx'),
      },
    });
    return;
  }

  if (req.method === 'POST' && req.url === '/api/generate') {
    const jobId = `hf_${Date.now()}`;
    const jobDir = path.join(JOBS_DIR, jobId);
    fs.mkdirSync(jobDir, { recursive: true });

    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      try {
        const buffer = Buffer.concat(chunks);
        const { fields, files } = parseMultipart(buffer, req.headers['content-type']);
        const payload = fields.payload ? JSON.parse(fields.payload) : {};

        const savedFiles = files.map((f, idx) => {
          const safeName = `${idx}_${f.filename.replace(/[^a-zA-Z0-9._-]/g, '_')}`;
          const savedPath = path.join(jobDir, safeName);
          fs.writeFileSync(savedPath, f.data);
          return { fieldName: f.fieldName, filename: f.filename, savedPath };
        });

        jobs.set(jobId, {
          jobId,
          status: 'queued',
          stage: 'Queued on Antigravity',
          detail: 'Starting FFmpeg / Whisper render…',
          progress: 0.1,
          outputPath: path.join(jobDir, 'output.mp4'),
          downloadUrl: `/api/jobs/${jobId}/output.mp4`,
        });

        processJob(jobId, jobDir, payload, savedFiles);

        sendJson(res, 202, {
          jobId,
          status: 'queued',
          outputPath: path.join(jobDir, 'output.mp4'),
          downloadUrl: `/api/jobs/${jobId}/output.mp4`,
          message: 'Job accepted by Antigravity bridge.',
        });
      } catch (err) {
        sendJson(res, 400, { error: String(err?.message || err) });
      }
    });
    return;
  }

  const statusMatch = /^\/api\/jobs\/([^/]+)$/.exec(req.url || '');
  if (req.method === 'GET' && statusMatch) {
    const job = jobs.get(statusMatch[1]);
    if (!job) {
      sendJson(res, 404, { error: 'Job not found' });
      return;
    }
    sendJson(res, 200, job);
    return;
  }

  const videoMatch = /^\/api\/jobs\/([^/]+)\/output\.mp4$/.exec(req.url || '');
  if ((req.method === 'GET' || req.method === 'HEAD') && videoMatch) {
    const filePath = path.join(JOBS_DIR, videoMatch[1], 'output.mp4');
    if (!fs.existsSync(filePath)) {
      sendJson(res, 404, { error: 'Output video not ready yet' });
      return;
    }
    const stat = fs.statSync(filePath);
    res.writeHead(200, {
      'Content-Type': 'video/mp4',
      'Content-Length': stat.size,
      'Accept-Ranges': 'bytes',
      'Access-Control-Allow-Origin': '*',
    });
    if (req.method === 'HEAD') {
      res.end();
      return;
    }
    fs.createReadStream(filePath).pipe(res);
    return;
  }

  sendJson(res, 404, { error: 'Not found' });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`Antigravity bridge listening on http://0.0.0.0:${PORT}`);
});
