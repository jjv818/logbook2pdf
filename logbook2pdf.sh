#!/usr/bin/env bash
# ============================================================================
# logbook2pdf.sh  —  Crewlink Log Book -> HKCAD 407 Logbook Format Tool
# (HKCAD Form 407 Personal Flying Log Book, .txt -> PDF)
#
# Drag a .txt onto this script (Git Bash / CMD) — a terminal opens,
# prompts you, then writes <file>.pdf next to the .txt.
# A3 landscape, centered table, 18 rows/page, PIC column, capacity-based
# day/night sub-columns matching the Form 407 template.
# Requires: node.js + bash. No internet, no extra installs.
# ============================================================================
set -u

NODE="${NODE:-node}"
if ! command -v "$NODE" >/dev/null 2>&1; then NODE="/c/Program Files/nodejs/node.exe"; fi
if ! command -v "$NODE" >/dev/null 2>&1; then
  echo "ERROR: node.js not found." >&2; exit 1
fi

TXT="${1:-}"
if [ -z "$TXT" ]; then
  echo "Usage: $0 <file.txt>   (or drag a .txt onto this script)"
  exit 1
fi

DIR="$(cd "$(dirname "$TXT")" 2>/dev/null && pwd || dirname "$TXT")"
GEN="${TEMP:-.}/_logbook2pdf_gen.js"

cat > "$GEN" <<'NODE_EOF'
'use strict';
const fs = require('fs');
const zlib = require('zlib');
const readline = require('readline');
const path = require('path');

const [, , TXT] = process.argv;
const OUT = path.join(path.dirname(TXT), path.basename(TXT, '.txt') + '.pdf');

// Helvetica / Helvetica-Bold glyph widths (per 1000 units, ASCII 32..126)
const HW_REG=[278,278,355,556,556,889,667,191,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,278,278,584,584,584,556,1015,667,667,722,722,667,611,778,722,278,500,667,556,833,722,778,667,778,722,667,611,722,667,944,667,667,611,278,278,278,469,556,333,556,556,500,556,556,278,556,556,222,222,500,222,833,556,556,556,556,333,500,278,556,500,722,500,500,500,334,260,334,584];
const HW_BOLD=[278,333,474,556,556,889,722,238,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,333,333,584,584,584,611,975,722,722,722,722,667,611,778,722,278,556,722,611,833,722,778,667,778,722,667,611,722,667,944,667,667,611,333,278,333,584,556,333,556,611,556,611,556,333,611,611,278,278,556,278,889,611,611,611,611,389,556,333,611,556,778,556,556,500,389,280,389,584];

function textWidth(size, font, s){
  const tbl = (font === 'F2') ? HW_BOLD : HW_REG;
  let w = 0;
  for (const ch of String(s)) {
    const c = ch.codePointAt(0);
    if (c >= 32 && c <= 126) w += tbl[c - 32]; else w += 556;
  }
  return w * size / 1000;
}

