# Simulator Sessions

Simulator entries are parsed separately from flight sectors and logged with fixed values.

## Input Format (in .txt)

```
2025/10/23          777  P5
```

- Date + 10+ spaces + type (777) + training code (P5, P6, Q1, etc.)
- Type normalized: `777` → `B777`

## Fixed Logging Values

| Field | Value |
|-------|-------|
| Instrument flying | **2.0 hr** |
| Simulator time | **4.0 hr** |
| Day flying | **0** |
| Night flying | **0** |
| Journey | `SIM` |
| Type | From .txt (normalized) |
| Registration | CPA + number (default 14 → `CPA14`) |

## Operating Capacity Defaults

| Rank | Training Code | Default Capacity |
|------|---------------|------------------|
| **CN** (Captain) | Any | **P1** |
| FO/SO | Starts with **P** (e.g. P5, P6) | **P1 U/S** |
| FO/SO | **I8** or **IR** | **P1 U/S** |
| FO/SO | Other | **P/UT** |

**Override:** Dropdown in Card 5 per session.

## PIC (Captain Only)

- **CN** → PIC = `SELF` (all sim sessions)
- **FO/SO** → PIC = blank

## Registration

- Default: `CPA14` (simulator 14)
- **Change** in Card 5: enter simulator number (e.g. `15` → `CPA15`)
- **Verify** against published roster (code like `S1514` = simulator 14)
- Also editable in preview table

## Takeoffs / Landings

- Not asked for sim sessions (default 0)
- Editable in preview table if needed

## Remarks

Auto-generated:
```
SIM SESSION Training type: P5
```

## CLI Prompts (per session)

```
--- Simulator session 2025/10/23  (type 777, training code: P5) ---
operating capacity: 1) P1  2) P1 U/S  3) P2  4) P2X  5) P/UT
choose [1-5] (default P1 U/S):
simulator number xx for CPAxx (default 14):
```

## Preview Table

- Editable: Capacity, Reg, PIC, TO, LDG, Remarks
- Day/Night/Instr/Sim fixed (editable if needed)
- Color coding applies if cruise relief enabled (sim sessions show `—` in CR column)