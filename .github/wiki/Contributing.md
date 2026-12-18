# Contributing

Thanks for improving this tool! 

## Quick Start

```bash
git clone https://github.com/jjv818/logbook2pdf.git
cd logbook2pdf

# Make changes to logbook.html and/or logbook2pdf.sh
# Test both!
```

## Code Structure

| File | Purpose |
|------|---------|
| `logbook.html` | Single-file web app (HTML+CSS+JS) |
| `logbook2pdf.sh` | CLI (bash + embedded Node.js) |
| `logbook2pdf.bat` | Windows drag-drop wrapper |
| `cloudflare-pages/` | Static deploy copy of `logbook.html` |
| `README.md` | User documentation |
| `LICENSE` | MIT License |

## Development Rules

### 1. Keep Both Implementations in Sync

**Every logic change must be applied to both:**
- `logbook.html` (JS section)
- `logbook2pdf.sh` (Node.js section)

The output PDFs **must be byte-identical** for the same input.

### 2. No External Dependencies

- `logbook.html` = zero deps, no CDN, works offline
- `logbook2pdf.sh` = Node.js stdlib only (fs, zlib, readline, path)
- No npm, no build step

### 3. Test Checklist

Before PR, verify:

| Test | Web App | CLI |
|------|---------|-----|
| Load `.txt` / paste | ✅ | ✅ |
| All prompts work | ✅ | ✅ |
| Preview table edits | ✅ | N/A |
| Cruise relief override | ✅ | ✅ |
| Generate PDF | ✅ | ✅ |
| PDF opens correctly | ✅ | ✅ |
| Totals match | ✅ | ✅ |
| iPhone Safari (HTTPS) | ✅ | N/A |

### 4. Sample Data

Test with `20261201.txt` (not in repo — add locally):
```bash
bash logbook2pdf.sh 20261201.txt
# Compare with web app output
```

---

## Code Style

### JavaScript (logbook.html)

- ES6+ (const/let, arrow functions, template literals)
- No transpilation — runs in browser directly
- `const $ = id => document.getElementById(id);` helper
- Functions grouped: parse → almanac → build → preview → PDF

### Bash/Node (logbook2pdf.sh)

- Embedded Node.js script via heredoc (`cat > "$GEN" <<'NODE_EOF'`)
- Node.js stdlib only
- `readline` for interactive prompts
- Mirrors `logbook.html` logic 1:1

---

## Adding Features

### New Prompt (Card)

1. Add HTML section in `logbook.html` (card with `<h2><span class="num">N</span>`)
2. Add prompt in `logbook2pdf.sh` (sequential `await q()`)
3. Store in config object (`readCfg()` / CLI variables)
4. Use in `buildEntries()` / `entries.map()`
4. Update preview if needed

### New Column in PDF

1. Add to `COLS` array in `buildPdf()` / PDF section
2. Add rendering in `renderPage()` / preview table
3. Update totals (`calcTotals`, `pvTotals`, `running`)
4. Test column alignment

### New Airport

Add to `APT` object (both files):
```js
NEWCODE:{icao:'NEWCODE',lat:XX.XXXX,lon:YY.YYYY}
```

---

## Pull Request Process

1. **Fork** → create feature branch (`feat/your-feature`)
2. **Commit** with conventional messages:
   - `feat: add carrier prefix option`
   - `fix: prevent null element error on load`
   - `docs: update cruise relief FAQ`
3. **Test** both implementations (see checklist above)
4. **Push** → open PR against `master`
5. **CI** (if configured) must pass
6. **Review** → merge → auto-deploy to Cloudflare Pages

---

## Release Process

```bash
# 1. Update version in README / package.json (if added)
# 2. Tag
git tag v1.2.0
git push --tags

# 3. GitHub Release auto-creates from tag
# 4. Cloudflare Pages auto-deploys from master
```

---

## Reporting Bugs

Use [GitHub Issues](https://github.com/jjv818/logbook2pdf/issues) with:

- **Title**: `[Bug] Brief description`
- **Body**:
  - Environment (browser/OS, or CLI + Node version)
  - Steps to reproduce
  - Expected vs actual behavior
  - Sample `.txt` (sanitized — remove names/regs)
  - Screenshot / console error if applicable

---

## Feature Requests

Use [GitHub Issues](https://github.com/jjv818/logbook2pdf/issues) with:

- **Title**: `[Feature] Brief description`
- **Body**: Use case, proposed UI/logic, any regulatory reference

---

## License

By contributing, you agree your contributions are licensed under **MIT License** (same as project).