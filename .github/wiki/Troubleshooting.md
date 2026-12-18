# Troubleshooting

## Web App Errors

### "Script error: TypeError: can't access property 'addEventListener', $(...) is null"

**Cause:** Event listeners attached before DOM ready.
**Fix:** Ensure `logbook.html` has `DOMContentLoaded` wrapper (v1.1.0+).
**Workaround:** Reload page. If persists, open in desktop browser.

### "This preview is not running the app's scripts" (Red Banner)

**Cause:** Opened via WhatsApp in-app preview / iOS Files Quick Look / Android file picker.
**Fix:** 
- **iPhone:** Tap Share → "Open in Safari" or use hosted HTTPS link
- **Android:** Open in Chrome directly
- **Desktop:** Double-click `.html` works fine

### PDF Generation Fails / Empty PDF

**Cause:** No entries loaded, or browser blocked download.
**Fix:**
1. Check console (F12) for errors
2. Ensure `.txt` loaded (entries count > 0)
3. Allow popups/downloads for the site
4. Try "Download / Save PDF" vs "Open in new tab"

### iPhone: "Cannot Open File" / PDF Won't Save

**Cause:** iOS Files app restrictions.
**Fix:**
1. Tap **Download / Save PDF** → opens in Files → Downloads
2. Or **Share** → **Save to Files** → iCloud/On My iPhone
3. Or **Open in new tab** → Share → Save to Files

---

## CLI Errors

### "ERROR: node.js not found"

**Fix:**
```bash
# Install Node.js
# macOS: brew install node
# Windows: https://nodejs.org/
# Linux: apt install nodejs

# Or specify path:
NODE=/usr/local/bin/node bash logbook2pdf.sh file.txt
```

### "No parseable rows in file.txt"

**Cause:** `.txt` format mismatch.
**Fix:**
1. Check [Logbook .txt Format](Logbook-txt-Format)
2. Ensure columns: Date, Flight, From, To, Reg, Off, On, TO, LDG, Night, Commander
3. Open `.txt` in editor → verify tabs/spaces
3. Try "Copy all" from Crewlink → paste into web app

### "Cannot read property 'addEventListener' of null" (CLI)

**Cause:** Running in non-interactive shell without stdin.
**Fix:** Use interactive terminal (Git Bash, Terminal, not PowerShell ISE).

### Permission Denied (logbook2pdf.sh)

```bash
chmod +x logbook2pdf.sh
```

---

## Data Issues

### Day/Night Seems Wrong

- **Estimate only** — HKCAD night definition sampled along the great-circle route: half an hour after sunset to half an hour before sunrise, at surface level
- Actual at altitude and exact route may differ
- **Override:** Edit Day/Night cells in preview table
- Check airport coordinates in `APT` table (edit if missing); if either airport is missing, the calculation falls back to the departure point only

### Totals Don't Match Manual Sum

- **Feature, not bug** — see [Rounding & Totals](Rounding-and-Totals)
- Horizontal: Day + Night = Instrument (exact per row)
- Vertical: Column totals = sum of displayed values
- ±0.1–0.2 hr from exact math is expected

### Cruise Relief Factor Seems Off

- Check threshold (default 9.5 hr)
- Verify 3-man vs 4-man factor
- Override per row in preview (Auto/3M/4M/Off)
- See [Cruise Relief Factors](Cruise-Relief-Factors)

### Carrier Prefix Missing in PDF

- Card 2b: Carrier Prefix input (default "CX")
- Applied to Flight column, Remarks, PDF
- Clear for no prefix

---

## Performance

### Large Logbooks (>200 rows)

- Web app: May slow down in preview table
- CLI: Faster, no DOM overhead
- Consider splitting into multiple `.txt` files

### Mobile Browser Crashes

- Reduce logbook size
- Use desktop browser for generation
- Transfer PDF to phone via AirDrop/email/cloud

---

## Browser Compatibility

| Browser | Status |
|---------|--------|
| Chrome 90+ | ✅ Full support |
| Firefox 88+ | ✅ Full support |
| Safari 14+ | ✅ Full support |
| Edge 90+ | ✅ Full support |
| iOS Safari 14+ | ✅ (HTTPS only) |
| Chrome Android 90+ | ✅ |

---

## Getting Help

1. Check console (F12) for error messages
2. Search [GitHub Issues](https://github.com/jjv818/logbook2pdf/issues)
3. Open new issue with:
   - Browser / OS / CLI version
   - Error message / screenshot
   - Sample `.txt` (sanitized)
   - Steps to reproduce