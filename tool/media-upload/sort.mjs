// ElaCare photo sorter: pick the good photos/videos out of a big folder and
// sort them into topic folders for upload.mjs.
//
//   node sort.mjs scan "D:\Old photos"     1. drop blurred/dark/small/duplicate photos (no cost)
//   node sort.mjs ai                       2. Claude suggests a topic for each kept photo (shows cost first)
//   node sort.mjs review                   3. check in the browser, then "Copy to folders"
//   node sort.mjs export                   (same as the button) copy kept files into D:\ElaCare-Media\<topic>\
//
// Options: --media "D:\ElaCare-Media" (topic folders + .env), --work "D:\ElaCare-Sort" (thumbnails + state),
//          --blur 800 (lower = keep more blurred photos), --yes (skip the cost question), --limit 20 (try a few first)
//
// Original files are only read: never moved, changed or deleted.
// ANTHROPIC_API_KEY goes in D:\ElaCare-Media\.env (or sign in once with `ant auth login`). Never share it.

import dotenv from 'dotenv';
import { execFile, exec } from 'node:child_process';
import { promisify } from 'node:util';
import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import { createReadStream } from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import readline from 'node:readline/promises';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import ffmpegPath from 'ffmpeg-static';
import ffprobe from 'ffprobe-static';

const run = promisify(execFile);
const here = path.dirname(fileURLToPath(import.meta.url));

export const PHOTO = new Set(['.jpg', '.jpeg', '.png', '.webp', '.tif', '.tiff', '.heic', '.heif']);
export const VIDEO = new Set(['.mp4', '.mov', '.m4v', '.avi', '.mkv', '.3gp']);
const MODEL = 'claude-opus-5-5';
const INR_PER_USD = 90; // rough, for the estimate only

// ---------------------------------------------------------------- args
const args = process.argv.slice(2);
const cmd = args[0];
const flag = (f) => args.includes(f);
const opt = (f, d) => {
  const i = args.indexOf(f);
  return i >= 0 ? args[i + 1] : d;
};
const media = opt('--media', process.env.MEDIA_DIR || 'D:\\ElaCare-Media');
dotenv.config({ path: path.join(media, '.env'), quiet: true });
dotenv.config({ path: path.join(here, '.env'), quiet: true });
const work = opt('--work', path.join(path.dirname(media), 'ElaCare-Sort'));
const BLUR = Number(opt('--blur', 800));
const LIMIT = Number(opt('--limit', 0));

// ---------------------------------------------------------------- state
const statePath = () => path.join(work, 'state.json');
async function load() {
  try {
    return JSON.parse(await fs.readFile(statePath(), 'utf8'));
  } catch {
    return { source: null, items: {} };
  }
}
let saving = Promise.resolve();
function save(state) {
  saving = saving.then(async () => {
    const tmp = statePath() + '.tmp';
    await fs.writeFile(tmp, JSON.stringify(state));
    await fs.rename(tmp, statePath());
  });
  return saving;
}
export const idOf = (rel) => crypto.createHash('sha1').update(rel.toLowerCase()).digest('hex').slice(0, 12);

// ---------------------------------------------------------------- image measures
/** Grey 512 px copy -> brightness (0-255) and sharpness (variance of the Laplacian). */
export async function measure(buf) {
  const grey = sharp(buf).rotate().greyscale().resize(512, 512, { fit: 'inside' });
  const st = await grey.clone().stats();
  const lap = await grey
    .clone()
    .convolve({ width: 3, height: 3, kernel: [0, 1, 0, 1, -4, 1, 0, 1, 0], offset: 128 })
    .stats();
  const sd = lap.channels[0].stdev;
  return { bright: Math.round(st.channels[0].mean), sharp: Math.round(sd * sd) };
}

/** 64-bit difference hash as a hex string; near-identical photos differ in few bits. */
export async function dhash(buf) {
  const px = await sharp(buf).rotate().greyscale().resize(9, 8, { fit: 'fill' }).raw().toBuffer();
  let bits = '';
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) bits += px[y * 9 + x] > px[y * 9 + x + 1] ? '1' : '0';
  return BigInt('0b' + bits).toString(16).padStart(16, '0');
}
export function hamming(a, b) {
  let x = BigInt('0x' + a) ^ BigInt('0x' + b);
  let n = 0;
  while (x) {
    n += Number(x & 1n);
    x >>= 1n;
  }
  return n;
}

export function flagsFor(it, blur = BLUR) {
  const f = [];
  if (Math.min(it.w, it.h) < (it.kind === 'video' ? 480 : 720)) f.push('small');
  if (it.kind === 'photo') {
    if (it.bright < 40) f.push('dark');
    if (it.bright > 235) f.push('bright');
    if (it.sharp < blur) f.push('blur');
  }
  return f;
}

