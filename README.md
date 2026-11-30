# Bon Rosales Portfolio – Vercel + Supabase (all-in-one)

Static site (no build step). Supabase = database, sign-in, file storage. Files: `index.html`, `config.js`, `schema.sql`, `vercel.json`.

## Setup (new install)
1. **Supabase**: new project → SQL Editor → paste ALL of `schema.sql` → Run.
2. **Auth → Providers**: enable *Email* and *Google* (Google needs a Client ID/Secret from Google Cloud Console).
3. **Auth → URL Configuration**: Site URL = your Vercel URL; add it to *Redirect URLs* (needed for Google login and password reset).
4. **config.js**: paste Project URL + anon key (Project Settings → API).
5. **Share previews**: in `index.html` head, edit the `og:title`, `og:description` and set `og:image` to a full image URL (Facebook/Messenger read these static tags; they do not run JavaScript). The SEO fields in Site settings update the browser tab title and Google-facing description.
6. **Deploy**: push folder to GitHub → Vercel → Add New Project → preset "Other", no build command. (Or `npx vercel`.)
7. **Make yourself admin**: sign in once on your site, then in SQL Editor run:
   `update profiles set role='admin' where id=(select id from auth.users where email='YOUR_EMAIL');`
   Reload – an **Admin** button appears beside Sign out.

## Already installed an older version?
Run only the **UPDATE 2** block at the bottom of `schema.sql` (if you never ran the comment-protection update, run UPDATE 1 first). Then replace `index.html`.

## Features
- **Builder mode (Admin button):** add / reorder (↑↓ or drag) / hide / delete sections; section types: cards, gallery, links, slider, text, posts, contact. Categories sit right on the section: ✎ rename (updates its items too), ✕ delete, + Category. Dashed **+ Add item / + Add link / + Add section** tiles appear at the end of every list. Add / edit / delete / reorder items. Site settings. Messages. Export / Import.
- **Links section:** items with Link, Button label, icon or thumbnail image, and **Featured** (pinned to top with glowing border and ★ badge). Click counts show to you in builder mode.
- **Slider section:** add items with images; auto-plays with arrows and dots.
- **Hero:** curved accent ring/corner like your mockup, optional **Download CV** button (upload PDF in Site settings).
- **Uploads:** images auto-resized to 1600px WebP; PDFs allowed (8 MB max after optimizing).
- **Posts:** create/edit/delete, drafts; signed-in visitors like and comment.
- **Comment protection:** 3/min and 30/hour limit; 🚩 report (3 reports auto-hide); admin hide/unhide.
- **Password reset:** "Forgot password?" in the sign-in box.
- **Export / Import:** Export downloads the latest live data (settings, sections, items, posts, messages) as JSON. Import restores exactly (removes content not in the file). Likes/comments/messages are not imported. Image files stay in Supabase Storage – back up the `media` bucket separately if moving projects.

## Email alert for new contact messages (optional, no code)
Supabase → Database → Webhooks → Create: table `messages`, event INSERT → URL of a Make.com / Zapier / n8n webhook that sends you an email.

## Social icons, logo, footer
- **Social icons** (builder mode → *Social icons*, or the ✎ beside the icons): icon-only. Pick a built-in icon (YouTube, Facebook, Messenger, Instagram, TikTok, LinkedIn, GitHub, Telegram, Discord, X, Email, Phone, Website), or *Custom* = emoji or your own uploaded image. Each has its own link; reorder with ↑↓. Icons are simple line drawings, not official brand logos – use Custom with your own image for exact logos.
- **Logo / personal icon:** Site settings → *Logo / personal icon (image)*. It replaces the BR monogram in the header and footer and becomes the browser tab icon. Remove the image to return to the monogram text.
- **Footer:** centered design with logo, social icons, text, tagline and a back-to-top button; the text is editable in Site settings.

## Hosting on GitHub Pages instead of Vercel
1. Upload the *contents* of the folder (index.html, config.js, schema.sql, vercel.json, README.md) to the **root** of the repo, not the zip and not inside a subfolder.
2. Repo → Settings → Pages → Source: *Deploy from a branch* → `main` / `(root)` → Save. Wait 1–2 minutes.
3. Your site is at `https://USERNAME.github.io/REPO-NAME/` (the repo name must match the URL exactly).
4. In Supabase → Auth → URL Configuration, set Site URL and Redirect URLs to that full address, including the repo name, e.g. `https://bonrosales.github.io/aivone/`.
