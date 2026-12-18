# HKCAD 407 Logbook Converter

Converts pilot logbook exports (tabular text, crewlink format) to **HKCAD Form 407 Personal Flying Log Book** PDF (A3 landscape).

Runs entirely offline in the browser or via command line. No data is uploaded, stored, or transmitted.

## Live Demo
**[https://logbook2pdf.nev3v3.workers.dev/](https://logbook2pdf.nev3v3.workers.dev/)** — hosted on Cloudflare Workers

> **Just want to use it?** Open the live demo link above and you're done — nothing to install.
> This repo is for **hosting it yourself** (your own copy / domain) or **running it locally** offline.

## Features
- Parses merged logbook `.txt` exports (sectors, UTC off/on-block, takeoffs, landings, commander, simulator sessions)
- Computes block hours, splits Day / Night along the great-circle route using the HKCAD night definition
- Supports Captain (CN), First Officer (FO), Second Officer (SO) rank logic
- Cruise relief factors for 3-man / 4-man crew with configurable threshold
- Mixed fleet (per-entry aircraft type) or single fleet
- Simulator session logging (2 hr instrument + 4 hr sim)
- Live editable preview with totals (brought forward / carried forward)
- Form 407 A3 landscape PDF: 18 rows/page, correct sub-columns, HKCAD layout
- Single-file HTML (no dependencies, works offline) + CLI wrapper

## Quick Start

### Just want to use it?
Open the **[Live Demo](https://logbook2pdf.nev3v3.workers.dev/)** — no install, no setup. Done.

### Self-host / run locally (this repo)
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

## FAQ

> **Comments, feedback, bug reports or suggestions?** Please post them on the [GitHub repository](https://github.com/jjv818/logbook2pdf) / [issue tracker](https://github.com/jjv818/logbook2pdf/issues). The same FAQ is also shown inside the [live app](https://logbook2pdf.nev3v3.workers.dev/#faq).

### Does this tool collect or store my logbook data?
No. All processing happens entirely on your device — the `.txt` file, form answers, and generated PDF never leave your browser or phone. No data is uploaded to any server, logged, or transmitted anywhere.

### How does it work offline?
The entire tool (parsing the `.txt`, computing day/night blocks, applying cruise relief, building the PDF) runs client-side in JavaScript. No external libraries, no CDN, no network required. Once the page is loaded, you can disconnect from the internet and it continues to work.

### Why can't I just open the .html file from WhatsApp/Files on iPhone?
WhatsApp's in-app preview and iOS Files Quick Look do not execute JavaScript. Since the app is a single-page JavaScript application, the preview shows a red banner *"This preview is not running the app's scripts"* and buttons cannot respond. The only one-tap path is a hosted HTTPS link so tapping the link opens the page in the browser where JavaScript runs.

### Can I use this without a web host — just double-click the .html?
On desktop, yes — any browser opens local `.html` files and runs JavaScript. On iPhone, no — local `.html` files cannot be opened in Safari from Files or WhatsApp preview.

### What if I get a script error in the browser?
The app shows the error in red above the buttons. Try reloading the page. If it keeps happening, open the `.html` in a desktop browser, or host it and test from the link.

### What prompts appear on the page?
When the form loads, the script runs `loadTxt()` on your `.txt` and then asks for answers in this order:

1. **Rank** (CN / FO / SO): decides which Day/Night sub-column receives the hours for each flight. **CN** → all flights P1. **FO** → P1 U/S only when BOTH takeoff and landing are accomplished, otherwise P2. **SO** → all flights P2X (SO only does cruise relief). **SO under training: select FO** — P1(U/S) will be counted when there is a takeoff and landing. If you are an FO undergoing upgrade training, a follow-up prompt asks for your **upgrade date**: flights before that date use SO logic (P2X), on/after use FO logic.
2. **FO upgrade training** (shown only when rank = FO): choose Yes and enter a date — before the date ⇒ P2X (SO logic), on/after ⇒ P1 U/S or P2 (FO logic).
3. **Mixed fleet** (yes/no): if **yes**, you must pick an aircraft type for *every* flight row; if **no** (or default **n**), one type (globalType) is used for all entries.
4. **Aircraft type**: dropdowns list A300, A320, A321, A333, A359, A35K, B738, B744, B748, B773ER, B777, PA-28. Per-row selections only when mixed fleet. If your desired type is not in the dropdown, you can edit it directly in the preview table at the end.
5. **Global type**: aircraft type applied to all entries when not mixed.
6. **Cruise relief** (yes/no): per flight, shown only when cruise relief is enabled in card 3; choose Auto / 3-man / 4-man / Off per row in card 3's list and in the preview (only for non-sim rows).
7. **3-man crew factor** (input 0–1): share of block time below the crossover threshold (default 9.5 hr).
8. **4-man crew factor** (input 0–1): share of block time at/above the crossover threshold.
9. **Simulator sessions**: choose type from the `.txt` (e.g. `P5`, `P6` → normalizes `777`→`B777`); default simulator no. = 14, reg = CPA14.
10. **Takeoff / landing columns**: columns 10 & 11 of each row (`date  flight  reg  PIC  co-pilot  block hrs …`). Example row: `2025/10/27  250   LHR HKG   B-XXX  12:03  17:53 ... 1  1  N  JOHN DOE`.

### What happens if I leave some cells blank?
The script treats missing values as zero where appropriate (day/night, block hours, capacity) and still computes totals. Press **Reset manual edits** to restore computed values after editing/deleting rows.

### How is the "no upload" guarantee enforced?
The tool never sends the `.txt` to any server. The generated PDF is written locally in memory and saved to disk next to the `.txt`. Only the final file leaves the device.

### How are Day / Night flying times calculated?
**HKCAD definition of night:** *"The time between half an hour after sunset and half an hour before sunrise, with sunset and sunrise determined at surface level."* — Air Navigation (Hong Kong) Order 1995 (Cap. 448C), as applied in HKCAD licensing guidance (CAD 509(A)) and the Form DCA 528 notes.

For each flight sector, the script samples the flight **along its great-circle route** minute by minute from off-block to on-block. At each minute it computes the aircraft's position from the departure and destination airport coordinates, determines the local solar date at that position, and evaluates a **solar almanac formula** (Spencer 1971, surface-level civil twilight at −0.833° elevation) to get sunset and sunrise at the aircraft's position:

- **Night** = minutes when local time at the aircraft is between sunset + 30 minutes and sunrise − 30 minutes
- **Day** = total block minutes − night minutes

Evaluating at the aircraft's position (rather than the departure airport only) matters on long-haul sectors where the aircraft outruns sunset/sunrise or crosses the date line — e.g. HKG↔North America, HKG↔Europe and HKG↔Australia.

These totals (in hours) are placed into the appropriate **Day P1 / P1(U/S) / P2-P2X / P-UT** and **Night P1 / P1(U/S) / P2-P2X / P-UT** sub-columns based on your **Rank** and the flight's **Operating Capacity** (determined from takeoff/landing flags for FO; always P1 for CN; always P2X for SO).

**Polar edge cases**: at the aircraft's position, 24-hour sun (polar day) counts as Day and 24-hour darkness (polar night) counts as Night. Routes passing near the poles (e.g. HKG–JFK great-circle) can show Day/Night transitions along the flight.

If either airport is missing from the built-in coordinate table, the calculation falls back to the departure airport only (same HKCAD rule).

The result is an **estimate** — actual sunrise/sunset at altitude and exact position may differ slightly. You can always override any Day/Night cell in the preview table before generating the PDF.

### Why do Day + Night sometimes not exactly equal Instrument in the totals?
Each flight row stores **pre-rounded** values so that the displayed cells are internally consistent:

- For regular flights: **displayed Day + displayed Night = displayed Instrument** in every row.
- For simulator sessions: Day = Night = 0, Instrument = 2.0 (simulator time goes to Instrument flying, not Day/Night).

The rounding uses a `splitConsistent()` method: the exact Day/Night split is proportionally scaled so their 1-decimal-place rounded values sum exactly to the rounded Instrument total. This means the numbers you see on screen/PDF **always add up correctly by eye**.

**Trade-off**: the grand totals (carried-forward row) may differ by ~0.1–0.2 hr from the mathematically exact sum of full-precision values. We prioritise human-checkable consistency over theoretical precision.

**Vertical consistency**: column totals (carried-forward row) are the **direct sum of the displayed row values** — no re-rounding. Add the Day cells down any column and you'll get the Day total. Same for Night and Instrument.

### How does cruise relief work — what are the 3-man / 4-man factors and the threshold?
Cruise relief reduces the block hours you log to reflect only the time you're actually at the controls (rest in bunk doesn't count). The tool uses two **crew-composition factors**:

- **3-man crew factor** — for sectors typically flown with 3 pilots (2 operating, 1 resting). Typical range: 0.55–0.65.
- **4-man crew factor** — for sectors typically flown with 4 pilots (2 operating, 2 resting). Typical range: 0.40–0.50.

A **crossover threshold** (default 9.5 hr block time) decides which factor applies automatically: flights **below** the threshold get the 3-man factor; flights **at/above** get the 4-man factor. You can change the threshold to match your airline's rostering (e.g. 9.0, 10.0).

**Per-flight override in preview:** The **Cruise relief** column lets you pick **Auto / 3-man / 4-man / Off** for each row individually. This handles edge cases like HKG–AKL (~9.5 hr, 3-man crew) where the automatic threshold would pick the wrong factor. Color coding: **thick left border** on the CR cell and affected hours (Day/Night/Instr) — 3-man = amber, 4-man = dark green, Off = red, Auto = gray.

**6–8 hr flights list:** In card 3, flights between 6–8 hr block time are shown with a dropdown (Auto/3-man/4-man/Off) so you can set defaults before preview. The preview table lets you fine-tune each row.

**Flights under 6 hr** never get a factor (factor 1.0). **Flights over 8 hr** get a factor automatically (Auto mode). **6–8 hr flights** are listed in card 3 for you to set a default — Auto applies the threshold-based factor, 3-man/4-man force a specific factor, Off disables it entirely.

**Day/Night split and manual adjustment:** the factor multiplies the computed Day and Night hours by the same factor (a proportional split). It cannot know which part of the flight you were actually at the controls. If actual conditions differ (e.g. rest was taken during the day and you flew at night), edit the **Day / Night** cells for that row in the preview table — totals recalculate live.

## Deploy Your Own
Drag the `cloudflare-pages/` folder to [Cloudflare Pages Direct Upload](https://dash.cloudflare.com/pages) or connect a GitHub repo for auto-deploy on push.

## License
MIT License — see [LICENSE](LICENSE)

## Disclaimer
This is an unofficial tool. Crew are responsible for accurate logbook entries per CAD 54 / HKCAD requirements. Verify all outputs before use.

---

## How It Works — Technical Details

This section documents the internal logic for transparency and reproducibility.

### 1. Input Parsing (`parseTxt`)
- Reads the merged Crewlink `.txt` line by line
- **Simulator sessions**: matched by regex `YYYY/MM/DD` + 10+ spaces + type + code (e.g. `2025/10/23  777  P5`)
- **Flight sectors**: first token = date, second = flight number (digits only), then From/To until first `hh:mm` token (Block Time duration)
- **Time tokens after Block Time**: Off-block, Airborne, Landing, On-block (some may be missing on ground returns)
  - First time token = Off-block, last = On-block
  - If 3+ tokens: 2nd = Airborne, 3rd = Landing
- **Block minutes** = `(on - off + 1440) % 1440` (handles midnight crossover)
- **Takeoffs/Landings** = next two integers after times
- **Auto-land** = Y/N if present
- **Commander** = remaining text

### 2. Rank → Operating Capacity
| Rank | Logic |
|------|-------|
| **CN** (Captain) | Always P1 (PIC logs P1 per regulation) |
| **FO** (First Officer) | P1 U/S if **both** takeoff > 0 AND landing > 0; otherwise P2 |
| **SO** (Second Officer) | Always P2X (cruise relief only) |
| **FO upgrade training** | If enabled + date set: flights **before** date use SO logic (P2X); on/after use FO logic |

### 3. Day / Night Split (HKCAD Night Definition, Along the Route)
- **HKCAD definition**: *"The time between half an hour after sunset and half an hour before sunrise, with sunset and sunrise determined at surface level."* (Air Navigation (Hong Kong) Order 1995, Cap. 448C; CAD 509(A) / Form DCA 528 notes)
- Each sector sampled **minute by minute along the great-circle route** from off-block to on-block:
  - Aircraft position interpolated between departure and destination airport coordinates (`APT` table)
  - Local solar date at that position (handles the date line and negative / next-day UTC minutes)
  - **Solar position** (Spencer 1971 approximation): day of year → solar declination + equation of time
  - Sunset/sunrise at the aircraft's lat/lon (surface-level civil twilight, −0.833°)
  - Minute is **Night** iff local time at the aircraft is between sunset + 30 min and sunrise − 30 min; otherwise **Day**
- **Day minutes** = block minutes − night minutes; convert to hours (÷60)
- **Per-row date** is used (not the first row's date)
- **Polar edge cases**: 24h sun (polar day) → Day; 24h dark (polar night) → Night
- **Fallback**: if either airport is missing from `APT`, evaluate the departure point only (same rule)

### 4. Cruise Relief Factors
- **Two factors**: 3-man crew factor (below threshold), 4-man crew factor (at/above threshold)
- **Threshold** default 9.5 hr block time (configurable)
- **Application rules**:
  - Block > 8 hr → Auto (uses threshold)
  - Block 6–8 hr → user sets default per flight (Auto/3M/4M/Off) in card 3
  - Block < 6 hr → never (factor 1.0)
- **Per-flight override** in preview: `Auto / 3-man / 4-man / Off`
- **Logged hours** = block hours × factor
- **Day/Night/Instrument** all multiplied by same factor

### 5. Simulator Sessions
- Logged as: Instrument 2.0 hr, Simulator 4.0 hr, Day/Night = 0
- **Training code** from `.txt` (P5, P6, Q1, etc.)
- **Default capacity**: CN → P1; others → P1 U/S if code starts with P or is I8/IR, else P/UT
- **Registration**: CPA + number (default 14, editable)
- **PIC**: CN → SELF; others → blank

### 6. Carrier Prefix
- User input (default "CX"), applied as prefix to flight number
- Used in: Flight column, Journey column, Remarks, PDF

### 7. Rounding Consistency (`splitConsistent`)
- Exact Day + Exact Night = Exact Instrument (per flight)
- Rounded to 1 decimal place **preserving the sum**:
  - `rounded_instr = round(exact_instr, 1)`
  - `rounded_day = round(exact_day / exact_instr * rounded_instr, 1)`
  - `rounded_night = rounded_instr - rounded_day`
- Result: displayed `Day + Night = Instrument` **exactly** in every row
- **Vertical totals** = direct sum of displayed row values (no re-rounding)

### 8. Totals Brought / Carried Forward
- User enters previous-page totals (all sub-columns)
- Each PDF page: 18 rows max
- **Brought-forward row** at top = previous page's carried-forward (or user input on page 1)
- **Carried-forward row** at bottom = brought-forward + sum of page rows
- Next page uses this as its brought-forward

### 9. PDF Generation (Form 407 A3 Landscape)
- **Page size**: 1190.55 × 841.89 pt (A3 landscape)
- **Columns**: Date, Type, Reg, PIC, Co-pilot, Capacity, Journey, TO, LDG,
  Day P1/P1(U/S)/P2/P2X, Night P1/P1(U/S)/P2/P2X, Instrument, Simulator, Remarks
- **Font**: Helvetica / Helvetica-Bold (built-in, no embedding)
- **Streams**: Uncompressed (valid PDF, works offline, no zlib)
- **iOS fix**: Explicit white page background rect (prevents dark mode text invisibility)
- **Parent refs**: Correct `/Parent` for PDFKit/iOS Safari compatibility

### 10. Mixed Fleet
- If enabled: per-entry aircraft type dropdown in card 2
- If disabled: single global type for all entries
- Type appears in Type column and PDF

### 11. FO Upgrade Training
- Optional: enable + date
- Flights before date → SO logic (P2X)
- Flights on/after date → FO logic (P1 U/S if TO+LDG, else P2)

### 12. CN PIC Override
- "Are you PIC of every flight?" (default Yes)
- If No: select rows where PIC ≠ SELF
- Preview allows manual PIC edit per row

### 13. Preview Table (Live Editing)
- All cells editable → totals update instantly
- CR column dropdown: `Auto / 3-man / 4-man / Off`
- Color coding: thick left border on CR cell + affected Day/Night/Instr cells
  - 3-man = amber, 4-man = dark green, Off = red, Auto = gray
- Delete row (✕), insert row (＋), reset edits button

### 14. Output Files
| File | Purpose |
|------|---------|
| `logbook.html` | Single-file web app (HTML+CSS+JS, no deps, offline) |
| `logbook2pdf.sh` | CLI (bash + embedded Node.js) |
| `logbook2pdf.bat` | Windows drag-drop wrapper (calls .sh via Git Bash) |
| `cloudflare-pages/index.html` | Static deploy copy of logbook.html |

Both implementations share identical logic and produce byte-identical PDFs.
