// ElaCare media upload: watermark + resize + upload to Cloudflare R2 + list
// in Supabase (table `media`, migration 0034).
//
//   node upload.mjs "D:\ElaCare-Media"            upload everything new
//   node upload.mjs "D:\ElaCare-Media" --dry-run  only make files in ./out
//   node upload.mjs "D:\ElaCare-Media" --only capsule_rot
//   node upload.mjs "D:\ElaCare-Media" --force    redo files already uploaded
//
// Keys come from D:\ElaCare-Media\.env (copy .env.example there). Never share it.
import dotenv from 'dotenv';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import ffmpegPath from 'ffmpeg-static';
import ffprobe from 'ffprobe-static';

const run = promisify(execFile);
const here = path.dirname(fileURLToPath(import.meta.url));

const PHOTO = new Set(['.jpg', '.jpeg', '.png', '.webp', '.tif', '.tiff']);
const VIDEO = new Set(['.mp4', '.mov', '.m4v', '.avi', '.mkv', '.3gp']);
const MAX_CLIP_SECONDS = Number(process.env.MAX_CLIP_SECONDS || 120);
const SIZES = { thumb: 320, medium: 1080, full: 3000 };
const MARK = process.env.WATERMARK_TEXT || 'Ela-Care';

// ---------------------------------------------------------------- args
const args = process.argv.slice(2);
const flag = (f) => args.includes(f);
const opt = (f) => {
  const i = args.indexOf(f);
  return i >= 0 ? args[i + 1] : undefined;
};
const rootArg = args.find((a, i) => !a.startsWith('--') && args[i - 1] !== '--only');
// Keys: ".env" inside the media folder (kept out of the code folder), else here.
if (rootArg) dotenv.config({ path: path.join(rootArg, '.env'), quiet: true });
dotenv.config({ path: path.join(here, '.env'), quiet: true });
const root = rootArg || process.env.MEDIA_DIR;
const dryRun = flag('--dry-run');
const force = flag('--force');
const only = opt('--only');

// ---------------------------------------------------------------- helpers
export function slug(name) {
  return name
    .normalize('NFKD')
    .replace(/\.[^.]+$/, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '') || 'file';
}

/** Small CSV reader (commas, quotes, Malayalam text). */
export function parseCsv(text) {
  const rows = [];
  let row = [];
  let cell = '';
  let q = false;
  text = text.replace(/^\uFEFF/, '');
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) {
      if (c === '"' && text[i + 1] === '"') {
        cell += '"';
        i++;
      } else if (c === '"') q = false;
      else cell += c;
    } else if (c === '"') q = true;
    else if (c === ',') {
      row.push(cell);
      cell = '';
    } else if (c === '\n' || c === '\r') {
      if (c === '\r' && text[i + 1] === '\n') i++;
      row.push(cell);
      rows.push(row);
      row = [];
      cell = '';
    } else cell += c;
  }
  if (cell !== '' || row.length) {
    row.push(cell);
    rows.push(row);
  }
  const head = (rows.shift() || []).map((h) => h.trim().toLowerCase());
  const out = {};
  for (const r of rows) {
    if (r.every((x) => x.trim() === '')) continue;
    const o = {};
    head.forEach((h, i) => (o[h] = (r[i] || '').trim()));
    if (o.file) out[o.file.toLowerCase()] = o;
  }
  return out;
}

/** The watermark as an SVG sized for an image [w] pixels wide. */
export function markSvg(w) {
  const size = Math.max(16, Math.round(w * 0.035));
  const pad = Math.round(size * 0.5);
  const width = Math.round(size * MARK.length * 0.62) + pad * 2;
  const height = size + pad * 2;
  return {
    width,
    height,
    svg: Buffer.from(
      `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}">` +
        `<text x="${width - pad}" y="${height - pad - size * 0.18}" text-anchor="end" ` +
        `font-family="Arial, Helvetica, sans-serif" font-weight="700" font-size="${size}" ` +
        `fill="#ffffff" fill-opacity="0.78" stroke="#000000" stroke-opacity="0.45" ` +
        `stroke-width="${Math.max(1, size / 14)}" paint-order="stroke">${MARK}</text></svg>`,
    ),
  };
}

async function watermarked(input) {
  const img = sharp(input, { failOn: 'none' }).rotate(); // EXIF turn, drops GPS
  const meta = await img.metadata();
  const turned = (meta.orientation || 1) >= 5;
  let w = turned ? meta.height : meta.width;
  let h = turned ? meta.width : meta.height;
  const scale = Math.min(1, SIZES.full / Math.max(w, h));
  w = Math.round(w * scale);
  h = Math.round(h * scale);
  const m = markSvg(w);
  const margin = Math.round(w * 0.015);
  const base = await img.resize(w, h).toBuffer();
  const full = await sharp(base)
    .composite([
      { input: m.svg, left: Math.max(0, w - m.width - margin), top: Math.max(0, h - m.height - margin) },
    ])
    .toBuffer();
  return { full, w, h };
}

