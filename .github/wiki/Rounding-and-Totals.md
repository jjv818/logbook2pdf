# Rounding & Totals — Human-Checkable Consistency

## The Problem

Standard rounding: `round(sum(exact))` ≠ `sum(round(each))`

Example:
- Row 1: 3.45 → 3.5
- Row 2: 3.45 → 3.5
- Sum of displayed: 7.0
- Exact sum: 6.90 → 6.9
- **Mismatch: 7.0 vs 6.9**

## Our Solution: Pre-Rounded Consistency

### Horizontal (Per Row)

**`splitConsistent(total, partA, partB)`** ensures:
```
displayed_Day + displayed_Night = displayed_Instrument  (exactly)
```

Algorithm:
```js
rt = round(total, 1)
ra = round(partA/total * rt, 1)
rb = rt - ra  // guarantees sum = rt
```

### Vertical (Column Totals)

Totals = **direct sum of displayed row values** (no re-rounding):
```
Total_Day = Σ displayed_Day[row]
Total_Night = Σ displayed_Night[row]
Total_Instrument = Σ displayed_Instrument[row]
```

### Simulator Sessions

- Day = 0, Night = 0, Instrument = 2.0 (fixed)
- No Day/Night split — sim time goes to Instrument only

## Trade-off

| Aspect | Before | After |
|--------|--------|-------|
| Horizontal consistency | ❌ (Day+Night≠Instr) | ✅ Exact |
| Vertical consistency | ❌ (sum≠total) | ✅ Exact |
| Theoretical precision | Exact sum | ±0.1–0.2 hr |
| Human-checkable | No | **Yes** |

**We prioritize human-checkable consistency over theoretical precision.**

## Verification

In preview table:
1. Pick any row → Day + Night = Instrument ✓
2. Add Day column down → matches Day total ✓
3. Add Night column down → matches Night total ✓
3. Add Instrument column down → matches Instrument total ✓

## Implementation

```js
// Per-row (buildEntries)
const [rDay, rNight] = splitConsistent(exactInstr, exactDay, exactNight);
const rInstr = round1(exactInstr);

// Totals (pvTotals / calcTotals / renderPage running totals)
t.day[d] += e.dayCells[d];      // direct sum, no re-round
t.night[d] += e.nightCells[d];
t.instr += e.instr;
```

## CLI Output

```
TOTALS CARRIED FORWARD  T/O=0  LDG=0  day=[273.4, 0.0, 0.0, 0.0]  night=[344.1, 0.0, 0.0, 0.0]  instr=631.5  sim=28.0
```

Each total = sum of displayed values in that column.