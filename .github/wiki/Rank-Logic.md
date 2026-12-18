# Rank → Operating Capacity Logic

The **Rank** setting determines which Day/Night sub-column receives hours for each flight.

## Rank Options

| Rank | Description | Operating Capacity |
|------|-------------|-------------------|
| **CN** (Captain) | PIC always logs P1 per regulation | **P1** (all flights) |
| **FO** (First Officer) | P1 U/S only when **both** takeoff & landing accomplished | **P1 U/S** if TO>0 & LDG>0, else **P2** |
| **SO** (Second Officer) | Cruise relief only | **P2X** (all flights) |

## FO Upgrade Training

If you're an FO undergoing command upgrade:

1. Enable **"FO upgrade training"** → **Yes**
2. Enter **Upgrade Date** (YYYY-MM-DD)

**Logic:**
- Flights **before** upgrade date → SO logic (**P2X**)
- Flights **on/after** upgrade date → FO logic (**P1 U/S** if TO+LDG, else **P2**)

## CN PIC Override

**Prompt:** "Are you the PIC of every flight?"

- **Yes (default)** → PIC = SELF for all flights, co-pilot blank
- **No** → Select specific rows where PIC ≠ SELF (shows commander name)

**Preview table:** PIC column editable per row.

## SO Under Training

If you're an SO under training:
- Select **FO** as rank
- Your P1(U/S) hours count when TO+LDG present
- Otherwise follows FO logic above

## Capacity → Sub-Column Mapping

| Capacity | Day Sub-Column | Night Sub-Column |
|----------|----------------|------------------|
| P1 | Day P1 | Night P1 |
| P1 U/S | Day P1(U/S) | Night P1(U/S) |
| P2 / P2X | Day P2/P2X | Night P2/P2X |
| P/UT | Day P/UT | Night P/UT |

## Simulator Sessions

| Rank | Default Sim Capacity | PIC |
|------|---------------------|-----|
| CN | P1 | SELF |
| FO/SO | P1 U/S (if code starts with P or is I8/IR) else P/UT | (blank) |

**Override:** Per-session dropdown in card 5.