async function photoFiles(file) {
  const { full, w, h } = await watermarked(file);
  const webp = (buf, max, quality) =>
    sharp(buf).resize(max, max, { fit: 'inside', withoutEnlargement: true }).webp({ quality }).toBuffer();
  return {
    w,
    h,
    thumb: await webp(full, SIZES.thumb, 70),
    medium: await webp(full, SIZES.medium, 80),
    full: await webp(full, SIZES.full, 90),
  };
}

async function probe(file) {
  const { stdout } = await run(ffprobe.path, [
    '-v', 'error', '-select_streams', 'v:0',
    '-show_entries', 'stream=width,height:format=duration', '-of', 'json', file,
  ]);
  const j = JSON.parse(stdout);
  return {
    w: j.streams?.[0]?.width || 0,
    h: j.streams?.[0]?.height || 0,
    seconds: Number(j.format?.duration || 0),
  };
}

async function videoFiles(file, tmp, maxHeight, info) {
  const outH = Math.min(maxHeight, info.h || maxHeight);
  const outW = info.h ? Math.round((info.w * outH) / info.h / 2) * 2 : 1280;
  const wm = path.join(tmp, 'wm.png');
  await sharp(markSvg(outW).svg).png().toFile(wm);
  const margin = Math.round(outW * 0.015);
  const out = path.join(tmp, 'v.mp4');
  await run(ffmpegPath, [
    '-y', '-i', file, '-i', wm,
    '-filter_complex',
    `[0:v]scale=${outW}:${outH}[v];[v][1:v]overlay=W-w-${margin}:H-h-${margin}`,
    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '27', '-pix_fmt', 'yuv420p',
    '-c:a', 'aac', '-b:a', '96k', '-movflags', '+faststart', out,
  ], { maxBuffer: 1 << 26 });
  const frame = path.join(tmp, 'f.jpg');
  await run(ffmpegPath, ['-y', '-ss', '1', '-i', out, '-frames:v', '1', '-update', '1', frame]);
  await fs.access(frame).catch(() =>
    run(ffmpegPath, ['-y', '-i', out, '-frames:v', '1', '-update', '1', frame]),
  );
  const thumb = await sharp(frame).resize(SIZES.thumb, SIZES.thumb, { fit: 'inside' }).webp({ quality: 70 }).toBuffer();
  return { video: out, thumb };
}

// ---------------------------------------------------------------- targets
let s3;
let db;
async function connect() {
  const need = ['R2_ENDPOINT', 'R2_ACCESS_KEY_ID', 'R2_SECRET_ACCESS_KEY', 'R2_BUCKET', 'R2_PUBLIC_URL',
    'SUPABASE_URL', 'SUPABASE_SECRET_KEY'];
  const missing = need.filter((k) => !process.env[k]);
  if (missing.length) {
    console.error(`.env is missing: ${missing.join(', ')} (see .env.example)`);
    process.exit(1);
  }
  const { S3Client } = await import('@aws-sdk/client-s3');
  const { createClient } = await import('@supabase/supabase-js');
  s3 = new S3Client({
    region: 'auto',
    endpoint: process.env.R2_ENDPOINT,
    credentials: {
      accessKeyId: process.env.R2_ACCESS_KEY_ID,
      secretAccessKey: process.env.R2_SECRET_ACCESS_KEY,
    },
  });
  db = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SECRET_KEY, {
    auth: { persistSession: false },
  });
}

const publicUrl = (key) => `${(process.env.R2_PUBLIC_URL || 'https://example.r2.dev').replace(/\/+$/, '')}/${key}`;

async function put(key, body, type) {
  if (dryRun) {
    const f = path.join(here, 'out', key);
    await fs.mkdir(path.dirname(f), { recursive: true });
    await fs.writeFile(f, body);
    return publicUrl(key);
  }
  const { PutObjectCommand } = await import('@aws-sdk/client-s3');
  await s3.send(new PutObjectCommand({
    Bucket: process.env.R2_BUCKET,
    Key: key,
    Body: body,
    ContentType: type,
    CacheControl: 'public, max-age=31536000, immutable',
  }));
  return publicUrl(key);
}

async function exists(key) {
  if (dryRun || force) return false;
  const { data, error } = await db.from('media').select('id').eq('key', key).maybeSingle();
  if (error) throw error;
  return !!data;
}

const rows = [];
async function save(row) {
  rows.push(row);
  if (dryRun) return;
  const { error } = await db.from('media').upsert(row, { onConflict: 'key' });
  if (error) throw error;
}

