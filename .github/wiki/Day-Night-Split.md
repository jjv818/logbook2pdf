# Day / Night Split — Solar Almanac

Day/Night hours are computed from **departure airport coordinates** using a solar position algorithm.

## Algorithm (Spencer 1971 Approximation)

1. **Day of Year** → solar declination (δ) + equation of time (EqT)
2. **Sunrise/Sunset UTC** at departure airport (lat/lon):
   - Civil twilight: -0.833° solar elevation
   - `cos(H) = (sin(-0.833°) - sin(lat)·sin(δ)) / (cos(lat)·cos(δ))`
   - `H = arccos(...)` → hour angle
   - Sunrise = 12:00 - H/15 - EqT/60
   - Sunset = 12:00 + H/15 - EqT/60
3. **Night Window** = Sunset → next Sunrise (UTC minutes)
4. **Sector Overlap**: Off-block → On-block (UTC minutes, midnight crossover handled)
5. **Night Minutes** = overlap with night window
6. **Day Minutes** = block minutes − night minutes

## Airport Coordinates

Built-in ICAO → lat/lon table (~100 airports). Unknown airports default to (0,0) → equator.

**Add custom airports** by editing the `APT` object in `logbook.html` / `logbook2pdf.sh`.

## Polar Edge Cases

| Condition | Result |
|-----------|--------|
| 24h sun (polar day) | Entire sector = **Day** |
| 24h dark (polar night) | Entire sector = **Night** |
| Latitude > 66.5° | Handled automatically |

## Accuracy

- **Estimate only** — actual sunrise/sunset at altitude/position may differ
- Based on departure airport (not route midpoint)
- Civil twilight definition (standard aviation)
- **Override**: Edit Day/Night cells in preview table before PDF

## Example

```
HKG (22.308°N, 113.915°E) → LHR (51.470°N, 0.454°W)
Date: 2025/10/27
Off: 12:03Z  On: 17:53Z  Block: 5h50m
→ Day: 3.2h  Night: 2.5h
```

## Why Departure Airport?

- HKCAD Form 407 uses **departure** for day/night determination
- Standard aviation practice for logbook entries
- Simpler than route-segment integration