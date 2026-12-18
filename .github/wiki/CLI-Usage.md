# CLI Usage — `logbook2pdf.sh`

## Requirements

- **Node.js** (v14+)
- **Bash** (Git Bash on Windows, native on Linux/macOS)

## Installation

```bash
# Clone repo
git clone https://github.com/jjv818/logbook2pdf.git
cd logbook2pdf

# Or download logbook2pdf.sh directly
curl -O https://raw.githubusercontent.com/jjv818/logbook2pdf/main/logbook2pdf.sh
chmod +x logbook2pdf.sh
```

## Usage

```bash
# Basic
bash logbook2pdf.sh your_logbook.txt

# With Node path (if not in PATH)
NODE=/usr/local/bin/node bash logbook2pdf.sh your_logbook.txt

# Output: your_logbook.pdf (next to .txt)
```

## Windows

```cmd
# Option 1: Git Bash (recommended)
# Right-click .txt → "Open with Git Bash" → runs logbook2pdf.sh

# Option 2: logbook2pdf.bat (drag .txt onto it)
# Requires Git Bash installed at C:\Program Files\Git\bin\bash.exe
```

## Interactive Prompts (In Order)

| # | Prompt | Example |
|---|--------|---------|
| 1 | Rank | `1` (CN) / `2` (FO) / `3` (SO) |
| 2 | FO Upgrade Training | `y` / `n` → date `YYYY-MM-DD` |
| 2b | Carrier Prefix | `CX` / `KA` / (blank) |
| 3 | Aircraft Type | `1`–`12` / `y` (mixed) |
| 4 | Cruise Relief | `y` / `n` |
| 4a | Threshold (hr) | `9.5` |
| 4b | 3-man factor | `0.6` |
| 4c | 4-man factor | `0.45` |
| 5 | 6–10 hr flights | `1`=Auto `2`=3M `3`=4M `4`=Off |
| 6 | Simulator Sessions | Capacity `1`–`5`, Reg `14` |
| 7 | Totals Brought Forward | All sub-columns |

## Preview & Edit

```
PREVIEW — 54 entries will go into the PDF:
  # Date        Type  Reg    Cap  CR  Journey        TO LDG Day P1/...  Night P1/...  Instr  Sim  Remarks
  1 13 Oct 2025 A300  B-XXX  P1   Au  VHHH-CYVR       0  0  7.2/0...  4.4/0...      11.6  0.0  CX814...
```

**Commands:**
| Input | Action |
|-------|--------|
| `7` | Edit row 7 (all fields) |
| `c7` | Cycle cruise relief: Auto → 3-man → 4-man → Off |
| `d7` | Delete row 7 |
| `Enter` | Generate PDF |

## Editing a Row

All fields prompted with current value in `[brackets]` — press Enter to keep.

Cruise relief mode:
```
Cruise relief mode: 1) Auto  2) 3-man  3) 4-man  4) Off
Cruise relief mode [1-4] (current: 1=Auto, Auto (threshold 9.5hr: 3-man)):
```

## Non-Interactive Mode

Pipe answers via stdin (one per line):

```bash
# Example: CN, no upgrade, carrier CX, A300, no cruise relief, all defaults
printf "1\nn\nCX\n1\nn\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n" | bash logbook2pdf.sh logbook.txt
```

## Output

```
WROTE /path/to/logbook.pdf
  pages: 3   logbook rows: 54 (18 per page)
  totals carried forward: T/O=0  LDG=0  day=[273.4, 0.0, 0.0, 0.0]  night=[344.1, 0.0, 0.0, 0.0]  instr=631.5  sim=28.0

Done: logbook.pdf
(PDF written next to the .txt)
```

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | Error (parse failed, Node not found, etc.) |

## Environment Variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `NODE` | `node` | Node.js binary path |