// ---------------------------------------------------------------- main
async function main() {
  if (!root) {
    console.error('Folder missing. Example: node upload.mjs "D:\\ElaCare-Media"');
    process.exit(1);
  }
  if (!dryRun) await connect();
  const tmpRoot = await fs.mkdtemp(path.join((await import('node:os')).tmpdir(), 'elacare-'));
  const ytDir = path.join(root, 'for-youtube');
  const stats = { photos: 0, clips: 0, youtube: 0, skipped: 0, failed: 0, waiting: 0 };
  const topics = (await fs.readdir(root, { withFileTypes: true }))
    .filter((d) => d.isDirectory() && /^_?[a-z][a-z0-9_]*$/.test(d.name) && d.name !== 'for-youtube')
    .map((d) => d.name)
    .filter((t) => !only || t === only)
    .sort();
  if (!topics.length) console.log('No topic folders found (names like capsule_rot, thrips).');
  for (const topic of topics) {
    const dir = path.join(root, topic);
    let captions = {};
    try {
      captions = parseCsv(await fs.readFile(path.join(dir, 'captions.csv'), 'utf8'));
    } catch {}
    const files = (await fs.readdir(dir)).filter((f) => !f.startsWith('.')).sort();
    console.log(`\n== ${topic} (${files.length} files)`);
    let sort = 0;
    for (const name of files) {
      const ext = path.extname(name).toLowerCase();
      if (name.toLowerCase() === 'captions.csv') continue;
      if (!PHOTO.has(ext) && !VIDEO.has(ext)) {
        console.log(`  skip ${name}${ext === '.heic' ? ' (HEIC: save as JPG first)' : ''}`);
        stats.skipped++;
        continue;
      }
      sort += 10;
      const key = `${topic}/${name}`;
      if (await exists(key)) {
        console.log(`  done already: ${name}`);
        continue;
      }
      const c = captions[name.toLowerCase()] || {};
      const caps = {};
      for (const l of ['ml', 'en', 'ta', 'hi']) if (c[`caption_${l}`]) caps[l] = c[`caption_${l}`];
      const base = {
        key,
        topic,
        part: c.part || null,
        stage: ['early', 'severe'].includes(c.stage) ? c.stage : null,
        captions: caps,
        source: c.source || null,
        sort,
      };
      const s = slug(name);
      const tmp = await fs.mkdtemp(path.join(tmpRoot, 'f'));
      try {
        if (PHOTO.has(ext)) {
          const p = await photoFiles(path.join(dir, name));
          await save({
            ...base,
            kind: 'photo',
            thumb_url: await put(`${topic}/${s}-thumb.webp`, p.thumb, 'image/webp'),
            medium_url: await put(`${topic}/${s}-medium.webp`, p.medium, 'image/webp'),
            full_url: await put(`${topic}/${s}-full.webp`, p.full, 'image/webp'),
            width: p.w,
            height: p.h,
          });
          stats.photos++;
          console.log(`  photo ${name}`);
        } else {
          const info = await probe(path.join(dir, name));
          const long = info.seconds > MAX_CLIP_SECONDS;
          const v = await videoFiles(path.join(dir, name), tmp, long ? 1080 : 720, info);
          if (long) {
            await fs.mkdir(ytDir, { recursive: true });
            const yt = path.join(ytDir, `${topic}-${s}.mp4`);
            await fs.copyFile(v.video, yt);
            if (!/^https:\/\/(www\.)?(youtube\.com|youtu\.be)\//.test(c.youtube || '')) {
              console.log(`  long video ${name}: upload for-youtube\\${topic}-${s}.mp4 to YouTube (unlisted), ` +
                'put the link in captions.csv column "youtube", run again');
              stats.waiting++;
              continue;
            }
            await save({
              ...base,
              kind: 'youtube',
              thumb_url: await put(`${topic}/${s}-thumb.webp`, v.thumb, 'image/webp'),
              full_url: c.youtube,
              seconds: Math.round(info.seconds),
            });
            stats.youtube++;
            console.log(`  youtube ${name}`);
          } else {
            await save({
              ...base,
              kind: 'video',
              thumb_url: await put(`${topic}/${s}-thumb.webp`, v.thumb, 'image/webp'),
              full_url: await put(`${topic}/${s}.mp4`, await fs.readFile(v.video), 'video/mp4'),
              width: info.w,
              height: info.h,
              seconds: Math.round(info.seconds),
            });
            stats.clips++;
            console.log(`  clip ${name}`);
          }
        }
      } catch (e) {
        stats.failed++;
        console.log(`  FAILED ${name}: ${e.message || e}`);
      } finally {
        await fs.rm(tmp, { recursive: true, force: true });
      }
    }
  }
  await fs.rm(tmpRoot, { recursive: true, force: true });
  if (dryRun) {
    await fs.mkdir(path.join(here, 'out'), { recursive: true });
    await fs.writeFile(path.join(here, 'out', 'rows.json'), JSON.stringify(rows, null, 2));
  }
  console.log(`\nDone${dryRun ? ' (dry run, files in ./out)' : ''}: ${stats.photos} photos, ${stats.clips} clips, ` +
    `${stats.youtube} YouTube, ${stats.waiting} long videos waiting for a YouTube link, ` +
    `${stats.skipped} skipped, ${stats.failed} failed.`);
  if (stats.failed) process.exitCode = 1;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
  main().catch((e) => {
    console.error(e.message || e);
    process.exit(1);
  });
}
