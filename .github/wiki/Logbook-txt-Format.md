# Logbook .txt Format

The tool expects a **tab/space-separated** text file (merged export from Crewlink Mobile).

## Column Layout (in order)

| # | Column | Example | Notes |
|---|--------|---------|-------|
| 1 | Date | `2025/10/27` | YYYY/MM/DD |
| 2 | Flight | `250` | Number only (carrier prefix added) |
| 3 | From | `LHR` | Departure (ICAO/IATA) |
| 4 | To | `HKG` | Arrival (ICAO/IATA) |
| 5 | Reg | `B-XXX` | Aircraft registration |
| 6 | Off-block | `12:03` | UTC, hh:mm |
| 7 | On-block | `17:53` | UTC, hh:mm |
| 8 | Takeoffs | `1` | Integer |
| 9 | Landings | `1` | Integer |
| 10 | Night flag | `N` | Y/N (legacy, not used) |
| 11 | Commander | `JOHN DOE` | PIC name |

## Example Row

```
2025/10/27  250   LHR HKG   B-XXX  12:03  17:53  ...  1  1  N  JOHN DOE
```

## Simulator Sessions

Separate format (10+ spaces after date):

```
2025/10/23          777  P5
```

- Date + 10+ spaces + type + training code
- Parsed as simulator (2hr instrument + 4hr sim)

## How to Get the .txt

**Crewlink Mobile:**
1. Profile → Log Book
2. Select date range & criteria
3. Tap **Download** (saves `.txt` to device)
4. **OR** tap **Copy all** → paste into web app

## Parsing Details

- **Block Time** (duration `hh:mm`) is the first `hh:mm` token after registration
- **Time tokens after Block Time**: Off, Airborne, Landing, On (some missing on ground returns)
  - First = Off-block, Last = On-block
  - If 3+ tokens: 2nd = Airborne, 3rd = Landing
- **Block minutes** = `(on - off + 1440) % 1440` (handles midnight crossover)
- **Takeoffs/Landings** = next two integers
- **Auto-land** = Y/N if present
- **Commander** = remaining text

## Tested With

- **Crewlink Mobile** exports (primary)
- Other exports with same column layout may work

## Sample Data

See `20261201.txt` in repo (not committed — add your own)