/** Marks all but the best photo of each near-identical group (burst shots) as 'dup'. */
export function markDuplicates(items, maxBits = 8) {
  const photos = items.filter((i) => i.kind === 'photo' && !i.flags.length && i.hash);
  const parent = new Map(photos.map((p) => [p.id, p.id]));
  const find = (x) => (parent.get(x) === x ? x : find(parent.get(x)));
  for (let i = 0; i < photos.length; i++)
    for (let j = i + 1; j < photos.length; j++)
      if (hamming(photos[i].hash, photos[j].hash) <= maxBits) parent.set(find(photos[j].id), find(photos[i].id));
  const groups = new Map();
  for (const p of photos) {
    const r = find(p.id);
    groups.set(r, [...(groups.get(r) || []), p]);
  }
  let n = 0;
  for (const g of groups.values()) {
    if (g.length < 2) continue;
    g.sort((a, b) => b.sharp * Math.sqrt(b.w * b.h) - a.sharp * Math.sqrt(a.w * a.h));
    for (const d of g.slice(1)) {
      d.flags.push('dup');
      d.dupOf = g[0].id;
      n++;
    }
  }
  return n;
}

async function decode(file) {
  const ext = path.extname(file).toLowerCase();
  const buf = await fs.readFile(file);
  if (ext !== '.heic' && ext !== '.heif') return { buf, converted: false };
  const { default: convert } = await import('heic-convert');
  return { buf: Buffer.from(await convert({ buffer: buf, format: 'JPEG', quality: 0.92 })), converted: true };
}

async function walk(dir, out = []) {
  for (const e of await fs.readdir(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) await walk(p, out);
    else if (PHOTO.has(path.extname(e.name).toLowerCase()) || VIDEO.has(path.extname(e.name).toLowerCase())) out.push(p);
  }
  return out;
}

// ---------------------------------------------------------------- 1. scan
async function scan(source) {
  if (!source) throw new Error('Give the photo folder: node sort.mjs scan "D:\\Old photos"');
  await fs.mkdir(path.join(work, 'thumbs'), { recursive: true });
  await fs.mkdir(path.join(work, 'converted'), { recursive: true });
  const state = await load();
  state.source = path.resolve(source);
  const files = await walk(state.source);
  console.log(`${files.length} photos/videos found in ${state.source}`);
  let done = 0;
  let failed = 0;
  for (const file of LIMIT ? files.slice(0, LIMIT) : files) {
    const rel = path.relative(state.source, file);
    const id = idOf(rel);
    if (state.items[id]?.thumb) {
      done++;
      continue;
    }
    const ext = path.extname(file).toLowerCase();
    const it = { id, rel, kind: VIDEO.has(ext) ? 'video' : 'photo', bytes: (await fs.stat(file)).size };
    try {
      const thumb = path.join(work, 'thumbs', `${id}.jpg`);
      if (it.kind === 'photo') {
        const { buf, converted } = await decode(file);
        if (converted) {
          it.converted = `converted/${id}.jpg`;
          await fs.writeFile(path.join(work, it.converted), buf);
        }
        const meta = await sharp(buf).rotate().metadata();
        const turned = (meta.orientation || 1) >= 5;
        it.w = turned ? meta.height : meta.width;
        it.h = turned ? meta.width : meta.height;
        Object.assign(it, await measure(buf));
        it.hash = await dhash(buf);
        await sharp(buf).rotate().resize(800, 800, { fit: 'inside' }).jpeg({ quality: 80 }).toFile(thumb);
      } else {
        const { stdout } = await run(ffprobe.path, [
          '-v', 'error', '-select_streams', 'v:0',
          '-show_entries', 'stream=width,height:format=duration', '-of', 'json', file,
        ]);
        const j = JSON.parse(stdout);
        it.w = j.streams?.[0]?.width || 0;
        it.h = j.streams?.[0]?.height || 0;
        it.seconds = Math.round(Number(j.format?.duration || 0));
        const at = String(Math.min(1, (it.seconds || 2) / 2));
        await run(ffmpegPath, ['-y', '-ss', at, '-i', file, '-frames:v', '1', '-vf', 'scale=800:-2', '-update', '1', thumb]);
      }
      it.thumb = `thumbs/${id}.jpg`;
      state.items[id] = it;
    } catch (e) {
      failed++;
      console.log(`  skipped ${rel}: ${String(e.message || e).split('\n')[0]}`);
    }
    if (++done % 25 === 0) {
      console.log(`  ${done}/${files.length}`);
      await save(state);
    }
  }
  const items = Object.values(state.items);
  for (const it of items) {
    it.flags = flagsFor(it);
    delete it.dupOf;
  }
  const dups = markDuplicates(items);
  await save(state);
  const count = (f) => items.filter((i) => i.flags.includes(f)).length;
  const good = items.filter((i) => !i.flags.length).length;
  console.log(`\nDone. ${items.length} checked, ${failed} could not be read.`);
  console.log(`  blurred ${count('blur')}, dark ${count('dark')}, too bright ${count('bright')}, too small ${count('small')}, repeats ${dups}`);
  console.log(`  ${good} good ones left. Next: node sort.mjs ai`);
}

