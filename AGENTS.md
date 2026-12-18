# Logbook Project — Agent Context

## Project Purpose
Convert HKCAD pilot logbook exports (`.txt` from Crewlink Mobile) into **Form 407 Personal Flying Log Book** A3-landscape PDFs. Two implementations exist:
- **`logbook.html`** — Single-file web app (HTML + CSS + JS, no deps, runs offline)
- **`logbook2pdf.sh`** — Bash wrapper + embedded Node.js CLI (same logic, terminal-based)

Both produce **byte-identical PDF output** for the same inputs.

## Key Files
| File | Role |
|------|------|
| `logbook.html` | Portable web app — open locally on desktop/Android, or host for iPhone |
| `logbook2pdf.sh` | CLI entry point (bash + embedded Node) |
| `logbook2pdf.bat` | Windows wrapper (drag .txt onto it, needs Git Bash) |
| `cloudflare-pages/` | Ready-to-deploy static site (index.html = copy of logbook.html) |
| `20261201.txt` | Sample merged logbook export |
| `20261201.pdf` | Expected output from sample |
| `README.md` | Full user documentation |

## Core Logic (shared by both implementations)
1. **Parse .txt** — Sectors with UTC off/on-block, takeoffs, landings, commander, simulator
2. **Rank → Operating Capacity** — CN/FO/SO + takeoff/landing columns → P1 / P1 U/S / P2 / P2X
3. **Aircraft type** — Single fleet or mixed (per-entry)
4. **Day/Night split** — HKCAD night definition (sunset+30 min → sunrise−30 min, surface level) sampled along the great-circle route
5. **Remarks blk time** — format: `hh:mmz±1z` (e.g. `07:14z-21:07z`, `16:20z-06:13+1z`, `16:55-1z-06:11z`); carries `offDay`/`onDay` per row; parser defaults for manual entry
5. **Cruise relief** — Two factors (Australian <9.5hr block, Long-haul ≥9.5hr); auto for >8hr, prompt for 6–8hr
6. **Simulator sessions** — 2hr instrument + 4hr sim, capacity from training code (P*/I8/IR → P1 U/S)
7. **Preview & edit** — Full table editable; totals recalculated live
8. **PDF generation** — Form 407 A3 landscape, 18 rows/page, brought/carried forward totals

## Input Format (.txt)
Merged Crewlink export. Each flight row example:
```
2025/10/27  250   LHR HKG   B-XXX  12:03  17:53 ... 1     1    N     JOHN DOE
          date  flt  from to   reg  off  on       TO  LDG  night  commander
```
Columns: date, flight#, from, to, reg, off-block, on-block, ..., takeoff, landing, night-flag, commander

## Development Notes
- **No build step** — `logbook.html` is self-contained; edit directly
- **Keep both implementations in sync** — parser, Day/Night math, PDF layout must match
- **Test with `20261201.txt`** — Run both `bash logbook2pdf.sh 20261201.txt` and open `logbook.html` with same file
- **PDF internals** — Uncompressed streams, explicit white background rect, correct `/Parent` refs for iOS Safari/PDFKit

## Common Tasks
| Task | How |
|------|-----|
| Test CLI | `bash logbook2pdf.sh 20261201.txt` |
| Test web app | Open `logbook.html` in browser, load `20261201.txt` |
| Deploy | Drag `cloudflare-pages/` to Cloudflare Pages Direct Upload |
| Modify PDF layout | Edit `logbook.html` (JS `buildPDF()`) AND `logbook2pdf.sh` (Node `buildPDF()`) |
| Add aircraft type | Update type menus in both files |

## Don't
- Add external deps to `logbook.html` — must stay single-file, zero-CDN
- Change PDF output without testing both implementations
- Commit generated PDFs (except `20261201.pdf` as reference)