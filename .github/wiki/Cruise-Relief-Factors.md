# Cruise Relief Factors

Cruise relief reduces logged hours to reflect only **time at controls** (bunk rest excluded).

## Two Crew-Composition Factors

| Factor | Typical Crew | Operating | Resting | Typical Range |
|--------|--------------|-----------|---------|---------------|
| **3-man crew factor** | 3 pilots | 2 | 1 | **0.55–0.65** |
| **4-man crew factor** | 4 pilots | 2 | 2 | **0.40–0.50** |

## Crossover Threshold

- **Default**: 9.5 hr block time
- **Below threshold** → 3-man factor
- **At/above threshold** → 4-man factor
- **Configurable** — set to your airline's crossover (e.g. 9.0, 10.0)

## Application Rules

| Block Time | Default Behavior |
|------------|------------------|
| **> 8 hr** | **Auto** — applies factor via threshold |
| **6–10 hr** | User sets **default per flight** (Auto/3M/4M/Off) in Card 3 |
| **< 6 hr** | **Never** — factor 1.0 (full block hours) |

## Per-Flight Override (Preview Table)

**Cruise relief** column dropdown:

| Mode | Behavior |
|------|----------|
| **Auto** | Uses threshold (below=3M, above=4M) |
| **3-man** | Forces 3-man factor |
| **4-man** | Forces 4-man factor |
| **Off** | No factor (1.0) |

**Color coding** (thick left border on CR cell + affected Day/Night/Instr cells):
- **3-man** = amber (`#ff8f00`)
- **4-man** = dark green (`#2e7d32`)
- **Off** = red (`#c62828`)
- **Auto** = gray (`#616161`)

## Formula (Common Convention)

```
factor = (block - 1.5) × 2 ÷ crew ÷ block
```

| Block | 3-man (crew=3) | 4-man (crew=4) |
|-------|----------------|----------------|
| 8 hr  | ~0.54          | ~0.41          |
| 9 hr  | ~0.56          | ~0.42          |
| 10 hr | ~0.57          | ~0.43          |
| 12 hr | ~0.58          | ~0.44          |

## Logged Hours Calculation

```
logged_hours = block_hours × factor
```

Applied to: **Day**, **Night**, **Instrument** (all multiplied by same factor)

**Note:** the factor is applied **proportionally** to the computed Day / Night split — it does not know which part of the flight you were actually at the controls. If actual conditions differ (e.g. you rested during the day and flew at night), **manually edit the Day / Night cells** for that row in the preview table (web app) or preview edit flow (CLI).

## 6–10 hr Flight List (Card 3)

When Cruise Relief = Yes, flights 6–10 hr block time appear with dropdown:
- Auto / 3-man / 4-man / Off
- Sets **default** for preview (still overridable per row)

## Edge Cases

- **Captain logging full block** → set factor = 1.0 (Off)
- **2-man ops** → set factor = 1.0 (Off)
- **HKG–AKL (~9.5 hr, 3-man)** → Auto picks 4-man → override to 3-man in preview
- **Simulator sessions** → no cruise relief (fixed 2hr instrument + 4hr sim)

## CLI Usage

```
Crossover threshold (hr): 9.5
3-man crew factor (0-1): 0.6
4-man crew factor (0-1): 0.45
```

Then per-flight in 6–10 hr list: `1) Auto  2) 3-man  3) 4-man  4) Off`