// ---------------------------------------------------------------- 2. AI topics
let topics;
async function loadTopics() {
  topics ??= JSON.parse(await fs.readFile(path.join(here, 'topics.json'), 'utf8'));
  return topics;
}

export function systemPrompt(list) {
  return [
    'You sort photos from small cardamom (Elettaria cardamomum) estates in Idukki, Kerala, for a farmer advisory app.',
    'Pick the ONE topic that best fits what the photo mainly shows. Use a problem topic only when its signs are clearly visible;',
    'healthy plants and general farm views go to _general, people doing farm work go to _tutorials, and anything not useful goes to _other.',
    'Also rate the photo for teaching farmers: good (sharp, problem clearly visible), ok, or poor.',
    '',
    'Topics:',
    ...list.map((t) => `- ${t.id}: ${t.name}. ${t.hint}`),
  ].join('\n');
}

async function ai() {
  const state = await load();
  const list = await loadTopics();
  const todo = Object.values(state.items).filter((i) => !i.flags?.length && !i.ai);
  const batch = LIMIT ? todo.slice(0, LIMIT) : todo;
  if (!batch.length) return console.log('Nothing new to check. Next: node sort.mjs review');
  // Rough: ~800 input tokens for an 800 px image + text, and ~600 output tokens
  // (thinking at low effort + the answer). Opus 5.5: $4 / $20 per million tokens.
  const per = (800 * 4 + 600 * 20) / 1e6;
  const usd = per * batch.length;
  console.log(`${batch.length} photos/videos to check with Claude (${MODEL}).`);
  console.log(`Estimated cost: about $${usd.toFixed(2)} (≈ ₹${Math.round(usd * INR_PER_USD)}), maybe up to twice that.`);
  if (!flag('--yes')) {
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
    const a = (await rl.question('Type yes to start: ')).trim().toLowerCase();
    rl.close();
    if (a !== 'yes') return console.log('Stopped. Nothing was sent.');
  }
  const { default: Anthropic } = await import('@anthropic-ai/sdk');
  const { betaZodOutputFormat } = await import('@anthropic-ai/sdk/helpers/beta/zod');
  const { z } = await import('zod');
  const Answer = z.object({
    topic: z.enum(list.map((t) => t.id)),
    confidence: z.number(),
    quality: z.enum(['good', 'ok', 'poor']),
    note: z.string(),
  });
  const client = new Anthropic();
  const system = systemPrompt(list);
  let done = 0;
  let failed = 0;
  let inTok = 0;
  let outTok = 0;
  const queue = [...batch];
  async function worker() {
    for (let it = queue.shift(); it; it = queue.shift()) {
      try {
        const data = (await fs.readFile(path.join(work, it.thumb))).toString('base64');
        const res = await client.beta.messages.parse({
          model: MODEL,
          max_tokens: 4000,
          betas: ['server-side-fallback-2026-07-01'],
          fallbacks: 'default',
          cache_control: { type: 'ephemeral' },
          system,
          output_config: { effort: 'low', format: betaZodOutputFormat(Answer) },
          messages: [
            {
              role: 'user',
              content: [
                { type: 'image', source: { type: 'base64', media_type: 'image/jpeg', data } },
                {
                  type: 'text',
                  text: `${it.kind === 'video' ? 'A frame from a video. ' : ''}File name: ${path.basename(it.rel)}. ` +
                    'Answer with the topic id, your confidence from 0 to 1, the quality, and a short English note of what you see.',
                },
              ],
            },
          ],
        });
        inTok += (res.usage.input_tokens || 0) + (res.usage.cache_read_input_tokens || 0) + (res.usage.cache_creation_input_tokens || 0);
        outTok += res.usage.output_tokens || 0;
        if (res.stop_reason === 'refusal' || !res.parsed_output) {
          it.ai = { topic: '_other', confidence: 0, quality: 'poor', note: 'no answer' };
        } else {
          it.ai = res.parsed_output;
        }
      } catch (e) {
        failed++;
        console.log(`  ${it.rel}: ${e.status ? `error ${e.status}` : ''} ${String(e.message || e).split('\n')[0]}`);
        if (e.status === 401 || /authentication method/i.test(String(e.message))) {
          console.log('  The API key is wrong or missing: put ANTHROPIC_API_KEY=... in your .env');
          queue.length = 0;
        }
      }
      if (++done % 20 === 0) {
        console.log(`  ${done}/${batch.length}`);
        await save(state);
      }
    }
  }
  await Promise.all([worker(), worker(), worker(), worker()]);
  await save(state);
  const usdReal = (inTok * 4 + outTok * 20) / 1e6;
  console.log(`\nDone: ${done - failed} checked, ${failed} failed (run "node sort.mjs ai" again to retry them).`);
  console.log(`Used about $${usdReal.toFixed(2)} (≈ ₹${Math.round(usdReal * INR_PER_USD)}). Next: node sort.mjs review`);
}

