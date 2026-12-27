import http from 'node:http';
import { execSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';

const PORT = Number(process.env.PORT || 8787);
const TOKEN = process.env.ANTIGRAVITY_TOKEN || '';
const JOBS_DIR = path.join(os.homedir(), 'antigravity-jobs');

fs.mkdirSync(JOBS_DIR, { recursive: true });

function hasCmd(cmd) {
  try {
    execSync(`command -v ${cmd}`, { stdio: 'ignore' });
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
      const rawPath = path.join(jobDir, 'request.bin');
      fs.writeFileSync(rawPath, Buffer.concat(chunks));
      sendJson(res, 202, {
        jobId,
        status: 'queued',
        outputPath: path.join(jobDir, 'output.mp4'),
        message: 'Job accepted by Antigravity bridge.',
      });
    });
    return;
  }

  sendJson(res, 404, { error: 'Not found' });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`Antigravity bridge listening on http://0.0.0.0:${PORT}`);
});
