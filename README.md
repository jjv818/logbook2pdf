# HKCAD Form 407 Logbook Converter

Converts pilot logbook exports (tabular text) to **HKCAD Form 407 Personal Flying Log Book** PDF (A3 landscape).

Runs entirely offline in the browser or via command line. No data is uploaded, stored, or transmitted.

## Features
- Parses merged logbook `.txt` exports (sectors, UTC off/on-block, takeoffs, landings, commander, simulator sessions)
- Computes block hours, splits Day / Night using solar almanac at departure airport
- Supports Captain (CN), First Officer (FO), Second Officer (SO) rank logic
- Cruise relief factors for 3-man / 4-man crew with configurable threshold
- Mixed fleet (per-entry aircraft type) or single fleet
- Simulator session logging (2 hr instrument + 4 hr sim)
- Live editable preview with totals (brought forward / carried forward)
- Form 407 A3 landscape PDF: 18 rows/page, correct sub-columns, HKCAD layout
- Single-file HTML (no dependencies, works offline) + CLI wrapper

## Quick Start

### Web App (Recommended)
1. Download `logbook.html` and open in any desktop browser
2. Drag your logbook `.txt` onto the page, or paste the text
3. Answer the prompts (rank, aircraft type, cruise relief, etc.)
4. Review the preview table — edit any cell if needed
5. Click **Generate PDF** → save the `.pdf`

### Command Line
```bash
# Requires Node.js + bash (Git Bash on Windows)
bash logbook2pdf.sh your_logbook.txt
# Output: your_logbook.pdf next to the .txt
```

### iPhone / Mobile
Host `logbook.html` on any static HTTPS site (Cloudflare Pages, GitHub Pages, Netlify) and open the link in Safari. Local `.html` files don't run JavaScript on iOS.

## Input Format

The tool expects a tab/space-separated text file with these columns (in order):

| Column | Example | Notes |
|--------|---------|-------|
| Date | `2025/10/27` | YYYY/MM/DD |
| Flight | `250` | Number only (carrier prefix added automatically) |
| From | `LHR` | Departure airport (ICAO/IATA) |
| To | `HKG` | Arrival airport (ICAO/IATA) |
| Reg | `B-XXX` | Aircraft registration |
| Off-block | `12:03` | UTC, hh:mm |
| On-block | `17:53` | UTC, hh:mm |
| Takeoffs | `1` | Integer |
| Landings | `1` | Integer |
| Night flag | `N` | Y/N (legacy, not used for day/night calc) |
| Commander | `JOHN DOE` | PIC name |

> **Tested with Crewlink Mobile** (Profile → Log Book → Download → .txt). Other exports with the same column layout may work.

## Cruise Relief (Crew Composition Factors)

Cruise relief reduces logged hours to reflect only time at controls (bunk rest excluded).

| Factor | Typical Use | Range |
|--------|-------------|-------|
| **3-man crew factor** | 2 operating, 1 resting | 0.55–0.65 |
| **4-man crew factor** | 2 operating, 2 resting | 0.40–0.50 |

**Crossover threshold** (default 9.5 hr block time): flights below → 3-man factor; at/above → 4-man factor. Adjust to match your airline's rostering.

**Per-flight override:** In the preview table, the **Cruise relief** column lets you pick `Auto / 3-man / 4-man / Off` per row — handles edge cases (e.g. 9.5 hr sector with 3-man crew).

## Totals & Rounding
- Each row stores **pre-rounded** values so displayed `Day + Night = Instrument` exactly
- Column totals = direct sum of displayed row values (vertical consistency)
- Grand totals may differ ~0.1–0.2 hr from exact math — prioritises human-checkable consistency

## Deploy Your Own
Drag the `cloudflare-pages/` folder to [Cloudflare Pages Direct Upload](https://dash.cloudflare.com/pages) or connect a GitHub repo for auto-deploy on push.

## License
MIT License — see [LICENSE](LICENSE)

## Disclaimer
This is an unofficial tool. Crew are responsible for accurate logbook entries per CAD 54 / HKCAD requirements. Verify all outputs before use.