async function main() {
  const isTTY = process.stdin.isTTY || process.env.LB_TTY === '1';
  let allLines = [], linePtr = 0, rl = null;
  if (!isTTY) {
    const stdinData = await new Promise((res) => {
      let d = '';
      process.stdin.on('data', (c) => { d += c; });
      process.stdin.on('end', () => res(d));
    });
    allLines = stdinData.split(/\r?\n/);
  } else {
    rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  }
  const q = (prompt) => {
    if (!isTTY) {
      const a = (allLines[linePtr++] || '').trim();
      process.stdout.write(prompt + a + '\n');
      return Promise.resolve(a);
    }
    return new Promise((res) => rl.question(prompt, (aa) => res(aa.trim())));
  };

  console.log('============================================================');
  console.log('  Crewlink Log Book -> HKCAD 407 Logbook Format Tool');
  console.log('  HKCAD Form 407 Personal Flying Log Book  (A3 landscape PDF)');
  console.log('  The PDF matches the paper HKCAD Form 407 logbook layout.');
  console.log('============================================================');
  console.log('');
  console.log('  What this does:');
  console.log('   - reads your merged logbook .txt (sectors, UTC off-block /');
  console.log('     on-block times, takeoffs, landings, auto-land, commander,');
  console.log('     simulator sessions);');
  console.log('   - computes block hours, splits them into Day / Night along the route');
  console.log('     using the HKCAD night definition (sunset+30 min to sunrise-30 min,');
  console.log('     surface level), and logs all block hours as instrument flying;');
  console.log('   - prints a Form 407 table page: 18 rows per page, with');
  console.log('     "Totals brought forward" at the top and "Totals carried');
  console.log('     forward" at the bottom of every page.');
  console.log('');
  console.log('  How to get the .txt file:');
  console.log('   Crewlink Mobile > Profile > Log Book > select your date range');
  console.log('   and criteria > tap "Download" to download the .txt to your');
  console.log('   phone/computer (then drag the .txt onto this script), or tap');
  console.log('   "Copy all" to copy the text and paste it into logbook.html');
  console.log('   (the browser version).');
  console.log('');
  console.log('  A few questions follow for things the .txt cannot tell me.');
  console.log('');

  // --- rank (CN / FO / SO) ---
  console.log('------------------------------------------------------------');
  console.log(' 1) Your rank  (CN / FO / SO — decides the "Holder\'s operating');
  console.log('    capacity" of every flight entry, and therefore WHICH');
  console.log('    Day/Night sub-column gets the hours)');
  console.log('------------------------------------------------------------');
  console.log('   CN (Captain):        every flight entry is P1 (PIC always logs');
  console.log('                        P1 per regulation, regardless of takeoff/landing).');
  console.log('   FO (First Officer):  a sector with BOTH takeoff and landing');
  console.log('                        entries is logged as P1 U/S; otherwise P2.');
  console.log('   SO (Second Officer): every flight entry is logged as P2X.');
  console.log('                        SO only does cruise relief — all SO flights are P2X.');
  console.log('');
  console.log('   NOTE: If you are an SO UNDER TRAINING, select FO (2) — your');
  console.log('         P1(U/S) hours will be counted when there is a takeoff and landing.');
  console.log('');
  console.log('    1) CN    2) FO    3) SO');
  let rankSel = await q('Choose [1-3] (default CN): ');
  const RANK_MAP = { '1':'CN','2':'FO','3':'SO' };
  const rank = RANK_MAP[rankSel] || 'CN';
  const CAP_MAP = { '1':'P1','2':'P1 U/S','3':'P2','4':'P2X','5':'P/UT' };

  // --- FO upgrade training ---
  let upTraining = false, upDate = null;
  if (rank === 'FO') {
    console.log('');
    console.log('   FO upgrade training: are you an SO undergoing upgrade training to FO? (y/n, default n): ');
    let ut = await q('FO upgrade training? (y/n, default n): ');
    if (ut.toLowerCase() === 'y') {
      upTraining = true;
      let ds = await q('Upgrade date (YYYY/MM/DD): ');
      const p = String(ds||'').split('/');
      if (p.length === 3) upDate = new Date(+p[0], +p[1]-1, +p[2]);
      console.log('   Flights before the upgrade date use SO logic (P2X); flights on/after use FO logic.');
    }
  }
  let cnPicAll = 'yes', cnPicNotSelf = {};
  // rank + the .txt takeoff/landing columns -> capacity for this flight entry
  function capForFlight(r){
    if(rank === 'SO') return 'P2X';   // SO only does cruise relief — all SO flights are P2X
    if(rank === 'CN') return 'P1';    // Commander/PIC always logs P1 per regulation
    // FO — under upgrade training, flights BEFORE the upgrade date use SO logic (P2X)
    if(upTraining && upDate && r.date){
      const p = String(r.date).split('/');
      if(p.length === 3){
        const d = new Date(+p[0], +p[1]-1, +p[2]);
        if(d < upDate) return 'P2X';
      }
    }
    const hasToffAndLdg = (+r.toff > 0) && (+r.ldg > 0);
    if(hasToffAndLdg) return 'P1 U/S'; // FO: both takeoff and landing → P1 U/S
    return 'P2';                       // otherwise → P2
  }
  // CN PIC override: when rank is CN and the user says they are the PIC of every
  // flight, the PIC column renders SELF and co-pilot is blank. If not, selected
  // entries keep their .txt commander as PIC; all others render SELF.
  function cnPicValue(i, commander){
    if(rank !== 'CN') return commander;
    if(cnPicAll === 'no' && cnPicNotSelf[i]) return commander;
    return 'SELF';
  }
  function cnSelfValue(i){
    if(rank !== 'CN') return 'SELF';
    return '';
  }

  // --- aircraft type ---
  console.log('------------------------------------------------------------');
  console.log(' 2) Aircraft type');
  console.log('------------------------------------------------------------');
  console.log('   The .txt does not always show the full type name, so pick');
  console.log('   the one you flew. It is printed in the "Type" column of');
  console.log('   every normal (non-simulator) row.');
  console.log('    1) A300   2) A320   3) A321   4) A333   5) A359   6) A35K   7) B738   8) B744   9) B748   10) B773ER   11) B777   12) PA-28');
  const TYPE_MAP = { '1':'A300','2':'A320','3':'A321','4':'A333','5':'A359','6':'A35K','7':'B738','8':'B744','9':'B748','10':'B773ER','11':'B777','12':'PA-28' };
  function normType(t){ return String(t) === '777' ? 'B777' : t; }
  let mixedFleet = false, globalType = 'B777', perEntryType = {};
  let mixed = await q('Mixed fleet flying? (y/n) — y = pick a type per entry, n = use one type for all entries (default n): ');
  if (mixed.toLowerCase() === 'y') {
    mixedFleet = true;
    console.log('   You will be asked for the aircraft type of each flight entry.');
  } else {
    let typSel = await q('Choose [1-12] (default 1 = A300): ');
    globalType = TYPE_MAP[typSel] || TYPE_MAP['1'];
    console.log(`   Using aircraft type "${globalType}" for all flight entries.`);
  }

  // --- carrier prefix ---
  console.log('------------------------------------------------------------');
  console.log(' 2b) Carrier prefix (flight number)');
  console.log('------------------------------------------------------------');
  console.log('   Prefix added to the flight number from the .txt (e.g. 250 -> CX250).');
  console.log('   Leave blank for no prefix. Used in Flight column, Remarks, and PDF.');
  let carrierPrefix = (await q('Carrier prefix [default CX]: ')).trim().toUpperCase();
  if (!carrierPrefix) carrierPrefix = '';
  console.log(`   Using carrier prefix: "${carrierPrefix || '(none)'}"`);

  // --- cruise relief ---
  console.log('------------------------------------------------------------');
  console.log(' 3) Cruise relief');
  console.log('------------------------------------------------------------');
  console.log('   Were you flying as cruise relief on long sectors?');
  console.log('   The factor is the share of the BLOCK time (off-block to on-block,');
  console.log('   including taxi — not airborne time) that YOU log.');
  console.log('   Reminder — only in-seat time counts: flight time can only be');
  console.log('   logged for the time you are actually in the seat at the controls.');
  console.log('   With an augmented crew you cannot log all block hours (rest time');
  console.log('   in the bunk is not flight time) unless you are the Captain, so a');
  console.log('   factor is applied to control and reflect that deduction in the');
  console.log('   block hours.');
  console.log('   Cruise relief is applied ONLY to flights with block time');
  console.log('   over 8 hours:');
  console.log('     - block time over 8 hr  : cruise relief applies automatically');
  console.log('       (you can override the factor per row in the preview);');
  console.log('     - block time 6-8 hr     : no factor by default — you are');
  console.log('       asked per flight below;');
  console.log('     - block time under 6 hr : never gets a factor (factor 1.0).');
  console.log('   In short: >8 hr Auto / 6-8 hr you choose / <6 hr never.');
  console.log('');
  console.log('   Two CREW-COMPOSITION factors are used (the factor is the share');
  console.log('   of the block time that YOU log):');
  console.log('     - 3-man crew factor : flights with block time BELOW the');
  console.log('       crossover threshold (default 9.5 hr). Typical: 0.55-0.65.');
  console.log('     - 4-man crew factor : flights with block time AT/ABOVE the');
  console.log('       crossover threshold. Typical: 0.40-0.50.');
  console.log('   The threshold defaults to 9.5 hr but is configurable — set it');
  console.log('   to your airline\'s crossover point (e.g. 9.0, 10.0).');
  console.log('   The factor multiplies the block hours before they go into');
  console.log('   the Day / Night / Instrument-flying columns.');
  console.log('   Note: the factor is applied proportionally to the computed');
  console.log('   Day / Night split — it does not know which part of the flight');
  console.log('   you were actually at the controls. If actual conditions differ');
  console.log('   (e.g. you rested during the day and flew at night), manually');
  console.log('   edit the Day / Night hours for that row in the preview.');
  console.log('');
  console.log('   What a factor means, in plain terms:');
  console.log('   logged hours = block time x factor  (direct multiplication).');
  console.log('   - ~0.55-0.65 typical for 3-man crew (2 operating, 1 resting):');
  console.log('     a 9 hr sector logs ~5-6 hr for you.');
  console.log('   - ~0.40-0.50 typical for 4-man crew (2 operating, 2 resting):');
  console.log('     a 10 hr sector logs ~4-5 hr for you.');
  console.log('   - 1.0 = all of it counts (no reduction, e.g. 2-man ops or');
  console.log('     Captain logging full block).');
  console.log('');
  console.log('   Common convention: factor = (block - 1.5) x 2 / crew / block');
  console.log('   Ballpark: 8 hr -> 3-man ~0.54, 4-man ~0.41;');
  console.log('   9 hr -> 3-man ~0.56, 4-man ~0.42;');
  console.log('   10 hr -> 3-man ~0.57, 4-man ~0.43;');
  console.log('   12 hr -> 3-man ~0.58, 4-man ~0.44.');
  console.log('   Adjust to match your airline\'s actual rostering.');
  console.log('');
  let cru = await q('Cruise relief? (y/n): ');
  let cruise = 'no', crThreshold = 9.5, factor3M = 1, factor4M = 1;
  if (cru.toLowerCase() === 'y') {
    cruise = 'yes';
    let thr = await q('Crossover threshold (hr): below = 3-man, above = 4-man [default 9.5]: ');
    if (!/^[0-9](\.[0-9]+)?$/.test(thr)) { console.log('  invalid threshold, using 9.5'); thr = '9.5'; }
    crThreshold = parseFloat(thr);
    if (crThreshold <= 0) crThreshold = 9.5; if (crThreshold > 24) crThreshold = 24;
    let fac3 = await q('3-man crew factor — block time BELOW threshold (0-1, e.g. 0.6 typical): ');
    if (!/^[0-9](\.[0-9]+)?$/.test(fac3)) { console.log('  invalid factor, using 1.0'); fac3 = '1'; }
    factor3M = parseFloat(fac3);
    if (factor3M < 0) factor3M = 0; if (factor3M > 1) factor3M = 1;
    let fac4 = await q('4-man crew factor — block time AT/ABOVE threshold (0-1, e.g. 0.45 typical): ');
    if (!/^[0-9](\.[0-9]+)?$/.test(fac4)) { console.log('  invalid factor, using 1.0'); fac4 = '1'; }
    factor4M = parseFloat(fac4);
    if (factor4M < 0) factor4M = 0; if (factor4M > 1) factor4M = 1;
  }

  // --- totals brought forward (all columns) ---
  console.log('------------------------------------------------------------');
  console.log(' 4) Totals brought forward');
  console.log('------------------------------------------------------------');
  console.log('   The running numbers carried over from the previous logbook');
  console.log('   page — the "Totals brought forward" row at the top of the');
  console.log('   sheet. They are added to this file\'s entries to produce the');
  console.log('   "Totals carried forward" at the bottom of every page.');
  console.log('   Press Enter (or type 0) to leave any value at 0 — for a');
  console.log('   fresh logbook just press Enter through all of them.');
  console.log('');
  const bf_t = await q('  Takeoffs:  ');
  const bf_l = await q('  Landings:  ');
  const bf_d = [
    await q('  Day flying P1:  '),
    await q('  Day flying P1(U/S):  '),
    await q('  Day flying P2/P2X:  '),
    await q('  Day flying P/UT:  '),
  ];
  const bf_n = [
    await q('  Night flying P1:  '),
    await q('  Night flying P1(U/S):  '),
    await q('  Night flying P2/P2X:  '),
    await q('  Night flying P/UT:  '),
  ];
  const bf_i = await q('  Instrument flying (hr):  ');
  const bf_s = await q('  Simulator time (hr):  ');
  const bf = {
    tkoff: parseInt(bf_t || '0',10) || 0,
    ldg:   parseInt(bf_l || '0',10) || 0,
    day:   bf_d.map(v => parseFloat(v || '0') || 0),
    night: bf_n.map(v => parseFloat(v || '0') || 0),
    instr: parseFloat(bf_i || '0') || 0,
    sim:   parseFloat(bf_s || '0') || 0,
  };

  // ================= airport DB ===========================================
  // Keys: both ICAO and IATA codes. Values: {icao, lat, lon}
  const APT = {
    HKG:{icao:'VHHH',lat:22.308,lon:113.915},LHR:{icao:'EGLL',lat:51.470,lon:-0.462},
    YVR:{icao:'CYVR',lat:49.194,lon:-123.184},LAX:{icao:'KLAX',lat:33.943,lon:-118.408},
    SFO:{icao:'KSFO',lat:37.619,lon:-122.375},MXP:{icao:'LIMC',lat:45.636,lon:8.725},
    FRA:{icao:'EDDF',lat:50.033,lon:8.570},SYD:{icao:'YSSY',lat:-33.940,lon:151.174},
    MAN:{icao:'EGCC',lat:53.351,lon:-2.275},JFK:{icao:'KJFK',lat:40.641,lon:-73.779},
    SIN:{icao:'WSSS',lat:1.354,lon:103.990},BKK:{icao:'VTBS',lat:13.690,lon:100.750},
    DXB:{icao:'OMDB',lat:25.253,lon:55.365},LGW:{icao:'EGKK',lat:51.148,lon:-0.190},
    CDG:{icao:'LFPG',lat:49.010,lon:2.550},AMS:{icao:'EHAM',lat:52.310,lon:4.770},
    FCO:{icao:'LIRF',lat:41.804,lon:12.251},MUC:{icao:'EDDM',lat:48.354,lon:11.786},
    IST:{icao:'LTFM',lat:41.275,lon:29.613},DEL:{icao:'VIDP',lat:28.556,lon:77.100},
    BOM:{icao:'VABB',lat:19.089,lon:72.868},ICN:{icao:'RKSI',lat:37.460,lon:126.440},
    NRT:{icao:'RJAA',lat:35.765,lon:140.386},
    ZRH:{icao:'LSZH',lat:47.458,lon:8.553},GVA:{icao:'LSGG',lat:46.238,lon:6.109},
    BSL:{icao:'LFSB',lat:47.597,lon:7.529},BRN:{icao:'LSZB',lat:46.914,lon:7.497},
    LUG:{icao:'LSZA',lat:46.004,lon:8.910},SIR:{icao:'LSZR',lat:46.352,lon:7.822},
    ACH:{icao:'LSZS',lat:47.222,lon:8.603},SMV:{icao:'LSZP',lat:46.102,lon:8.648},
    MAD:{icao:'LEMD',lat:40.498,lon:-3.567},BCN:{icao:'LEBL',lat:41.297,lon:2.078},
    ROM:{icao:'LIRF',lat:41.804,lon:12.251},VCE:{icao:'LIPZ',lat:45.505,lon:12.351},
    NAP:{icao:'LIRN',lat:40.886,lon:14.290},FLR:{icao:'LIRQ',lat:43.810,lon:11.205},
    BGO:{icao:'ENBR',lat:60.293,lon:5.218},OSL:{icao:'ENGM',lat:60.194,lon:11.100},
    SVG:{icao:'ENZV',lat:58.877,lon:5.635},TRD:{icao:'ENVA',lat:63.458,lon:10.924},
    AAL:{icao:'EKYT',lat:57.092,lon:9.849},CPH:{icao:'EKCH',lat:55.618,lon:12.656},
    ARN:{icao:'ESSA',lat:59.652,lon:17.919},GOT:{icao:'ESGG',lat:57.663,lon:12.279},
    HEL:{icao:'EFHK',lat:60.317,lon:24.963},TLL:{icao:'EETN',lat:59.413,lon:24.833},
    RIX:{icao:'EVRA',lat:56.923,lon:23.971},VNO:{icao:'EYVI',lat:54.634,lon:25.286},
    WAW:{icao:'EPWA',lat:52.166,lon:20.967},KRK:{icao:'EPKK',lat:50.078,lon:19.784},
    PRG:{icao:'LKPR',lat:50.101,lon:14.260},VIE:{icao:'LOWW',lat:48.110,lon:16.570},
    BUD:{icao:'LHBP',lat:47.430,lon:19.260},OTP:{icao:'LROP',lat:44.571,lon:26.085},
    SOF:{icao:'LBSF',lat:42.697,lon:23.408},BUH:{icao:'LROP',lat:44.571,lon:26.085},
    ATH:{icao:'LGAV',lat:37.936,lon:23.947},THR:{icao:'OIII',lat:35.689,lon:51.313},
    AUH:{icao:'OMAA',lat:24.433,lon:54.651},DOH:{icao:'OTHH',lat:25.273,lon:51.608},
    BAH:{icao:'OBBI',lat:26.271,lon:50.633},KWI:{icao:'OKBK',lat:29.227,lon:47.969},
    RUH:{icao:'OERK',lat:24.958,lon:46.699},JED:{icao:'OEJN',lat:21.680,lon:39.157},
    MED:{icao:'OEMA',lat:24.553,lon:39.705},CAI:{icao:'HECA',lat:30.122,lon:31.406},
    TUN:{icao:'DTTA',lat:36.851,lon:10.227},CMN:{icao:'GMMN',lat:33.367,lon:-7.590},
    ALG:{icao:'DAAG',lat:36.691,lon:3.215},TLV:{icao:'LLBG',lat:32.011,lon:34.887},
    AMM:{icao:'OJAI',lat:31.723,lon:35.993},BEY:{icao:'OLBA',lat:33.825,lon:35.489},
    DAM:{icao:'OSDI',lat:33.412,lon:36.524},KBL:{icao:'OAKB',lat:34.566,lon:69.212},
    KTM:{icao:'VNKT',lat:27.697,lon:85.359},DAC:{icao:'VGHS',lat:23.843,lon:90.398},
    KHI:{icao:'OPKC',lat:24.907,lon:67.161},ISB:{icao:'OPIS',lat:33.560,lon:72.841},
    LHE:{icao:'OPLA',lat:31.522,lon:74.404},HKT:{icao:'VTSP',lat:8.113,lon:98.306},
    CNX:{icao:'VTCC',lat:18.767,lon:98.963},SGN:{icao:'VVTS',lat:10.819,lon:106.652},
    HAN:{icao:'VVNB',lat:21.221,lon:105.807},DAD:{icao:'VVDN',lat:16.044,lon:108.199},
    PNH:{icao:'VDPP',lat:11.547,lon:104.844},REP:{icao:'VDSR',lat:13.411,lon:103.813},
    VTE:{icao:'VLVT',lat:17.988,lon:102.563},RGN:{icao:'VYYY',lat:16.907,lon:96.136},
    MDL:{icao:'VYMD',lat:21.702,lon:95.978},KUL:{icao:'WMKK',lat:2.746,lon:101.709},
    PEN:{icao:'WMKP',lat:5.297,lon:100.277},KCH:{icao:'WBGG',lat:1.485,lon:110.347},
    BKI:{icao:'WBKK',lat:5.937,lon:116.051},CGK:{icao:'WIII',lat:-6.126,lon:106.656},
    DPS:{icao:'WADD',lat:-8.748,lon:115.167},SUB:{icao:'WARR',lat:-7.380,lon:112.784},
    KNO:{icao:'WIMM',lat:3.642,lon:98.885},PDG:{icao:'WIPT',lat:-0.787,lon:100.281},
    MES:{icao:'WIMM',lat:3.642,lon:98.885},MNL:{icao:'RPLL',lat:14.509,lon:121.019},
    CEB:{icao:'RPVM',lat:10.307,lon:123.979},DVO:{icao:'RPMD',lat:7.126,lon:125.647},
    TPE:{icao:'RCTP',lat:25.078,lon:121.234},KHH:{icao:'RCKH',lat:22.577,lon:120.350},
    TSA:{icao:'RCSS',lat:25.069,lon:121.552},KIX:{icao:'RJBB',lat:34.436,lon:135.244},
    HND:{icao:'RJTT',lat:35.553,lon:139.780},FUK:{icao:'RJFF',lat:33.586,lon:130.451},
    CTS:{icao:'RJCC',lat:42.775,lon:141.692},OKA:{icao:'ROAH',lat:26.196,lon:127.646},
    GMP:{icao:'RKSS',lat:37.558,lon:126.791},PUS:{icao:'RKPK',lat:35.180,lon:128.938},
    CJU:{icao:'RKPC',lat:33.511,lon:126.493},PEK:{icao:'ZBAA',lat:40.080,lon:116.585},
    PVG:{icao:'ZSPD',lat:31.144,lon:121.808},CAN:{icao:'ZGGG',lat:23.392,lon:113.299},
    SZX:{icao:'ZGSZ',lat:22.639,lon:113.811},CTU:{icao:'ZUUU',lat:30.578,lon:103.947},
    XIY:{icao:'ZLXY',lat:34.380,lon:108.754},CKG:{icao:'ZUCK',lat:29.720,lon:106.642},
    KMG:{icao:'ZPPP',lat:24.992,lon:102.744},WUH:{icao:'ZHHH',lat:30.784,lon:114.208},
    CSX:{icao:'ZGHA',lat:28.189,lon:113.220},SHE:{icao:'ZYTX',lat:41.640,lon:123.483},
    DLC:{icao:'ZYTL',lat:38.966,lon:121.539},XMN:{icao:'ZSAM',lat:24.544,lon:118.128},
    HAK:{icao:'ZJHK',lat:20.021,lon:110.349},URU:{icao:'ZGOW',lat:27.201,lon:102.177},
    LXA:{icao:'ZULS',lat:29.298,lon:90.912},MEL:{icao:'YMML',lat:-37.673,lon:144.843},
    BNE:{icao:'YBBN',lat:-27.384,lon:153.117},PER:{icao:'YPPH',lat:-31.940,lon:115.967},
    ADL:{icao:'YPAD',lat:-34.945,lon:138.531},CBR:{icao:'YSCB',lat:-35.307,lon:149.195},
    DRW:{icao:'YPDN',lat:-12.415,lon:130.877},AKL:{icao:'NZAA',lat:-37.008,lon:174.792},
    WLG:{icao:'NZWN',lat:-41.327,lon:174.805},CHC:{icao:'NZCH',lat:-43.489,lon:172.532},
    ZQN:{icao:'NZQN',lat:-45.022,lon:168.739},NAN:{icao:'NFFN',lat:-17.755,lon:177.443},
    PPT:{icao:'NTAA',lat:-17.557,lon:-149.611},NOU:{icao:'NWWW',lat:-22.015,lon:166.213},
    PAG:{icao:'NTGJ',lat:-15.987,lon:-171.747},APW:{icao:'NSFA',lat:-13.830,lon:-172.008},
    TBU:{icao:'NFTF',lat:-21.241,lon:-175.147},VLI:{icao:'NVVV',lat:-17.699,lon:168.319},
    HNL:{icao:'PHNL',lat:21.325,lon:-157.924},OGG:{icao:'PHOG',lat:20.899,lon:-156.430},
    KOA:{icao:'PHKO',lat:19.739,lon:-156.045},LIH:{icao:'PHLI',lat:21.976,lon:-159.339},
    ITM:{icao:'RJOO',lat:34.786,lon:135.438},SDJ:{icao:'RJSS',lat:38.140,lon:140.917},
    KIJ:{icao:'RJSK',lat:37.178,lon:138.365},SPK:{icao:'RJCC',lat:42.775,lon:141.692},
    HIJ:{icao:'RJOA',lat:34.436,lon:132.919},NGO:{icao:'RJGG',lat:34.858,lon:136.805},
    HKD:{icao:'RJCH',lat:41.770,lon:140.812},MMB:{icao:'RJCM',lat:43.884,lon:144.164},
    TKS:{icao:'RJOS',lat:36.259,lon:140.116},YGJ:{icao:'RJOH',lat:35.493,lon:133.236},
    IZO:{icao:'RJOI',lat:34.718,lon:139.381},KMQ:{icao:'RJNK',lat:36.394,lon:136.406},
    OKJ:{icao:'RJOB',lat:34.757,lon:133.855},TAK:{icao:'RJOT',lat:35.535,lon:137.181},
    TKT:{icao:'RJOS',lat:36.259,lon:140.116},AXT:{icao:'RJSA',lat:35.557,lon:138.189},
    MSJ:{icao:'RJSM',lat:34.750,lon:138.316},KUM:{icao:'RJFC',lat:32.803,lon:130.714},
    KOJ:{icao:'RJFK',lat:31.803,lon:130.719},MYJ:{icao:'RJOY',lat:33.880,lon:131.158},
    NGS:{icao:'RJFU',lat:32.917,lon:129.914},ASJ:{icao:'RJKA',lat:28.431,lon:129.712},
    KKX:{icao:'RJKK',lat:26.657,lon:127.892},SHI:{icao:'RJOW',lat:32.076,lon:132.003},
    TNE:{icao:'RJFG',lat:30.445,lon:130.994},KMI:{icao:'RJFM',lat:31.877,lon:131.449},
    OIT:{icao:'RJFO',lat:33.479,lon:131.737},
    VHHH:{icao:'VHHH',lat:22.308,lon:113.915},EGLL:{icao:'EGLL',lat:51.470,lon:-0.462},
    CYVR:{icao:'CYVR',lat:49.194,lon:-123.184},KLAX:{icao:'KLAX',lat:33.943,lon:-118.408},
    KSFO:{icao:'KSFO',lat:37.619,lon:-122.375},LIMC:{icao:'LIMC',lat:45.636,lon:8.725},
    EDDF:{icao:'EDDF',lat:50.033,lon:8.570},YSSY:{icao:'YSSY',lat:-33.940,lon:151.174},
    EGCC:{icao:'EGCC',lat:53.351,lon:-2.275},KJFK:{icao:'KJFK',lat:40.641,lon:-73.779},
    WSSS:{icao:'WSSS',lat:1.354,lon:103.990},VTBS:{icao:'VTBS',lat:13.690,lon:100.750},
    OMDB:{icao:'OMDB',lat:25.253,lon:55.365},EGKK:{icao:'EGKK',lat:51.148,lon:-0.190},
    LFPG:{icao:'LFPG',lat:49.010,lon:2.550},EHAM:{icao:'EHAM',lat:52.310,lon:4.770},
    LIRF:{icao:'LIRF',lat:41.804,lon:12.251},EDDM:{icao:'EDDM',lat:48.354,lon:11.786},
    LTFM:{icao:'LTFM',lat:41.275,lon:29.613},VIDP:{icao:'VIDP',lat:28.556,lon:77.100},
    VABB:{icao:'VABB',lat:19.089,lon:72.868},RKSI:{icao:'RKSI',lat:37.460,lon:126.440},
    RJAA:{icao:'RJAA',lat:35.765,lon:140.386},LSZH:{icao:'LSZH',lat:47.458,lon:8.553},
    LSGG:{icao:'LSGG',lat:46.238,lon:6.109},LFSB:{icao:'LFSB',lat:47.597,lon:7.529},
    LSZB:{icao:'LSZB',lat:46.914,lon:7.497},LSZA:{icao:'LSZA',lat:46.004,lon:8.910},
    LSZR:{icao:'LSZR',lat:46.352,lon:7.822},LSZS:{icao:'LSZS',lat:47.222,lon:8.603},
    LSZP:{icao:'LSZP',lat:46.102,lon:8.648},LEMD:{icao:'LEMD',lat:40.498,lon:-3.567},
    LEBL:{icao:'LEBL',lat:41.297,lon:2.078},LIPZ:{icao:'LIPZ',lat:45.505,lon:12.351},
    LIRN:{icao:'LIRN',lat:40.886,lon:14.290},LIRQ:{icao:'LIRQ',lat:43.810,lon:11.205},
    ENBR:{icao:'ENBR',lat:60.293,lon:5.218},ENGM:{icao:'ENGM',lat:60.194,lon:11.100},
    ENZV:{icao:'ENZV',lat:58.877,lon:5.635},ENVA:{icao:'ENVA',lat:63.458,lon:10.924},
    EKYT:{icao:'EKYT',lat:57.092,lon:9.849},EKCH:{icao:'EKCH',lat:55.618,lon:12.656},
    ESSA:{icao:'ESSA',lat:59.652,lon:17.919},ESGG:{icao:'ESGG',lat:57.663,lon:12.279},
    EFHK:{icao:'EFHK',lat:60.317,lon:24.963},EETN:{icao:'EETN',lat:59.413,lon:24.833},
    EVRA:{icao:'EVRA',lat:56.923,lon:23.971},EYVI:{icao:'EYVI',lat:54.634,lon:25.286},
    EPWA:{icao:'EPWA',lat:52.166,lon:20.967},EPKK:{icao:'EPKK',lat:50.078,lon:19.784},
    LKPR:{icao:'LKPR',lat:50.101,lon:14.260},LOWW:{icao:'LOWW',lat:48.110,lon:16.570},
    LHBP:{icao:'LHBP',lat:47.430,lon:19.260},LROP:{icao:'LROP',lat:44.571,lon:26.085},
    LBSF:{icao:'LBSF',lat:42.697,lon:23.408},LGAV:{icao:'LGAV',lat:37.936,lon:23.947},
    OIII:{icao:'OIII',lat:35.689,lon:51.313},OMAA:{icao:'OMAA',lat:24.433,lon:54.651},
    OTHH:{icao:'OTHH',lat:25.273,lon:51.608},OBBI:{icao:'OBBI',lat:26.271,lon:50.633},
    OKBK:{icao:'OKBK',lat:29.227,lon:47.969},OERK:{icao:'OERK',lat:24.958,lon:46.699},
    OEJN:{icao:'OEJN',lat:21.680,lon:39.157},OEMA:{icao:'OEMA',lat:24.553,lon:39.705},
    HECA:{icao:'HECA',lat:30.122,lon:31.406},DTTA:{icao:'DTTA',lat:36.851,lon:10.227},
    GMMN:{icao:'GMMN',lat:33.367,lon:-7.590},DAAG:{icao:'DAAG',lat:36.691,lon:3.215},
    LLBG:{icao:'LLBG',lat:32.011,lon:34.887},OJAI:{icao:'OJAI',lat:31.723,lon:35.993},
    OLBA:{icao:'OLBA',lat:33.825,lon:35.489},OSDI:{icao:'OSDI',lat:33.412,lon:36.524},
    OAKB:{icao:'OAKB',lat:34.566,lon:69.212},VNKT:{icao:'VNKT',lat:27.697,lon:85.359},
    VGHS:{icao:'VGHS',lat:23.843,lon:90.398},OPKC:{icao:'OPKC',lat:24.907,lon:67.161},
    OPIS:{icao:'OPIS',lat:33.560,lon:72.841},OPLA:{icao:'OPLA',lat:31.522,lon:74.404},
    VTSP:{icao:'VTSP',lat:8.113,lon:98.306},VTCC:{icao:'VTCC',lat:18.767,lon:98.963},
    VVTS:{icao:'VVTS',lat:10.819,lon:106.652},VVNB:{icao:'VVNB',lat:21.221,lon:105.807},
    VVDN:{icao:'VVDN',lat:16.044,lon:108.199},VDPP:{icao:'VDPP',lat:11.547,lon:104.844},
    VDSR:{icao:'VDSR',lat:13.411,lon:103.813},VLVT:{icao:'VLVT',lat:17.988,lon:102.563},
    VYYY:{icao:'VYYY',lat:16.907,lon:96.136},VYMD:{icao:'VYMD',lat:21.702,lon:95.978},
    WMKK:{icao:'WMKK',lat:2.746,lon:101.709},WMKP:{icao:'WMKP',lat:5.297,lon:100.277},
    WBGG:{icao:'WBGG',lat:1.485,lon:110.347},WBKK:{icao:'WBKK',lat:5.937,lon:116.051},
    WSSS:{icao:'WSSS',lat:1.354,lon:103.990},WIII:{icao:'WIII',lat:-6.126,lon:106.656},
    WADD:{icao:'WADD',lat:-8.748,lon:115.167},WARR:{icao:'WARR',lat:-7.380,lon:112.784},
    WIMM:{icao:'WIMM',lat:3.642,lon:98.885},WIPT:{icao:'WIPT',lat:-0.787,lon:100.281},
    RPLL:{icao:'RPLL',lat:14.509,lon:121.019},RPVM:{icao:'RPVM',lat:10.307,lon:123.979},
    RPMD:{icao:'RPMD',lat:7.126,lon:125.647},RCTP:{icao:'RCTP',lat:25.078,lon:121.234},
    RCKH:{icao:'RCKH',lat:22.577,lon:120.350},RCSS:{icao:'RCSS',lat:25.069,lon:121.552},
    RJBB:{icao:'RJBB',lat:34.436,lon:135.244},RJTT:{icao:'RJTT',lat:35.553,lon:139.780},
    RJFF:{icao:'RJFF',lat:33.586,lon:130.451},RJCC:{icao:'RJCC',lat:42.775,lon:141.692},
    ROAH:{icao:'ROAH',lat:26.196,lon:127.646},RJGG:{icao:'RJGG',lat:34.858,lon:136.805},
    RJCH:{icao:'RJCH',lat:41.770,lon:140.812},RJCM:{icao:'RJCM',lat:43.884,lon:144.164},
    RJOS:{icao:'RJOS',lat:36.259,lon:140.116},RJOH:{icao:'RJOH',lat:35.493,lon:133.236},
    RJOI:{icao:'RJOI',lat:34.718,lon:139.381},RJNK:{icao:'RJNK',lat:36.394,lon:136.406},
    RJOB:{icao:'RJOB',lat:34.757,lon:133.855},RJOT:{icao:'RJOT',lat:35.535,lon:137.181},
    RJSA:{icao:'RJSA',lat:35.557,lon:138.189},RJSM:{icao:'RJSM',lat:34.750,lon:138.316},
    RJFC:{icao:'RJFC',lat:32.803,lon:130.714},RJFK:{icao:'RJFK',lat:31.803,lon:130.719},
    RJOY:{icao:'RJOY',lat:33.880,lon:131.158},RJFU:{icao:'RJFU',lat:32.917,lon:129.914},
    RJKA:{icao:'RJKA',lat:28.431,lon:129.712},RJKK:{icao:'RJKK',lat:26.657,lon:127.892},
    RJOW:{icao:'RJOW',lat:32.076,lon:132.003},RJFG:{icao:'RJFG',lat:30.445,lon:130.994},
    RJFM:{icao:'RJFM',lat:31.877,lon:131.449},RJFO:{icao:'RJFO',lat:33.479,lon:131.737},
    ZBAA:{icao:'ZBAA',lat:40.080,lon:116.585},ZSPD:{icao:'ZSPD',lat:31.144,lon:121.808},
    ZGGG:{icao:'ZGGG',lat:23.392,lon:113.299},ZGSZ:{icao:'ZGSZ',lat:22.639,lon:113.811},
    ZUUU:{icao:'ZUUU',lat:30.578,lon:103.947},ZLXY:{icao:'ZLXY',lat:34.380,lon:108.754},
    ZUCK:{icao:'ZUCK',lat:29.720,lon:106.642},ZPPP:{icao:'ZPPP',lat:24.992,lon:102.744},
    ZHHH:{icao:'ZHHH',lat:30.784,lon:114.208},ZGHA:{icao:'ZGHA',lat:28.189,lon:113.220},
    ZYTX:{icao:'ZYTX',lat:41.640,lon:123.483},ZYTL:{icao:'ZYTL',lat:38.966,lon:121.539},
    ZSAM:{icao:'ZSAM',lat:24.544,lon:118.128},ZJHK:{icao:'ZJHK',lat:20.021,lon:110.349},
    ZGOW:{icao:'ZGOW',lat:27.201,lon:102.177},ZULS:{icao:'ZULS',lat:29.298,lon:90.912},
    YMML:{icao:'YMML',lat:-37.673,lon:144.843},YBBN:{icao:'YBBN',lat:-27.384,lon:153.117},
    YPPH:{icao:'YPPH',lat:-31.940,lon:115.967},YPAD:{icao:'YPAD',lat:-34.945,lon:138.531},
    YSCB:{icao:'YSCB',lat:-35.307,lon:149.195},YPDN:{icao:'YPDN',lat:-12.415,lon:130.877},
    NZAA:{icao:'NZAA',lat:-37.008,lon:174.792},NZWN:{icao:'NZWN',lat:-41.327,lon:174.805},
    NZCH:{icao:'NZCH',lat:-43.489,lon:172.532},NZQN:{icao:'NZQN',lat:-45.022,lon:168.739},
    NFFN:{icao:'NFFN',lat:-17.755,lon:177.443},NTAA:{icao:'NTAA',lat:-17.557,lon:-149.611},
    NWWW:{icao:'NWWW',lat:-22.015,lon:166.213},NTGJ:{icao:'NTGJ',lat:-15.987,lon:-171.747},
    NSFA:{icao:'NSFA',lat:-13.830,lon:-172.008},NFTF:{icao:'NFTF',lat:-21.241,lon:-175.147},
    NVVV:{icao:'NVVV',lat:-17.699,lon:168.319},PHNL:{icao:'PHNL',lat:21.325,lon:-157.924},
    PHOG:{icao:'PHOG',lat:20.899,lon:-156.430},PHKO:{icao:'PHKO',lat:19.739,lon:-156.045},
    PHLI:{icao:'PHLI',lat:21.976,lon:-159.339}
  };
  function ap(i){ return APT[i] || { icao:String(i),lat:0,lon:0 }; }

  // ================= parse txt ============================================
  function hhmmToMin(s){ const p=String(s).split(':'); return +p[0]*60+ +p[1]; }
  function normMin(x){ return ((x%1440)+1440)%1440; }
  function parseTxt(txt){
    const lines=txt.split(/\r?\n/); const rows=[];
    const simRe=/^(\d{4}\/\d{1,2}\/\d{1,2})\s{10,}([A-Z0-9]{2,4})\s+([A-Z][A-Z0-9-]+)\s+(\S+)\s*$/;
    const timeTokRe=/^\d{1,2}:\d{2}(?:[+-]\d)?$/;
    const tmin=(s)=>{
      const m=String(s).match(/^(\d{1,2}):(\d{2})(?:([+-])(\d+))?$/);
      if(!m) return NaN;
      let v=+m[1]*60 + +m[2];
      if(m[3]==='+') v += +m[4]*1440;
      else if(m[3]==='-') v -= +m[4]*1440;
      return v;
    };
    for(const ln of lines){
      const L=ln.trimEnd(); if(!L) continue;
      const m=L.match(simRe);
      if(m){ rows.push({sim:true,date:m[1],type:m[2],reg:'',code:m[4]}); continue; }
      if(!/^\d{4}\/\d{1,2}\/\d{1,2}\s/.test(L)) continue;
      const tok=L.trim().split(/\s+/);
      if(tok.length<8) continue;
      // find the Block Time token (first hh:mm after the reg)
      let ti=-1;
      for(let k=2;k<tok.length;k++){ if(timeTokRe.test(tok[k])){ ti=k; break; } }
      if(ti<3) continue;
      const reg=tok[ti-1];
      const sect=tok.slice(2,ti-1);
      if(!sect.length) continue;
      const from=sect[0], to=sect[1]||sect[0];
      const date=tok[0], flt=tok[1];
      if(!/^\d+$/.test(flt)) continue;
      let i=ti;
      const blockTok=tok[i++];                 // Block Time column (duration, hh:mm)
      const times=[];
      while(i<tok.length && timeTokRe.test(tok[i])) times.push(tok[i++]);
      if(!times.length) continue;
      // Tokens after Block Time are Off-Blk, Airborne, Landing, On-Blk.
      // Ground returns may omit Airborne (and Landing), so use first as off and last as on.
      const offRaw=times[0], onRaw=times[times.length-1];
      const airborneRaw = times.length >= 3 ? times[1] : '';
      const landingRaw = times.length >= 3 ? times[2] : '';
      const off=tmin(offRaw), on=tmin(onRaw);
      const airborne = airborneRaw ? tmin(airborneRaw) : NaN;
      const landing = landingRaw ? tmin(landingRaw) : NaN;
      const block=(on-off+1440)%1440 || (on===off?0:1440);
      const offTxt=offRaw.replace(/[+-]\d$/,''), onTxt=onRaw.replace(/[+-]\d$/,'');
      const daySfx=s=>{ const m=String(s).match(/[+-]\d$/); return m?m[0]:''; };
      const offDay=daySfx(offRaw), onDay=daySfx(onRaw);
      const airborneTxt = airborneRaw ? airborneRaw.replace(/[+-]\d$/,'') : '';
      const landingTxt = landingRaw ? landingRaw.replace(/[+-]\d$/,'') : '';
      const nums=[];
      while(i<tok.length && /^\d+$/.test(tok[i])){ nums.push(+tok[i++]); }
      let auto='';
      if(i<tok.length && /^[YN]$/i.test(tok[i])) auto=tok[i++].toUpperCase();
      const commander=tok.slice(i).join(' ').trim();
      rows.push({sim:false,date,fltNum:flt,from,to,reg,off,on,block,offTxt,onTxt,offDay,onDay,
        airborne,landing,airborneTxt,landingTxt,
        fromIcao:ap(from).icao,toIcao:ap(to).icao,toff:nums[0]||0,ldg:nums[1]||0,auto,commander});
    }
    return rows;
  }

  // ================= almanac day/night ====================================
  // HKCAD night = time between half an hour after sunset and half an hour before
  // sunrise, with sunset and sunrise determined at surface level (Air Navigation
  // (Hong Kong) Order 1995, Cap. 448C; CAD 509(A) / Form DCA 528 notes).
  // Sample the great-circle route minute by minute and evaluate the sun at the
  // aircraft's position and local solar date for each minute.
  const NIGHT_MARGIN = 30;
  function dayOfYear(y,m,d){ return Math.floor((Date.UTC(y,m-1,d)-Date.UTC(y,0,1))/86400000)+1; }
  function dayOfYearFromMs(ms){ const d=new Date(ms); return dayOfYear(d.getUTCFullYear(),d.getUTCMonth()+1,d.getUTCDate()); }
  function dateBaseMs(s){
    const m=String(s).match(/^(\d{4})\/(\d{1,2})\/(\d{1,2})$/);
    return m ? Date.UTC(+m[1],+m[2]-1,+m[3]) : Date.UTC(2025,0,1);
  }
  function nightWindowUTC(lat,lon,n){
    const g=2*Math.PI*(n-1)/365;
    const eq=229.18*(0.000075+0.001868*Math.cos(g)-0.032077*Math.sin(g)-0.014615*Math.cos(2*g)-0.040849*Math.sin(2*g));
    const dec=0.006918-0.399912*Math.cos(g)+0.070257*Math.sin(g)-0.006758*Math.cos(2*g)+0.000907*Math.sin(2*g)-0.002697*Math.cos(3*g)+0.00148*Math.sin(3*g);
    const arg=(Math.sin(-0.833*Math.PI/180)-Math.sin(lat*Math.PI/180)*Math.sin(dec))/(Math.cos(lat*Math.PI/180)*Math.cos(dec));
    let srRaw,ssRaw,polar=0;
    if(arg>=1){polar=-1;srRaw=0;ssRaw=1440;}
    else if(arg<=-1){polar=1;srRaw=720;ssRaw=720;}
    else{const w=Math.acos(arg)*180/Math.PI; srRaw=720-4*lon-eq-4*w; ssRaw=720-4*lon-eq+4*w;}
    return {sr:srRaw,ss:ssRaw,polar};
  }
  function isNightAt(lat,lon,utcMin,n){
    const {sr,ss,polar}=nightWindowUTC(lat,lon,n);
    if(polar===1) return false;
    if(polar===-1) return true;
    const start=((ss+NIGHT_MARGIN)%1440+1440)%1440;
    const len=(((sr-NIGHT_MARGIN)-(ss+NIGHT_MARGIN))%1440+1440)%1440;
    return (((utcMin-start)%1440+1440)%1440)<=len;
  }
  function gcPoint(lat1,lon1,lat2,lon2,f){
    const R=Math.PI/180;
    const la1=lat1*R, lo1=lon1*R, la2=lat2*R, lo2=lon2*R;
    const d=Math.acos(Math.min(1,Math.max(-1,Math.sin(la1)*Math.sin(la2)+Math.cos(la1)*Math.cos(la2)*Math.cos(lo2-lo1))));
    if(!(d>1e-9)) return {lat:lat1, lon:lon1};
    const A=Math.sin((1-f)*d)/Math.sin(d), B=Math.sin(f*d)/Math.sin(d);
    const x=A*Math.cos(la1)*Math.cos(lo1)+B*Math.cos(la2)*Math.cos(lo2);
    const y=A*Math.cos(la1)*Math.sin(lo1)+B*Math.cos(la2)*Math.sin(lo2);
    const z=A*Math.sin(la1)+B*Math.sin(la2);
    return {lat:Math.atan2(z,Math.sqrt(x*x+y*y))/R, lon:Math.atan2(y,x)/R};
  }
  function dayNight(offMin,onMin,lat1,lon1,lat2,lon2,baseMs){
    const blockMin=(onMin>=offMin?onMin-offMin:onMin+1440-offMin);
    const blockHr=blockMin/60;
    const route=isFinite(lat2)&&isFinite(lon2);
    let nightMin=0;
    for(let t=0;t<blockMin;t++){
      const utcMin=offMin+t;
      const p=route?gcPoint(lat1,lon1,lat2,lon2,t/blockMin):{lat:lat1,lon:lon1};
      const dayShift=Math.floor((utcMin+4*p.lon)/1440);
      const n=dayOfYearFromMs(baseMs+dayShift*86400000);
      if(isNightAt(p.lat,p.lon,utcMin,n)) nightMin++;
    }
    const nh=nightMin/60;
    return {day:Math.max(0,blockHr-nh),night:Math.max(0,nh)};
  }
  function hrsMinTxt(hr){ const h=Math.floor(hr),m=Math.round((hr-h)*60); return h+'hr'+m+'min'; }
  function fmtDate(s){
    const mm=String(s).match(/^(\d{4})\/(\d{2})\/(\d{2})$/);
    if(!mm) return String(s);   // manual edit: print the text as typed
    const m=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const mi=+mm[2]; if(mi<1||mi>12) return String(s);
    return `${mm[3]} ${m[mi-1]} ${mm[1]}`;
  }

  // capacity -> sub-column index (0=P1,1=P1(U/S),2=P2/P2X,3=P/UT)
  function capIdx(c){
    if(c==='P1')return 0;
    if(c==='P1 U/S')return 1;
    if(c==='P2'||c==='P2X')return 2;
    return 3;
  }

  const txt=fs.readFileSync(TXT,'utf8');
  const rows=parseTxt(txt);
  if(rows.length===0){ console.error('No parseable rows in '+TXT); process.exit(1); }

  // per-simulator-session prompts (capacity + registration + takeoffs/landings)
  const simInfo={};
  const simRows=rows.filter(r=>r.sim);
  const nFlights=rows.length-simRows.length;
  console.log(`\nParsed ${TXT}: ${rows.length} records = ${nFlights} flights + ${simRows.length} simulator session(s).`);
  // --- CN PIC (shown only when rank = CN) ---
  if (rank === 'CN') {
    console.log('');
    console.log('   Captain — are you the PIC of every flight? (y/n, default y): ');
    let cpa = await q('Are you the PIC of every flight? (y/n, default y): ');
    if (cpa.toLowerCase() === 'n') {
      cnPicAll = 'no';
      const fltRows = rows.map((r,i)=>({r,i})).filter(o=>!o.r.sim);
      if (fltRows.length) {
        console.log('');
        console.log('   Select the flight entry(ies) where you are NOT the PIC (PIC ≠ SELF):');
        fltRows.forEach(o=>{
          const r=o.r, bh=r.block/60;
          console.log(`     ${o.i+1}) ${fmtDate(r.date)} ${r.flt} ${r.from}-${r.to} (block ${bh.toFixed(1)} hr)`);
        });
        console.log('');
        let sel = await q('Entry numbers (comma-separated, e.g. 2,5,7), or leave blank for none: ');
        const nums = String(sel||'').split(',').map(s=>parseInt(s.trim(),10)).filter(n=>!isNaN(n) && n>=1 && n<=fltRows.length);
        nums.forEach(n=>{ cnPicNotSelf[fltRows[n-1].i] = true; });
        console.log(`   ${nums.length} entr${nums.length===1?'y':'ies'} marked PIC ≠ SELF; all others render SELF.`);
      }
      console.log('   You can edit the PIC column in the final preview section.');
    } else {
      console.log('   PIC = SELF for every flight; co-pilot left blank. You can add a co-pilot name in the final preview/editing section.');
    }
  }
  console.log('Day/night split is sampled along the great-circle route using the HKCAD night definition (half an hour after sunset to half an hour before sunrise, at surface level);');
  console.log('all block hours go to Instrument flying; where cruise relief applies, the hours are multiplied by its factor.');
  if(simRows.length){
    console.log('------------------------------------------------------------');
    console.log(` 5) Simulator sessions  —  ${simRows.length} found in the .txt`);
    console.log('------------------------------------------------------------');
    console.log('   Each simulator session is logged as:');
    console.log('     Instrument flying = 2.0 hr,  Simulator time = 4.0 hr,');
    console.log('     Day/Night flying = 0,  Journey = "SIM",  Type/Reg from below.');
    console.log('   For each session choose its operating capacity (same 1-5 list;');
    console.log('   default = P1 U/S if the training code starts with P (e.g. P5/P6)');
    console.log('   or is I8 / IR, otherwise P/UT), type the simulator number xx for the CPAxx');
    console.log('   registration (e.g. 14 -> CPA14). If you want a different number,');
    console.log('   you can edit it in the final preview table.');
    for(const r of simRows){
      console.log(`\n  --- Simulator session ${r.date}  (type ${r.type}, training code: ${r.code}) ---`);
      const defCap = rank==='CN' ? 'P1' : (/^(P|I8|IR)/i.test(r.code) ? 'P1 U/S' : 'P/UT');
      console.log('   operating capacity: 1) P1  2) P1 U/S  3) P2  4) P2X  5) P/UT');
      let cs=await q(`   choose [1-5] (default ${defCap}): `);
      const cap=CAP_MAP[cs]||defCap;
      let regnum=await q('   simulator number xx for CPAxx (default 14): ');
      let num=String(regnum||'').replace(/[^0-9]/g,'') || '14';
      const reg='CPA'+num;
      simInfo[r.date]={cap, reg};
    }
  }

  // cruise relief for 6-8 hr flights (default Auto; over 8 hr applies automatically)
  const cr7 = {};
  if(cruise === 'yes'){
    const band = rows.map((r,i)=>({r,i})).filter(o=>!o.r.sim && o.r.block/60 >= 6 && o.r.block/60 <= 8);
    if(band.length){
      console.log('------------------------------------------------------------');
      console.log(` Cruise relief — 6-8 hr flights: choose default factor per flight  (${band.length} found)`);
      console.log('------------------------------------------------------------');
      console.log('   Flights over 8 hr block time apply cruise relief automatically (Auto mode).');
      console.log('   Flights under 6 hr never get a factor.');
      console.log('   For each 6-8 hr flight below, choose the default factor:');
      console.log('     Auto  = use threshold (below = 3-man, above = 4-man)');
      console.log('     3-man = force 3-man crew factor');
      console.log('     4-man = force 4-man crew factor');
      console.log('     Off   = no factor (factor 1.0)');
      console.log('   You can override per row in the preview table.');
      for(const o of band){
        const r = o.r; const bh = r.block/60;
        console.log(`\n   ${r.date} ${r.flt} ${r.from}-${r.to} (block ${bh.toFixed(1)} hr)`);
        console.log('   Options: 1) Auto  2) 3-man  3) 4-man  4) Off');
        const a = await q('   Choose [1-4] (default 1 = Auto): ');
        const map={'1':'auto','2':'3m','3':'4m','4':'off'};
        cr7[o.i] = map[a] || 'auto';
      }
    }
  }

  // per-entry aircraft type when mixed fleet
  if(mixedFleet){
    for(let i=0;i<rows.length;i++){
      const r=rows[i];
      if(r.sim) continue;
      console.log(`\n  Flight entry ${i+1}/${rows.length}  ${r.date}  ${r.flt}  ${r.from}-${r.to}  ${r.reg}`);
      let ts=await q('   Choose aircraft type [1-12] (default 1 = A300): ');
      perEntryType[i] = TYPE_MAP[ts] || TYPE_MAP['1'];
    }
  }

// Round to 1dp preserving: displayed Day + displayed Night = displayed Instrument
function r1(v){ return +((+v||0).toFixed(1)); }
function splitConsistent(total, partA, partB){
  const rt = r1(total);
  if(total === 0) return [0,0];
  const a = partA/total * rt;
  const b = partB/total * rt;
  const ra = r1(a);
  const rb = rt - ra;
  return [ra, rb];
}

  // ================= build entries ========================================
  let entries=rows.map((r, i)=>{
    if(r.sim){
      const si=simInfo[r.date]||{cap:(/^(P|I8|IR)/i.test(r.code)?'P1 U/S':'P/UT'),reg:'CPA14',tkoff:0,ldg:0};
      const dayCells=[0,0,0,0]; const nightCells=[0,0,0,0];
      // Captain (CN): default simulator session = P1 with SELF as PIC; manual
      // override chosen in the simulator prompt (simInfo[r.date].cap) is respected.
      const simCap = rank==='CN' ? (simInfo[r.date] ? simInfo[r.date].cap : 'P1') : si.cap;
      const simPic = rank==='CN' ? 'SELF' : '';
      return {sim:true,date:r.date,type:normType(r.type),reg:si.reg,flt:'',code:r.code,
        fromIcao:'-',toIcao:'-',off:'',on:'',block:'',jrny:'SIM',
        dayCells, nightCells,
        instr:2.0,simhr:4.0,tkoff:si.tkoff,ldg:si.ldg,auto:'',
        remarks:`SIM SESSION Training type: ${r.code}`,
        capacity:simCap, pic:simPic, self:cnSelfValue(i), cr:'off'};
    }
    const dep=ap(r.from), arr=ap(r.to);
    const route=!!(APT[r.from]&&APT[r.to]);
    const dn=dayNight(r.off,r.on,dep.lat,dep.lon,route?arr.lat:NaN,route?arr.lon:NaN,dateBaseMs(r.date));
    const blockHr=r.block/60;
    let crMode='off'; // 'auto' | '3m' | '4m' | 'off'
    let fct=1;
    if(cruise==='yes'){
      // Resolution order: card-3 per-flight default > auto (>8hr)
      let mode=null;
      if(cr7[i]) mode = cr7[i]; // 'auto'|'3m'|'4m'|'off'
      else if(blockHr>8) mode = 'auto';
      if(mode){
        crMode = mode;
        if(mode==='3m') fct = factor3M;
        else if(mode==='4m') fct = factor4M;
        else if(mode==='auto') fct = (blockHr < crThreshold ? factor3M : factor4M);
        else fct = 1;
      }
    }
    const cap=capForFlight(r);
    const ci=capIdx(cap);
    const dayCells=[0,0,0,0]; const nightCells=[0,0,0,0];
    // Compute exact values
    const exactDay = dn.day*fct;
    const exactNight = dn.night*fct;
    const exactInstr = blockHr*fct;  // = exactDay + exactNight
    // Round consistently: displayed Day + displayed Night = displayed Instrument
    const [rDay, rNight] = splitConsistent(exactInstr, exactDay, exactNight);
    const rInstr = r1(exactInstr);
    dayCells[ci] = rDay;
    nightCells[ci] = rNight;
    const eType = mixedFleet ? (perEntryType[i] || globalType) : globalType;
    const off4=r.offTxt.replace(':',''), on4=r.onTxt.replace(':','');
    const airborne4 = r.airborneTxt ? r.airborneTxt.replace(':','') : '';
    const landing4 = r.landingTxt ? r.landingTxt.replace(':','') : '';
    const hasFltTime = !isNaN(r.airborne) && !isNaN(r.landing);
    const fltTimeHr = hasFltTime
      ? ((r.landing >= r.airborne ? r.landing - r.airborne : r.landing + 1440 - r.airborne) / 60)
      : 0;
    const autoTag = `AUTOLAND ${r.auto}`.trim();
    const fltTimeLine = hasFltTime
      ? `\nflt time: ${airborne4.slice(0,2)}:${airborne4.slice(2)}z-${landing4.slice(0,2)}:${landing4.slice(2)}z ${hrsMinTxt(fltTimeHr)} ${autoTag}`
      : `\n${autoTag}`;
    const flt = carrierPrefix + r.fltNum;
    return {sim:false,date:r.date,flt,from:r.from,to:r.to,reg:r.reg,
      fromIcao:r.fromIcao,toIcao:r.toIcao,type:eType,
      off:off4,on:on4,block:blockHr,
      jrny:`${r.fromIcao}-${r.toIcao}\n${off4.slice(0,2)}:${off4.slice(2)}z-${on4.slice(0,2)}:${on4.slice(2)}z`,
      dayCells, nightCells, cr:crMode, rawDay:dn.day, rawNight:dn.night,
      instr:rInstr, simhr:0.0, tkoff:r.toff, ldg:r.ldg, auto:r.auto,
      remarks:`${flt} ${r.fromIcao}-${r.toIcao}\nblk time: ${r.offTxt}${r.offDay||''}z-${r.onTxt}${r.onDay||''}z ${hrsMinTxt(blockHr)}${fltTimeLine}`,
      capacity:cap, pic:cnPicValue(i, r.commander), self:cnSelfValue(i)};
  });

  // ================= preview + manual edit / delete =======================
  const SUBLBL=['P1','P1(U/S)','P2/P2X','P/UT'];
  const DAYH='Day '+SUBLBL.join('/'), NIGHTH='Night '+SUBLBL.join('/');
  function padS(s,w,right){
    s=String(s); if(s.length>w) s=s.slice(0,Math.max(0,w-1))+'~';
    return right ? s.padStart(w) : s.padEnd(w);
  }
  function calcTotals(list){
    // Stored values are already pre-rounded and consistent. Sum directly.
    const t={tkoff:+bf.tkoff||0,ldg:+bf.ldg||0,instr:+bf.instr||0,sim:+bf.sim||0,
      day:[...bf.day],night:[...bf.night]};
    for(const e of list){
      t.tkoff+=+e.tkoff||0; t.ldg+=+e.ldg||0; t.instr+=e.instr||0; t.sim+=e.simhr||0;
      for(let d=0;d<4;d++){ t.day[d]+=e.dayCells[d]||0; t.night[d]+=e.nightCells[d]||0; }
    }
    return t;
  }
  function totalsTxt(t){
    return `T/O=${t.tkoff}  LDG=${t.ldg}  day=[${t.day.map(v=>v.toFixed(1)).join(', ')}]  night=[${t.night.map(v=>v.toFixed(1)).join(', ')}]  instr=${t.instr.toFixed(1)}  sim=${t.sim.toFixed(1)}`;
  }
  function applyCr(e){
    if(e.sim) return;
    const blk=+e.block||0;
    let fct=1;
    if(e.cr==='3m') fct=factor3M;
    else if(e.cr==='4m') fct=factor4M;
    else if(e.cr==='auto') fct = (blk < crThreshold ? factor3M : factor4M);
    const ci = capIdx(e.capacity);
    e.dayCells=[0,0,0,0]; e.nightCells=[0,0,0,0];
    const exactDay = e.rawDay*fct;
    const exactNight = e.rawNight*fct;
    const exactInstr = blk*fct;
    const [rDay, rNight] = splitConsistent(exactInstr, exactDay, exactNight);
    e.dayCells[ci]=rDay;
    e.nightCells[ci]=rNight;
    e.instr=r1(exactInstr);
  }
  function crLbl(e){
    if(e.sim) return '-';
    if(cruise!=='yes') return '-';
    const map={'auto':'Au','3m':'3M','4m':'4M','off':'Off'};
    return map[e.cr] || '?';
  }
  function renderPreview(){
    console.log('');
    console.log('  PREVIEW — ' + entries.length + ' entr' + (entries.length===1?'y':'ies') + ' will go into the PDF:');
    console.log('  ' + padS('#',3,true) + ' ' + padS('Date',11) + ' ' + padS('Type',6) + ' ' + padS('Reg',6) + ' ' + padS('Cap',6) + ' ' + padS('CR',2,true) + ' ' + padS('Journey',25) + ' ' + padS('TO',2,true) + ' ' + padS('LDG',3,true) + ' ' + padS(DAYH,DAYH.length) + ' ' + padS(NIGHTH,NIGHTH.length) + ' ' + padS('Instr',6,true) + ' ' + padS('Sim',4,true) + '  Remarks');
    entries.forEach((e,i)=>{
      const day=[0,1,2,3].map(d=>(+e.dayCells[d]||0).toFixed(1)).join('/');
      const night=[0,1,2,3].map(d=>(+e.nightCells[d]||0).toFixed(1)).join('/');
      const to=e.tkoff===''||e.tkoff==null?'':String(e.tkoff);
      const ld=e.ldg===''||e.ldg==null?'':String(e.ldg);
      console.log('  ' + padS(String(i+1),3,true) + ' ' + padS(fmtDate(e.date),11) + ' ' + padS(e.type||'-',6) + ' ' + padS(e.reg||'-',6) + ' ' + padS(e.capacity,6) + ' ' + padS(crLbl(e),2,true) + ' ' + padS(e.jrny,25) + ' ' + padS(to,2,true) + ' ' + padS(ld,3,true) + ' ' + padS(day,DAYH.length) + ' ' + padS(night,NIGHTH.length) + ' ' + padS((+e.instr||0).toFixed(1),6,true) + ' ' + padS((+e.simhr||0).toFixed(1),4,true) + '  ' + String(e.remarks||'').slice(0,40));
    });
    console.log('');
    const bt={tkoff:+bf.tkoff||0,ldg:+bf.ldg||0,instr:+bf.instr||0,sim:+bf.sim||0,day:bf.day,night:bf.night};
    console.log('  TOTALS BROUGHT FORWARD  ' + totalsTxt(bt));
    console.log('  TOTALS CARRIED FORWARD  ' + totalsTxt(calcTotals(entries)));
  }
  async function editEntryFlow(e, n){
    console.log(`\n  --- Edit entry ${n} — press Enter to keep the value shown in [brackets] ---`);
    const ask=async(label,cur)=>{ const v=await q(`   ${label} [${cur}]: `); return v==='' ? cur : v; };
    const num=async(label,cur)=>{ const v=await ask(label,(+cur||0).toFixed(1)); const x=parseFloat(v); return isNaN(x)?0:x; };
    const int=async(label,cur)=>{ const v=await ask(label,cur===''||cur==null?'':String(cur)); if(v==='') return ''; const x=parseInt(v,10); return isNaN(x)?0:x; };
    e.date  = await ask('Date (YYYY/MM/DD or text)', e.date);
    e.type  = await ask('Type', e.type||'');
    e.reg   = await ask('Registration', e.reg||'');
    e.pic   = await ask('Pilot-in-command', e.pic||'');
    e.self  = await ask('Co-pilot or Student', e.self||'');
    const capList=['P1','P1 U/S','P2','P2X','P/UT'];
    const curCap=capList.indexOf(e.capacity)>=0 ? String(capList.indexOf(e.capacity)+1) : e.capacity;
    console.log('   capacity: 1) P1  2) P1 U/S  3) P2  4) P2X  5) P/UT   (or type the text, e.g. P2X)');
    const capIn=await ask('Operating capacity [1-5 or text]', curCap);
    e.capacity = CAP_MAP[capIn] || (capList.indexOf(capIn)>=0 ? capIn : e.capacity);
    e.jrny  = await ask('Journey (From -To (Dep) (Times) (Arr), or SIM)', e.jrny||'');
    e.block = await num('Block hours', e.block);
    if(!e.sim && cruise === 'yes'){
      const blk = +e.block||0;
      const modes=['auto','3m','4m','off'];
      const curIdx = modes.indexOf(e.cr);
      console.log('   Cruise relief mode: 1) Auto  2) 3-man  3) 4-man  4) Off');
      const hint = {auto:`Auto (threshold ${crThreshold}hr: ${blk < crThreshold ? '3-man' : '4-man'})`,'3m':`3-man factor ${factor3M}`,'4m':`4-man factor ${factor4M}`,'off':'No factor (1.0)'}[e.cr];
      const v = (await ask(`Cruise relief mode [1-4] (current: ${modes[curIdx>=0?curIdx:0]+1}=${modes[curIdx>=0?curIdx:0]}, ${hint})`, String(curIdx+1))).trim();
      const idx = parseInt(v,10)-1;
      if(!isNaN(idx) && idx>=0 && idx<4){
        const newMode = modes[idx];
        if(newMode !== e.cr){ e.cr = newMode; applyCr(e); }
      }
    }
    e.tkoff = await int('Take-offs', e.tkoff);
    e.ldg   = await int('Landings', e.ldg);
    for(let d=0;d<4;d++) e.dayCells[d]   = await num('Day '+SUBLBL[d]+' (hr)', e.dayCells[d]);
    for(let d=0;d<4;d++) e.nightCells[d] = await num('Night '+SUBLBL[d]+' (hr)', e.nightCells[d]);
    e.instr  = await num('Instrument flying (hr)', e.instr);
    e.simhr  = await num('Simulator time (hr)', e.simhr);
    e.remarks= await ask('Remarks', e.remarks||'');
  }
  for(;;){
    renderPreview();
    console.log('');
    console.log('  Edit or delete before writing the PDF:');
    console.log('   - type a row number (e.g. 7) to edit EVERY field of that entry;');
    if(cruise === 'yes') console.log('   - type c7 to cycle cruise relief mode (Auto → 3-man → 4-man → Off) for row 7;');
    console.log('   - type d7 to delete row 7;');
    console.log('   - press Enter to write the PDF with the entries as shown.');
    const ans=(await q('  Row to edit / delete (Enter = write PDF): ')).trim();
    if(ans==='') break;
    const md=ans.match(/^d\s*(\d+)$/i);
    if(md){
      const n=+md[1];
      if(n<1||n>entries.length){ console.log(`  No row ${n}.`); continue; }
      if(entries.length<=1){ console.log('  Cannot delete the only remaining entry.'); continue; }
      const rm=entries.splice(n-1,1)[0];
      console.log(`  Deleted row ${n}: ${fmtDate(rm.date)}  ${rm.jrny}  (${rm.capacity}).  ${entries.length} entries left.`);
      continue;
    }
    const mc=ans.match(/^c\s*(\d+)$/i);
    if(mc){
      const n=+mc[1];
      if(n<1||n>entries.length){ console.log(`  No row ${n}.`); continue; }
      const e=entries[n-1];
      if(e.sim){ console.log(`  Row ${n} is a simulator session — cruise relief does not apply.`); continue; }
      if(cruise !== 'yes'){ console.log('  Cruise relief is off (you answered No in question 3) — nothing to toggle.'); continue; }
      const modes=['auto','3m','4m','off'];
      const curIdx = modes.indexOf(e.cr);
      const nextIdx = (curIdx+1)%4;
      e.cr = modes[nextIdx];
      applyCr(e);
      const blk=+e.block||0;
      const labels={'auto':`Auto (threshold ${crThreshold}hr: ${blk < crThreshold ? '3-man' : '4-man'})`,'3m':`3-man (factor ${factor3M})`,'4m':`4-man (factor ${factor4M})`,'off':'Off (factor 1.0)'};
      console.log(`  Row ${n}: cruise relief → ${labels[e.cr]}.  TOTALS CARRIED FORWARD now: ${totalsTxt(calcTotals(entries))}`);
      continue;
    }
    if(/^\d+$/.test(ans)){
      const n=+ans;
      if(n<1||n>entries.length){ console.log(`  No row ${n}.`); continue; }
      await editEntryFlow(entries[n-1], n);
      console.log(`  Updated row ${n}.  TOTALS CARRIED FORWARD now: ${totalsTxt(calcTotals(entries))}`);
      continue;
    }
    console.log('  Please type a row number, c<number>, d<number>, or press Enter.');
  }

  // ================= end-of-run summary ===================================
  const capOf = e => e.capacity;
  const capCount={};
  entries.forEach(e=>{ const c=capOf(e); capCount[c]=(capCount[c]||0)+1; });
  const capList = Object.keys(capCount).map(c=>`${c} x${capCount[c]}`).join(', ');
  const flights = entries.filter(e=>!e.sim);
  const sims  = entries.filter(e=>e.sim);
  const totalBlock = flights.reduce((s,e)=>s+(e.block||0),0);
  const totalSim   = sims.reduce((s,e)=>s+(e.simhr||0),0);
  const totalInstr = entries.reduce((s,e)=>s+(e.instr||0),0);
  const p1Time = entries.reduce((s,e)=>{ const c=capOf(e); if(c==='P1') return s+(e.dayCells[0]||0)+(e.nightCells[0]||0); return s; },0);
  const p2xTime = entries.reduce((s,e)=>{ const c=capOf(e); if(c==='P2'||c==='P2X') return s+(e.dayCells[2]||0)+(e.nightCells[2]||0); return s; },0);
  const regCount={};
  flights.forEach(e=>{ regCount[e.reg]=(regCount[e.reg]||0)+1; });
  let topReg='-', topCount=0;
  for(const reg in regCount){ if(regCount[reg]>topCount){ topCount=regCount[reg]; topReg=reg; } }
  const topHours = topCount>0 ? flights.filter(e=>e.reg===topReg).reduce((s,e)=>s+(e.block||0),0) : 0;
  console.log('');
  console.log('============================================================');
  console.log('  SUMMARY — what this script did');
  console.log('============================================================');
  console.log(`  Read ${TXT}: ${entries.length} records = ${flights.length} flights + ${sims.length} simulator session(s).`);
  console.log('  Computed block hours, split each flight into Day / Night along the');
  console.log('  route using the HKCAD night definition (sunset+30 min to sunrise-30 min,');
  console.log('  surface level), and logged all block hours as Instrument flying.');
  console.log(`  Rank: ${rank}` + (mixedFleet ? '  (mixed fleet: aircraft type chosen per entry)' : `  (aircraft type: ${globalType} for all entries)`));
  console.log(`  Capacity per entry: ${capList}`);
  const fmtF = v => (+v||0).toFixed(2);
  if(cruise === 'yes'){
    const crCount = flights.filter(e=>e.cr!=='off').length;
    console.log(`  Cruise relief: on — 3-man factor ${fmtF(factor3M)} (below ${crThreshold}hr), 4-man factor ${fmtF(factor4M)} (at/above ${crThreshold}hr); applied to ${crCount} flight(s)`);
  } else {
    console.log('  Cruise relief: off — all block hours count in full (factor 1.0)');
  }
  console.log('');
  console.log('  Totals:');
  console.log(`    Total flight (block) time  : ${hrsMinTxt(totalBlock)}`);
  console.log(`    Total simulator time       : ${hrsMinTxt(totalSim)}`);
  console.log(`    Total instrument flying    : ${hrsMinTxt(totalInstr)}`);
  console.log(`    P1 time                    : ${hrsMinTxt(p1Time)}`);
  console.log(`    P2 / P2X time              : ${hrsMinTxt(p2xTime)}`);
  console.log(`    Most flown registration    : ${topReg}  (${topCount} flight(s), ${hrsMinTxt(topHours)})`);
  console.log('');
  console.log('  The results are written to a Form 407 A3-landscape PDF next to the .txt.');
  console.log('============================================================');
  console.log('');

  // ================= PDF (A3 landscape) ===================================
  const W=1190.55, H=841.89;   // A3 landscape
  const COLS=[
    {key:'date',   w:48, align:'c'},
    {key:'type',   w:38, align:'c'},
    {key:'reg',    w:46, align:'c'},
    {key:'pic',    w:64, align:'l'},
    {key:'self',   w:54, align:'c'},
    {key:'cap',    w:56, align:'c'},
    {key:'jrny',   w:148,align:'l'},
    {key:'tkoff',  w:30, align:'c'},
    {key:'ldg',    w:32, align:'c'},
    {key:'d0',w:30,align:'r'},{key:'d1',w:34,align:'r'},{key:'d2',w:34,align:'r'},{key:'d3',w:30,align:'r'},
    {key:'n0',w:30,align:'r'},{key:'n1',w:34,align:'r'},{key:'n2',w:34,align:'r'},{key:'n3',w:30,align:'r'},
    {key:'instr',w:46, align:'r'},
    {key:'sim',    w:44, align:'r'},
    {key:'rem',    w:200,align:'l'}];
  const totalW=COLS.reduce((s,c)=>s+c.w,0);
  const LM=(W-totalW)/2;
  let xs=[LM];
  COLS.forEach(c=>xs.push(xs[xs.length-1]+c.w));
  const ROW_P=32, EPP=18;

  function esc(s){ return String(s).replace(/\\/g,'\\\\').replace(/\(/g,'\\(').replace(/\)/g,'\\)'); }
  function fmt1(x){ return (parseFloat(x)||0).toFixed(1); }
  function fmtInt(x){ return x===''||x==null||x===undefined?'':String(Math.round(x)); }

  let content='';
  function w(op){ content+=op+'\n'; }
  // text at (x,y). align 'l' x=left edge, 'c' x=center, 'r' x=right edge.
  // maxW: if set, shrink font so text fits within maxW.
  function T(size,font,x,y,s,align,maxW){
    s=String(s);
    let sz=size;
    let tw=textWidth(sz,font,s);
    if(maxW && tw>maxW && tw>0){ sz=Math.max(4.5, sz*maxW/tw); tw=textWidth(sz,font,s); }
    let xx=x;
    if(align==='r') xx=x-tw;
    else if(align==='c') xx=x-tw/2;
    w(`BT /${font} ${sz.toFixed(2)} Tf 1 0 0 1 ${xx.toFixed(2)} ${y.toFixed(2)} Tm (${esc(s)}) Tj ET`);
  }
  // Multi-line text: split on \n, render each line at y, y-lineHeight, y-2*lineHeight...
  // y is the baseline of the FIRST (top) line. Subsequent lines go DOWN (lower y).
  // cellBottom (optional): bottom edge of the cell — if the lines would spill below
  // it, the line height is compressed (and the font shrunk) so the text always
  // stays inside its cell, no matter how many lines the user typed.
  function Tml(size,font,x,y,s,align,maxW,lineHeight,cellBottom){
    const lines=String(s).split('\n');
    const n=lines.length;
    let lh=lineHeight;
    let baseSize=size;
    if(cellBottom!==undefined && n>1){
      const avail=y-cellBottom;
      if((n-1)*lh > avail){
        lh=Math.max(0.5, avail/(n-1));
        if(lh < baseSize*0.95) baseSize=Math.max(1.2, lh*0.95);
      }
    }
    lines.forEach((line,li)=>{
      let sz=baseSize;
      let tw=textWidth(sz,font,line);
      if(maxW && tw>maxW && tw>0){ sz=Math.max(2, sz*maxW/tw); tw=textWidth(sz,font,line); }
      let xx=x;
      if(align==='r') xx=x-tw;
      else if(align==='c') xx=x-tw/2;
      const yy=y - li*lh;
      w(`BT /${font} ${sz.toFixed(2)} Tf 1 0 0 1 ${xx.toFixed(2)} ${yy.toFixed(2)} Tm (${esc(line)}) Tj ET`);
    });
  }
  // PDF line operators: m = moveto, l = lineto, S = stroke
  function V(x,y1,y2){ w(`${x.toFixed(2)} ${y1.toFixed(2)} m ${x.toFixed(2)} ${y2.toFixed(2)} l S`); }
  function Hl(y,x1,x2){ w(`${x1.toFixed(2)} ${y.toFixed(2)} m ${x2.toFixed(2)} ${y.toFixed(2)} l S`); }

  const totalPages=Math.ceil(entries.length/EPP);

  // ---- page vertical geometry (y decreases downward) ----
  const title1Y=H-44;
  const title2Y=H-64;
  const infoY=H-84;
  const tblTop=H-104;            // top edge of table
  const grpBot=tblTop-18;        // bottom of Day/Night group row
  const subBot=grpBot-24;        // bottom of sub-header row (merged header = 42pt tall)
  const bfBot=subBot-18;         // bottom of brought-forward row
  const dataTop=bfBot;           // top of first data row
  const lastBot=dataTop-EPP*ROW_P;
  const cfBot=lastBot-18;        // bottom of carried-forward row
  const tblBot=cfBot;

  let running={tkoff:bf.tkoff,ldg:bf.ldg,instr:bf.instr,sim:bf.sim,
    day:[...bf.day],night:[...bf.night]};
  const dayKeys=['d0','d1','d2','d3'];
  const nightKeys=['n0','n1','n2','n3'];
  const headerMerged=[0,1,2,3,4,5,6,7,8,17,18,19];   // columns whose header spans the whole header height
  const subCols=[9,10,11,12,13,14,15,16];           // Day/Night sub-columns
  const subLabels={9:'P1',10:'P1(U/S)',11:'P2/P2X',12:'P/UT',13:'P1',14:'P1(U/S)',15:'P2/P2X',16:'P/UT'};
  const mergedLabels={
    0:'Date',1:'Type',2:'Registration',3:'Pilot-in-command',
    4:'Co-pilot or\nStudent',5:"Holder's\noperating\ncapacity",
    6:'From -To\n(Dep) (Times) (Arr)',7:'Take-\noffs',8:'Landings',
    17:'Instrument\nFlying',18:'Simulator\nTime',19:'Remarks'
  };

  function renderPage(pageEntries,pageNo,bfIn){
    content='';
    // opaque white page background: the iOS 26 PDF viewer paints its own dark
    // background behind transparent pages, which makes black text unreadable
    w(`1 g 0 0 ${W} ${H} re f 0 g`);
    w('0.6 w');   // line width
    // titles (well above table)
    w(`BT /F2 15 Tf 1 0 0 1 ${((W-textWidth(15,'F2','HONG KONG CIVIL AVIATION DEPARTMENT'))/2).toFixed(2)} ${title1Y.toFixed(2)} Tm (HONG KONG CIVIL AVIATION DEPARTMENT) Tj ET`);
    w(`BT /F2 12 Tf 1 0 0 1 ${((W-textWidth(12,'F2','FORM 407  PERSONAL FLYING LOG BOOK'))/2).toFixed(2)} ${title2Y.toFixed(2)} Tm (FORM 407  PERSONAL FLYING LOG BOOK) Tj ET`);
    const infoStr='Period: 2025/09/01 - 2026/12/17   Report Date: 2026/12/17';
    w(`BT /F1 9 Tf 1 0 0 1 ${((W-textWidth(9,'F1',infoStr))/2).toFixed(2)} ${infoY.toFixed(2)} Tm (${esc(infoStr)}) Tj ET`);

    // ---- banded shading: light shade on odd rows (1st, 3rd, 5th, ...) ----
    w('0.92 g');   // very light gray fill
    for(let k=0;k<pageEntries.length;k+=2){
      const yb=dataTop-(k+1)*ROW_P;   // bottom of the row band (y decreases downward)
      w(`${xs[0].toFixed(2)} ${yb.toFixed(2)} ${(xs[xs.length-1]-xs[0]).toFixed(2)} ${ROW_P.toFixed(2)} re f`);
    }
    w('0 g 0 G');   // reset fill & stroke to black for lines and text

    // ---- vertical lines, segmented by band ----
    const skipBfCf = (i) => (i>=1 && i<=5);   // merged label cell xs[0]..xs[6] in totals rows
    // header sub row
    for(let i=0;i<xs.length;i++) V(xs[i], subBot, grpBot);
    // brought-forward row (label cell merged)
    for(let i=0;i<xs.length;i++) if(!skipBfCf(i)) V(xs[i], bfBot, subBot);
    // data rows
    for(let i=0;i<xs.length;i++) V(xs[i], lastBot, bfBot);
    // carried-forward row (label cell merged)
    for(let i=0;i<xs.length;i++) if(!skipBfCf(i)) V(xs[i], cfBot, lastBot);
    // group header row band (top -> grpBot): skip internals of merged groups
    for(let i=0;i<xs.length;i++){
      const insideDay=(i>=10&&i<=12), insideNight=(i>=14&&i<=16);
      if(!insideDay && !insideNight) V(xs[i], grpBot, tblTop);
    }

    // ---- horizontal lines ----
    Hl(tblTop, xs[0], xs[xs.length-1]);
    Hl(grpBot, xs[9], xs[17]);                       // only under Day/Night group headers
    Hl(subBot, xs[0], xs[xs.length-1]);
    Hl(bfBot, xs[0], xs[xs.length-1]);
    for(let k=1;k<=EPP;k++) Hl(dataTop-k*ROW_P, xs[0], xs[xs.length-1]);
    Hl(tblBot, xs[0], xs[xs.length-1]);

    // ---- header: group labels ----
    T(8,'F2',(xs[9]+xs[13])/2, grpBot+5, 'Day flying', 'c');
    T(8,'F2',(xs[13]+xs[17])/2, grpBot+5, 'Night flying', 'c');

    // ---- header: merged labels (span full header height) ----
    const hdrMid=(tblTop+subBot)/2;
    headerMerged.forEach(ci=>{
      const cx=xs[ci]+COLS[ci].w/2;
      const lines=mergedLabels[ci].split('\n');
      if(lines.length===1){
        T(6.8,'F2',cx,hdrMid-2.5,lines[0],'c',COLS[ci].w-4);
      } else if(lines.length===2){
        T(6.8,'F2',cx,hdrMid+3.5,lines[0],'c',COLS[ci].w-4);
        T(6.8,'F2',cx,hdrMid-8.5,lines[1],'c',COLS[ci].w-4);
      } else {
        T(6.8,'F2',cx,hdrMid+9.5,lines[0],'c',COLS[ci].w-4);
        T(6.8,'F2',cx,hdrMid-1.5,lines[1],'c',COLS[ci].w-4);
        T(6.8,'F2',cx,hdrMid-12.5,lines[2],'c',COLS[ci].w-4);
      }
    });
    // ---- header: sub-column labels ----
    subCols.forEach(ci=>{
      T(6.8,'F2',xs[ci]+COLS[ci].w/2, subBot+8, subLabels[ci], 'c', COLS[ci].w-2);
    });

    // ---- brought-forward row ----
    const bfBase=bfBot+6;
    T(8,'F1',xs[0]+4,bfBase,'TOTALS BROUGHT FORWARD','l');
    T(8,'F1',xs[7]+COLS[7].w/2,bfBase,fmtInt(bfIn.tkoff),'c');
    T(8,'F1',xs[8]+COLS[8].w/2,bfBase,fmtInt(bfIn.ldg),'c');
    dayKeys.forEach((k,di)=>{ const ci=9+di; T(8,'F1',xs[ci]+COLS[ci].w-3,bfBase,fmt1(bfIn.day[di]),'r'); });
    nightKeys.forEach((k,di)=>{ const ci=13+di; T(8,'F1',xs[ci]+COLS[ci].w-3,bfBase,fmt1(bfIn.night[di]),'r'); });
    T(8,'F1',xs[17]+COLS[17].w-3,bfBase,fmt1(bfIn.instr),'r');
    T(8,'F1',xs[18]+COLS[18].w-3,bfBase,fmt1(bfIn.sim),'r');

    // ---- data rows ----
    for(let k=0;k<pageEntries.length;k++){
      const e=pageEntries[k];
      const rowTop=dataTop-k*ROW_P;
      const yUp=rowTop-11;      // upper line baseline
      const yLo=rowTop-24;      // lower line baseline
      // upper line
      T(8.5,'F1',xs[0]+COLS[0].w/2,yUp,fmtDate(e.date),'c',COLS[0].w-4);
      T(8.5,'F1',xs[1]+COLS[1].w/2,yUp,e.type||'-','c',COLS[1].w-4);
      T(8.5,'F1',xs[2]+COLS[2].w/2,yUp,e.reg||'-','c',COLS[2].w-4);
      T(8.5,'F1',xs[3]+3,yUp,e.pic,'l',COLS[3].w-6);
      T(8.5,'F1',xs[4]+COLS[4].w/2,yUp,e.self,'c',COLS[4].w-4);
      T(8.5,'F1',xs[5]+COLS[5].w/2,yUp,e.capacity,'c',COLS[5].w-4);
      Tml(8.5,'F1',xs[6]+3,yUp,e.jrny,'l',COLS[6].w-6,10,rowTop-ROW_P+3);
      T(8.5,'F1',xs[7]+COLS[7].w/2,yUp,fmtInt(e.tkoff),'c',COLS[7].w-4);
      T(8.5,'F1',xs[8]+COLS[8].w/2,yUp,fmtInt(e.ldg),'c',COLS[8].w-4);
      dayKeys.forEach((kk,di)=>{
        const ci=9+di; const v=e.dayCells[di]||0;
        T(8.5,'F1',xs[ci]+COLS[ci].w-3,yUp,fmt1(v),'r',COLS[ci].w-4);
      });
      nightKeys.forEach((kk,di)=>{
        const ci=13+di; const v=e.nightCells[di]||0;
        T(8.5,'F1',xs[ci]+COLS[ci].w-3,yUp,fmt1(v),'r',COLS[ci].w-4);
      });
      T(8.5,'F1',xs[17]+COLS[17].w-3,yUp,fmt1(e.instr),'r',COLS[17].w-4);
      T(8.5,'F1',xs[18]+COLS[18].w-3,yUp,fmt1(e.simhr),'r',COLS[18].w-4);
      Tml(8,'F1',xs[19]+3,yUp,e.remarks,'l',COLS[19].w-6,10,rowTop-ROW_P+3);
      // running totals — stored values are already pre-rounded and consistent.
      // Sum directly without re-rounding.
      running.tkoff+=+e.tkoff||0; running.ldg+=+e.ldg||0;
      running.instr+=e.instr||0; running.sim+=e.simhr||0;
      dayKeys.forEach((kk,di)=>{ running.day[di]+=e.dayCells[di]||0; });
      nightKeys.forEach((kk,di)=>{ running.night[di]+=e.nightCells[di]||0; });
    }

    // ---- carried-forward row ----
    const cfBase=cfBot+6;
    T(8,'F2',xs[0]+4,cfBase,'TOTALS CARRIED FORWARD','l');
    T(8,'F2',xs[7]+COLS[7].w/2,cfBase,fmtInt(running.tkoff),'c');
    T(8,'F2',xs[8]+COLS[8].w/2,cfBase,fmtInt(running.ldg),'c');
    dayKeys.forEach((kk,di)=>{ const ci=9+di; T(8,'F2',xs[ci]+COLS[ci].w-3,cfBase,fmt1(running.day[di]),'r'); });
    nightKeys.forEach((kk,di)=>{ const ci=13+di; T(8,'F2',xs[ci]+COLS[ci].w-3,cfBase,fmt1(running.night[di]),'r'); });
    T(8,'F2',xs[17]+COLS[17].w-3,cfBase,fmt1(running.instr),'r');
    T(8,'F2',xs[18]+COLS[18].w-3,cfBase,fmt1(running.sim),'r');

    w(`BT /F1 8 Tf 1 0 0 1 ${((W-120)/2).toFixed(2)} 24 Tm (Page ${pageNo} of ${totalPages}) Tj ET`);
    return {...running};
  }

  const chunks=[]; for(let i=0;i<entries.length;i+=EPP) chunks.push(entries.slice(i,i+EPP));
  const N=totalPages;
  const F1_OBJ=3+2*N, F2_OBJ=4+2*N;
  const pageObjs=[],contentObjs=[],pageContents=[];
  let carried={...bf};
  chunks.forEach((ce,pi)=>{
    carried=renderPage(ce,pi+1,carried);
    pageContents.push(content);
    contentObjs.push(3+2*pi); pageObjs.push(4+2*pi);
  });

  // ================= assemble PDF =========================================
  let out='%PDF-1.7\n'; const offsets=[];
  function addObj(body){ offsets.push(out.length); out+=body; }
  addObj(`1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n`);
  addObj(`2 0 obj\n<< /Type /Pages /Kids [${pageObjs.map(p=>p+' 0 R').join(' ')}] /Count ${N} >>\nendobj\n`);
  pageContents.forEach((cnt,pi)=>{
    const co=contentObjs[pi],po=pageObjs[pi];
    const def=zlib.deflateSync(cnt);
    addObj(`${co} 0 obj\n<< /Filter /FlateDecode /Length ${def.length} >>\nstream\n${def.toString('latin1')}\nendstream\nendobj\n`);
    addObj(`${po} 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${W} ${H}] /Resources << /Font << /F1 ${F1_OBJ} 0 R /F2 ${F2_OBJ} 0 R >> >> /Contents ${co} 0 R >>\nendobj\n`);
  });
  addObj(`${F1_OBJ} 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n`);
  addObj(`${F2_OBJ} 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n`);
  const xrefPos=out.length;
  out+='xref\n0 '+(offsets.length+1)+'\n0000000000 65535 f \n';
  offsets.forEach(o=>out+=''+String(o).padStart(10,'0')+' 00000 n \n');
  out+=`trailer\n<< /Size ${offsets.length+1} /Root 1 0 R >>\nstartxref\n${xrefPos}\n%%EOF\n`;
  if(rl) rl.close();
  fs.writeFileSync(OUT,out,'latin1');
  console.log('\nWROTE '+OUT);
  console.log('  pages: '+totalPages+'   logbook rows: '+entries.length+' (18 per page)');
  console.log('  totals carried forward: T/O='+running.tkoff+'  LDG='+running.ldg+
    '  day=['+running.day.map(v=>v.toFixed(1)).join(', ')+']'+
    '  night=['+running.night.map(v=>v.toFixed(1)).join(', ')+']'+
    '  instr='+running.instr.toFixed(1)+'  sim='+running.sim.toFixed(1));
}
main().catch(e=>{ console.error(e); process.exit(1); });
NODE_EOF

echo "Generating PDF from: $TXT"
if [ -t 0 ]; then export LB_TTY=1; fi
"$NODE" "$GEN" "$TXT"
rc=$?
rm -f "$GEN"
if [ $rc -eq 0 ]; then echo ""; echo "Done: ${TXT%.txt}.pdf"; echo "(PDF written next to the .txt)"; else echo "ERROR: PDF generation failed (exit $rc)" >&2; exit $rc; fi
