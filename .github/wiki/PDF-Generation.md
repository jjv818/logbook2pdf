# PDF Generation — Form 407 A3 Landscape

## Page Specification

| Property | Value |
|----------|-------|
| Page size | **A3 Landscape** (1190.55 × 841.89 pt) |
| Rows per page | **18** |
| Font | Helvetica / Helvetica-Bold (built-in, no embedding) |
| Streams | **Uncompressed** (valid PDF, works offline, no zlib) |

## Column Layout

| Col | Header | Width | Align |
|-----|--------|-------|-------|
| 1 | Date | 48 | Center |
| 2 | Type | 38 | Center |
| 3 | Registration | 46 | Center |
| 4 | PIC | 64 | Left |
| 5 | Co-pilot/Student | 54 | Center |
| 6 | Capacity | 56 | Center |
| 7 | Journey (From-To, Times) | 148 | Left |
| 8 | Take-offs | 30 | Center |
| 9 | Landings | 32 | Center |
| 10-13 | Day P1 / P1(U/S) / P2/P2X / P/UT | 30-34 | Right |
| 14-17 | Night P1 / P1(U/S) / P2/P2X / P/UT | 30-34 | Right |
| 18 | Instrument Flying | 46 | Right |
| 19 | Simulator Time | 44 | Right |
| 20 | Remarks | 200 | Left |

## Totals Rows (Per Page)

### Brought Forward (Top)
- Page 1: User-entered totals (Card 4)
- Page 2+: Previous page's Carried Forward

### Carried Forward (Bottom)
- Brought Forward + sum of all rows on this page
- Becomes next page's Brought Forward

## iOS / PDFKit Compatibility Fixes

| Issue | Fix |
|-------|-----|
| Dark mode invisible text | Explicit **white page background rect** (`1 g 0 0 W H re f 0 g`) |
| Broken parent refs | Correct `/Parent 2 0 R` on every page |
| Font fallback | Helvetica (standard 14 fonts, always available) |

## Remarks Column

Each row includes:
```
FLTNUM FROM-TO
blk time: OFF-ON XhrYmin
flt time: AIRBORNE-LANDING XhrYmin AUTOLAND Y/N
```

## Implementation

- **Single function**: `buildPdf(entries, broughtForward, infoStr)`
- **No dependencies** — pure JS, generates PDF bytes
- **Output**: `Blob` → `URL.createObjectURL()` → download
- **Byte-identical** between web app and CLI

## CLI Output

```
WROTE 20261201.pdf
  pages: 3   logbook rows: 54 (18 per page)
  totals carried forward: T/O=0  LDG=0  day=[273.4, 0.0, 0.0, 0.0]  night=[344.1, 0.0, 0.0, 0.0]  instr=631.5  sim=28.0
```

## Verification

- Open PDF in Adobe Reader / Preview / browser
- Check: 18 rows/page, totals chain correctly, formatting matches paper Form 407
- iOS Safari / Files: white background, black text visible