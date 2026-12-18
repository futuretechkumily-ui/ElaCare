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
