# Day / Night Split — HKCAD Night Definition Along the Route

Day/Night hours are computed by sampling the flight's **great-circle route** minute by minute and applying the HKCAD definition of night at the aircraft's position.

## HKCAD Definition of Night

> "The time between half an hour after sunset and half an hour before sunrise, with sunset and sunrise determined at surface level."

Source: Air Navigation (Hong Kong) Order 1995 (Cap. 448C), as applied in HKCAD licensing/flight-test guidance (CAD 509(A), Form DCA 528 notes).

In clock terms, the night window at a given position is:

```
sunset + 30 min  →  sunrise − 30 min   (local time, surface level)
```

## Algorithm (Spencer 1971 Approximation)

1. Take each flight row's own date (`YYYY/MM/DD` from the `.txt`) and its off-block / on-block UTC minutes.
2. For each minute of the sector (`t = 0 … block − 1`):
   1. **Interpolate position** along the great-circle path from departure to destination (`gcPoint(lat1, lon1, lat2, lon2, f = t / block)`).
   2. **Local solar date** at that position and UTC minute → day of year `n` (`dayOfYearFromMs`). This handles the date line and rows whose UTC off-block minute is negative or spills into the next UTC day.
   3. **Sunset / sunrise UTC** at the aircraft's latitude/longitude for day `n`:
      - Civil twilight: −0.833° solar elevation (surface level)
      - `cos(H) = (sin(−0.833°) − sin(lat)·sin(δ)) / (cos(lat)·cos(δ))`
      - `H = arccos(...)` → hour angle
      - Sunrise (local solar minutes) = `720 − 4·lon − EqT − 4·H`
      - Sunset = `720 − 4·lon − EqT + 4·H`
   4. **Night test** (modular 1440-minute arithmetic):
      - `start = (sunset + 30) mod 1440`
      - `len = (sunrise − 30 − (sunset + 30)) mod 1440`
      - Minute is **Night** iff `((utcMin − start) mod 1440) ≤ len`; otherwise **Day**
   5. Increment night minutes if the test is true.
3. **Day minutes** = block minutes − night minutes; convert both to hours (÷60).

`day + night = block` exactly for every sector.

## Why Along the Route?

- The HKCAD definition determines night by sunset/sunrise at surface level — evaluated at the aircraft's position at each minute, not at the departure airport only.
- On long-haul sectors the aircraft can outrun sunset/sunrise or cross the date line, so a single departure-airport window is wrong:
  - **HKG → North America** (eastbound) and **North America → HKG** (westbound)
  - **HKG ↔ Europe** (westbound/eastbound across Eurasia)
  - **HKG ↔ Australia / New Zealand** (north–south across the equator)
- Great-circle routes near the poles (e.g. HKG–JFK reaches ~70–85°N) are handled by the polar-day/polar-night branches.

## Airport Coordinates

Built-in ICAO/IATA → lat/lon table (~100 airports) in the `APT` object.

**Fallback**: if either `from` or `to` is missing from `APT`, the calculation evaluates the departure point only (same HKCAD rule, fixed position, row's date).

**Add custom airports** by editing the `APT` object in `logbook.html` / `logbook2pdf.sh`.

## Polar Edge Cases

| Condition (`arg`) | Result per minute |
|-------------------|-------------------|
| `arg >= 1` (sun never rises, polar night) | Night |
| `arg <= −1` (sun never sets, polar day) | Day |
| `−1 < arg < 1` | Normal sunset + 30 → sunrise − 30 test |
| Latitude > 66.5° | Handled automatically |

## Worked Examples (`20261201.txt` sample)

| Date | Flt | Route | Block | Day | Night |
|------|-----|-------|-------|-----|-------|
| 2025/10/15 | 815 | YVR–HKG | 13h53 | 13:53 | 00:00 |
| 2025/10/25 | 251 | HKG–LHR | 14h36 | 00:47 | 13:49 |
| 2025/10/27 | 250 | LHR–HKG | 12h03 | 05:11 | 06:52 |
| 2025/11/06 | 885 | LAX–HKG | 15h46 | 13:56 | 01:50 |
| 2026/01/04 | 873 | SFO–HKG | 15h31 | 00:14 | 15:17 |
| 2026/05/03 | 181 | HKG–SYD | 8h42 | 04:36 | 04:06 |
| 2026/05/05 | 100 | SYD–HKG | 9h23 | 06:15 | 03:08 |
| 2026/10/31 | 830 | HKG–JFK | 15h02 | 09:30 | 05:32 |

## Accuracy

- **Estimate only** — actual sunrise/sunset at altitude and exact position may differ slightly
- Surface level per HKCAD; civil twilight (−0.833°)
- Minute-by-minute great-circle sampling; no wind/ATC routing deviations
- **Override**: Edit Day/Night cells in preview table before PDF
