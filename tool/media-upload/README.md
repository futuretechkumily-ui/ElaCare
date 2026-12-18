# ElaCare media upload (PC)

Puts the photo / video library online: adds the "Ela-Care" watermark,
makes 3 sizes (thumbnail 320 px, medium 1080 px, full up to 3000 px, WebP),
removes GPS from photos, makes short videos 720p, uploads to Cloudflare R2
and lists every file in the Supabase table `media` (migration 0034).

## One-time setup (Windows)

1. Node.js is already on the PC (used for `npx supabase`).
2. Open PowerShell in this folder (`tool\media-upload`) and run `npm install`.
3. Copy `.env.example` to `D:\ElaCare-Media\.env` (the media folder, not
   this code folder) and fill the keys (R2 token, R2 public URL, Supabase
   secret key). Never share `.env`.

## Folder layout

```
D:\ElaCare-Media\
    capsule_rot\     photos + short videos + optional captions.csv
    thrips\
    _general\
    _tutorials\
```

Folder names = problem ids without `cd_` (see lib/doctor/cardamom_diseases.dart)
or `_general`, `_tutorials`, `_new_<name>`.

captions.csv (optional, Excel "CSV UTF-8"):

```
file,part,stage,caption_ml,caption_en,source,youtube
IMG_2045.jpg,capsule,early,കായ്കളിൽ പാടുകൾ,,Jinu,
```

## Run

```
npm run dry -- "D:\ElaCare-Media"                 # test only, files in .\out
node upload.mjs "D:\ElaCare-Media"                # upload everything new
node upload.mjs "D:\ElaCare-Media" --only thrips  # one folder
```

Running again skips files already uploaded (`--force` redoes them).
Videos longer than 2 minutes are not uploaded to R2: a watermarked copy goes
to `D:\ElaCare-Media\for-youtube\`. Upload it to YouTube as **Unlisted**,
put the link in captions.csv column `youtube`, and run again.
HEIC photos: save them as JPG first (or set the phone camera to JPG).

## Sorting a big photo folder first (sort.mjs)

For a folder of 1000+ old photos and videos, `sort.mjs` picks the good ones and
puts them into the topic folders that `upload.mjs` reads. Originals are only
read, never moved or deleted. Thumbnails and progress live in
`D:\ElaCare-Sort` (next to `D:\ElaCare-Media`), so a stopped run can resume.

```
npm.cmd install                          (once, after updating these files)
node sort.mjs scan "D:\Old photos"       1. drops blurred, dark, tiny and repeated (burst) photos; free
node sort.mjs ai --limit 5               2a. try Claude on 5 photos first
node sort.mjs ai                         2b. Claude suggests a topic for the rest; shows the cost and asks first
node sort.mjs review                     3. opens a page in the browser: K keep, X drop, T change topic,
                                            Space to zoom; then "Folders-ലേക്ക് copy ചെയ്യുക"
node upload.mjs "D:\ElaCare-Media"       4. upload as usual
```

- Step 2 needs `ANTHROPIC_API_KEY=...` in `D:\ElaCare-Media\.env` (create a key at
  console.anthropic.com → API keys), or sign in once with `ant auth login`.
  It uses Claude Opus 5.5 at low effort: roughly ₹1–2 a photo.
- HEIC photos are converted to JPG. Videos get a frame for the AI and are copied as-is.
- `--blur 800` is the blur limit (lower keeps more). Photos the tool dropped are
  still shown in the "യന്ത്രം മാറ്റിയവ" tab, and K there keeps them anyway.
- Topics come from `topics.json` (the Crop Doctor problem ids plus `_general`,
  `_tutorials` and `_other`; `_other` is never copied).