// ---------------------------------------------------------------- 3. export
export function finalTopic(it) {
  return it.decision?.topic || it.ai?.topic || null;
}

async function exportKept(state) {
  let copied = 0;
  let skipped = 0;
  for (const it of Object.values(state.items)) {
    const topic = finalTopic(it);
    if (it.decision?.keep !== true || !topic || topic === '_other') continue;
    const dir = path.join(media, topic);
    await fs.mkdir(dir, { recursive: true });
    const src = it.converted ? path.join(work, it.converted) : path.join(state.source, it.rel);
    const base = path.basename(it.rel, path.extname(it.rel)) + (it.converted ? '.jpg' : path.extname(it.rel).toLowerCase());
    const dest = path.join(dir, base);
    try {
      await fs.copyFile(src, dest, fs.constants.COPYFILE_EXCL);
      copied++;
    } catch (e) {
      if (e.code === 'EEXIST') skipped++;
      else throw e;
    }
  }
  return { copied, skipped };
}

// ---------------------------------------------------------------- review page
async function review() {
  const state = await load();
  if (!state.source) throw new Error('Run "node sort.mjs scan <folder>" first.');
  const list = await loadTopics();
  const page = await fs.readFile(path.join(here, 'review.html'), 'utf8');
  const server = http.createServer(async (req, res) => {
    try {
      const url = new URL(req.url, 'http://x');
      if (url.pathname === '/') {
        res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
        return res.end(page);
      }
      if (url.pathname === '/api/state') {
        res.writeHead(200, { 'content-type': 'application/json' });
        return res.end(JSON.stringify({ topics: list, items: Object.values(state.items) }));
      }
      if (url.pathname === '/api/decide' && req.method === 'POST') {
        let body = '';
        for await (const c of req) body += c;
        for (const d of JSON.parse(body)) {
          const it = state.items[d.id];
          if (it) it.decision = { keep: d.keep, topic: d.topic || finalTopic(it) };
        }
        await save(state);
        res.writeHead(200);
        return res.end('ok');
      }
      if (url.pathname === '/api/export' && req.method === 'POST') {
        const r = await exportKept(state);
        res.writeHead(200, { 'content-type': 'application/json' });
        return res.end(JSON.stringify({ ...r, media }));
      }
      const m = url.pathname.match(/^\/(thumb|full)\/([0-9a-f]{12})$/);
      const it = m && state.items[m[2]];
      if (it) {
        const file =
          m[1] === 'thumb' || it.kind === 'video'
            ? path.join(work, it.thumb)
            : it.converted
              ? path.join(work, it.converted)
              : path.join(state.source, it.rel);
        res.writeHead(200, { 'content-type': file.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg' });
        return createReadStream(file).pipe(res);
      }
      res.writeHead(404);
      res.end();
    } catch (e) {
      res.writeHead(500);
      res.end(String(e));
    }
  });
  const port = Number(opt('--port', 5177));
  server.listen(port, '127.0.0.1', () => {
    const url = `http://127.0.0.1:${port}/`;
    console.log(`Review page: ${url}  (keep this window open; Ctrl+C to stop)`);
    if (process.platform === 'win32') exec(`start "" "${url}"`);
  });
}

// ---------------------------------------------------------------- main
const same = (a, b) => (process.platform === 'win32' ? a.toLowerCase() === b.toLowerCase() : a === b);
const isMain = process.argv[1] && same(path.resolve(process.argv[1]), fileURLToPath(import.meta.url));
if (isMain) {
  try {
    if (cmd === 'scan') await scan(args.find((a, i) => i > 0 && !a.startsWith('--') && !args[i - 1].startsWith('--')));
    else if (cmd === 'ai') await ai();
    else if (cmd === 'review') await review();
    else if (cmd === 'export') {
      const r = await exportKept(await load());
      console.log(`${r.copied} copied into ${media}, ${r.skipped} were already there.`);
    } else console.log('Use: node sort.mjs scan "<photo folder>" | ai | review | export');
  } catch (e) {
    console.error(String(e.message || e));
    process.exitCode = 1;
  }
}
