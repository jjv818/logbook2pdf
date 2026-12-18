# Deployment — Host Your Own

## Cloudflare Pages (Recommended)

### Connect to Git (Auto-Deploy)

1. Cloudflare Dashboard → **Pages** → **Connect to Git**
2. Select **GitHub** → Authorize → Pick `jjv818/logbook2pdf`
3. **Build settings:**
   - Build command: *(leave empty)*
   - Build output directory: `cloudflare-pages`
   - Root directory: `/`
4. **Deploy** → auto-deploys on every push to `master`

### Direct Upload (One-Time)

1. Cloudflare Dashboard → **Pages** → **Upload assets**
2. Drag `cloudflare-pages/` folder
3. Deploy

### Custom Domain

1. Pages → Your project → **Custom domains**
2. Add `logbook.yourdomain.com`
3. Cloudflare handles SSL auto

---

## GitHub Pages

1. Repo Settings → **Pages**
2. Source: **Deploy from branch** → `master` → `/cloudflare-pages`
3. Save → `https://<user>.github.io/logbook2pdf/`

---

## Netlify

1. Netlify Dashboard → **Add new site** → **Import from Git**
2. Pick repo → Build command: *(empty)* → Publish: `cloudflare-pages`
3. Deploy

---

## Vercel

```bash
npx vercel deploy cloudflare-pages
```

---

## Local HTTPS for iPhone Testing

```bash
# Using npx serve
npx serve cloudflare-pages --ssl-cert localhost.pem --ssl-key localhost-key.pem

# Or mkcert
mkcert localhost
npx serve cloudflare-pages --ssl-cert localhost.pem --ssl-key localhost-key.pem -p 443
```

Then open `https://localhost` on iPhone (trust cert in Settings).

---

## Cloudflare Workers (Current Live Demo)

The live demo at `https://logbook2pdf.nev3v3.workers.dev/` uses a **Cloudflare Worker** that serves `logbook.html` with proper headers.

**wrangler.toml:**
```toml
name = "logbook2pdf"
main = "worker.js"
compatibility_date = "2024-01-01"

[site]
bucket = "./cloudflare-pages"
```

**worker.js:**
```js
export default {
  async fetch(request, env, ctx) {
    return env.ASSETS.fetch(request);
  }
};
```

Deploy:
```bash
npm install -g wrangler
wrangler login
wrangler deploy
```

---

## Required Headers

| Header | Value | Purpose |
|--------|-------|---------|
| `Content-Security-Policy` | `default-src 'self'; script-src 'self'; style-src 'self'` | Security |
| `X-Frame-Options` | `DENY` | Clickjacking protection |
| `Referrer-Policy` | `same-origin` | Privacy |

Cloudflare Pages adds these automatically.

---

## iPhone Notes

- **Local `.html` files don't run JS** on iOS Safari
- **Must use HTTPS** (Pages, Workers, Netlify, etc.)
- **Share → Open in Safari** from WhatsApp/Files
- **Add to Home Screen** for app-like experience