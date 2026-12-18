# Installation & Usage

## Web App (Recommended)

### Option 1: Use Hosted Version
Open: **[https://logbook2pdf.nev3v3.workers.dev/](https://logbook2pdf.nev3v3.workers.dev/)**

### Option 2: Run Locally (Desktop)
1. Download `logbook.html` from the [latest release](https://github.com/jjv818/logbook2pdf/releases) or clone the repo
2. Double-click `logbook.html` — opens in your default browser
3. Works offline after first load

> **Note:** On iPhone/iPad, local `.html` files **cannot** run JavaScript in Safari. You must use the hosted version or host it yourself (see [Deployment](Deployment)).

### Option 3: Host Your Own
See [Deployment](Deployment) for Cloudflare Pages, GitHub Pages, Netlify, etc.

---

## Step-by-Step (Web App)

1. **Load your logbook**
   - Drag `.txt` onto the page, **OR**
   - Click "Paste text instead" → paste → "Use pasted text"

2. **Answer prompts** (in order):
   - **Rank**: CN / FO / SO
   - **FO Upgrade Training** (if FO): Yes + date
   - **Carrier Prefix**: Default "CX" (change or leave blank)
   - **Aircraft Type**: Single fleet or Mixed (per-entry)
   - **Cruise Relief**: Yes/No → factors + threshold
   - **6–10 hr flights**: Set default factor per flight
   - **Simulator Sessions**: Capacity + registration
   - **Totals Brought Forward**: Previous page totals

3. **Review Preview Table**
   - Every cell editable — totals update live
   - **Cruise relief** column: Auto / 3-man / 4-man / Off per row
   - Color coding: 3-man=amber, 4-man=green, Off=red, Auto=gray
   - Delete row (✕), Insert row (＋), Reset edits

4. **Generate PDF** → Download / Save

---

## Keyboard Shortcuts (Preview Table)

| Key | Action |
|-----|--------|
| `Tab` / `Shift+Tab` | Next / previous cell |
| `Enter` | Next cell (wraps) |
| `Escape` | Blur current input |

---

## Data Privacy

- **No uploads** — `.txt`, form answers, PDF all processed locally
- **No analytics, no cookies, no tracking**
- Works fully offline after first load