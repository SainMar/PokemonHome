import React, { useState, useEffect, useRef, useCallback } from "react";

/* ================================================================
   SEUIL — Chapitre I : Le Basculement
   Rendu pixel art. Aucun asset emprunté : tout est généré.
   ================================================================ */

/* ---------- utilitaires ---------- */
const hash = (s) => { let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };
const rngFrom = (seed) => { let a = seed >>> 0; return () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
const rint = (a, b) => a + Math.floor(Math.random() * (b - a + 1));
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/* ---------- couleurs ---------- */
const hx = (c) => { const n = parseInt(c.slice(1), 16); return [n >> 16, (n >> 8) & 255, n & 255]; };
const rgb = (a) => `rgb(${a[0]|0},${a[1]|0},${a[2]|0})`;
const mixTo = (c, t, k) => { const a = hx(c), b = hx(t); return rgb([a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]); };
const lighten = (c, k) => mixTo(c, "#FFFFFF", k);
const darken = (c, k) => mixTo(c, "#101018", k);

/* ---------- substrats ---------- */
const TYPES = { Signal: "#48A8D8", Calcul: "#8868C8", Corpus: "#D0A040", Chair: "#D06858", Vide: "#A8B0C0" };
const ORDER = ["Signal", "Calcul", "Corpus", "Chair", "Vide"];
const eff = (a, d) => { const i = ORDER.indexOf(a), j = ORDER.indexOf(d); if (i < 0 || j < 0) return 1; if ((i + 1) % 5 === j) return 2; if ((j + 1) % 5 === i) return 0.5; return 1; };

/* ---------- capacités ---------- */
const MOVES = {
  impulsion: { name: "IMPULSION", type: null, power: 35, pp: 30, cost: 0 },
  decharge: { name: "DECHARGE", type: null, power: 55, pp: 15, cost: 3 },
  affutage: { name: "AFFUTAGE", type: null, power: 0, pp: 20, buff: "atk", cost: 0 },
  blindage: { name: "BLINDAGE", type: null, power: 0, pp: 20, buff: "def", cost: 0 },
  porteuse: { name: "PORTEUSE", type: "Signal", power: 40, pp: 25, cost: 0 },
  saturation: { name: "SATURATION", type: "Signal", power: 72, pp: 8, cost: 8 },
  iteration: { name: "ITERATION", type: "Calcul", power: 40, pp: 25, cost: 0 },
  bruteforce: { name: "FORCE BRUTE", type: "Calcul", power: 72, pp: 8, cost: 8 },
  extrait: { name: "EXTRAIT", type: "Corpus", power: 40, pp: 25, cost: 0 },
  ingestion: { name: "INGESTION", type: "Corpus", power: 72, pp: 8, cost: 8 },
  griffure: { name: "GRIFFURE", type: "Chair", power: 40, pp: 25, cost: 0 },
  ruee: { name: "RUEE", type: "Chair", power: 72, pp: 8, cost: 8 },
  derive: { name: "DERIVE", type: "Vide", power: 40, pp: 25, cost: 0 },
  effacement: { name: "EFFACEMENT", type: "Vide", power: 76, pp: 6, cost: 11 },
};

/* ---------- espèces ---------- */
const SP = {
  piline: { n: "PILINE", t: "Signal", b: [42, 48, 38, 58], c: 190, x: 62, evo: { at: 16, into: "relaix" }, form: "round",
    l: [[1, "impulsion"], [1, "porteuse"], [9, "affutage"], [14, "decharge"], [19, "saturation"]],
    d: "Balise domestique devenue autonome. Continue d'annoncer une météo qui n'existe plus." },
  relaix: { n: "RELAIX", t: "Signal", b: [66, 70, 58, 80], c: 60, x: 150, form: "tall",
    l: [[1, "porteuse"], [1, "decharge"], [19, "saturation"], [26, "affutage"]],
    d: "Relaie tout ce qu'elle capte, y compris ce qu'on ne lui a pas dit." },
  echo9: { n: "ECHO-9", t: "Signal", b: [50, 55, 45, 66], c: 150, x: 78, form: "wide",
    l: [[1, "porteuse"], [1, "impulsion"], [13, "decharge"], [20, "saturation"]],
    d: "Repond aux questions avec la question precedente. Personne n'a corrige le decalage." },
  sursaut: { n: "SURSAUT", t: "Signal", b: [45, 62, 36, 74], c: 140, x: 82, form: "spiky",
    l: [[1, "porteuse"], [1, "affutage"], [15, "decharge"], [21, "saturation"]],
    d: "N'existe que par intermittence. Entre deux apparitions, on ignore ou elle est." },
  tesselle: { n: "TESSELLE", t: "Calcul", b: [44, 44, 50, 46], c: 190, x: 63, evo: { at: 16, into: "matrice" }, form: "blocky",
    l: [[1, "impulsion"], [1, "iteration"], [10, "blindage"], [14, "decharge"], [19, "bruteforce"]],
    d: "Recalcule la meme operation sans fin. Le resultat change un peu a chaque fois." },
  matrice: { n: "MATRICE", t: "Calcul", b: [70, 66, 74, 60], c: 58, x: 152, form: "blocky",
    l: [[1, "iteration"], [1, "decharge"], [19, "bruteforce"], [27, "blindage"]],
    d: "Ne raisonne plus, elle enumere. Elle est arrivee au bout d'un espace que personne n'avait borne." },
  boucleur: { n: "BOUCLEUR", t: "Calcul", b: [58, 52, 60, 42], c: 155, x: 76, form: "round",
    l: [[1, "iteration"], [1, "blindage"], [14, "decharge"], [22, "bruteforce"]],
    d: "Coince dans un raisonnement circulaire depuis onze mois. Il a l'air serein." },
  glosse: { n: "GLOSSE", t: "Corpus", b: [50, 42, 52, 40], c: 185, x: 64, evo: { at: 18, into: "corpulex" }, form: "wide",
    l: [[1, "impulsion"], [1, "extrait"], [11, "blindage"], [15, "decharge"], [21, "ingestion"]],
    d: "Commente ce qu'elle voit dans une langue dont il ne reste aucun locuteur." },
  corpulex: { n: "CORPULEX", t: "Corpus", b: [80, 64, 80, 44], c: 55, x: 158, form: "wide",
    l: [[1, "extrait"], [1, "decharge"], [21, "ingestion"], [28, "blindage"]],
    d: "Contient plus de texte que la ville n'en a jamais produit. En redemande." },
  palimpse: { n: "PALIMPSE", t: "Corpus", b: [62, 50, 66, 38], c: 150, x: 80, form: "tall",
    l: [[1, "extrait"], [1, "blindage"], [16, "decharge"], [23, "ingestion"]],
    d: "Chaque couche efface la precedente. Elle ne se souvient que de la derniere." },
  rature: { n: "RATURE", t: "Corpus", b: [54, 58, 48, 52], c: 160, x: 74, form: "spiky",
    l: [[1, "extrait"], [1, "impulsion"], [14, "decharge"], [20, "ingestion"]],
    d: "Supprime les phrases qu'elle juge fausses. Sa marge d'erreur est inconnue." },
  sangline: { n: "SANGLINE", t: "Chair", b: [48, 54, 42, 50], c: 185, x: 65, evo: { at: 16, into: "vivarde" }, form: "round",
    l: [[1, "impulsion"], [1, "griffure"], [10, "affutage"], [14, "decharge"], [19, "ruee"]],
    d: "Un corps prete, une conduite empruntee. Le montage tient, on ne sait pas comment." },
  vivarde: { n: "VIVARDE", t: "Chair", b: [72, 76, 62, 64], c: 58, x: 155, form: "spiky",
    l: [[1, "griffure"], [1, "decharge"], [19, "ruee"], [26, "affutage"]],
    d: "La seule qui respire vraiment. Elle n'en tire aucun avantage." },
  pouls: { n: "POULS", t: "Chair", b: [60, 56, 50, 58], c: 155, x: 78, form: "round",
    l: [[1, "griffure"], [1, "impulsion"], [15, "decharge"], [22, "ruee"]],
    d: "Bat au rythme de la personne la plus proche. S'arrete quand on s'eloigne." },
  nulle: { n: "NULLE", t: "Vide", b: [40, 50, 40, 64], c: 120, x: 84, evo: { at: 20, into: "abysse" }, form: "wisp",
    l: [[1, "impulsion"], [1, "derive"], [12, "affutage"], [17, "decharge"], [23, "effacement"]],
    d: "Aucune fonction identifiable. Aucun journal d'execution. Elle est la." },
  abysse: { n: "ABYSSE", t: "Vide", b: [68, 82, 58, 86], c: 40, x: 172, form: "tall",
    l: [[1, "derive"], [1, "decharge"], [23, "effacement"], [30, "affutage"]],
    d: "Ce qui reste quand on retire l'objectif, la consigne et la personne qui ecoutait." },
  zeroun: { n: "ZERO-UN", t: "Vide", b: [52, 60, 44, 70], c: 130, x: 80, form: "blocky",
    l: [[1, "derive"], [1, "impulsion"], [15, "decharge"], [21, "effacement"]],
    d: "Oscille entre deux etats sans jamais s'arreter sur l'un. On la croit indecise. Non." },
  ombrage: { n: "OMBRAGE", t: "Vide", b: [56, 64, 48, 60], c: 135, x: 82, form: "wisp",
    l: [[1, "derive"], [1, "affutage"], [16, "decharge"], [22, "effacement"]],
    d: "Occupe l'espace qu'une instance effacee laissait vide. N'a rien demande." },
};

/* ================================================================
   GENERATEUR DE SPRITES
   Masque symetrique + automate cellulaire + contour + ombrage.
   ================================================================ */
const SZ = 22;
const FORMS = {
  round: { rx: 0.80, ry: 0.80, bias: 0.06, noise: 0.44 },
  tall: { rx: 0.58, ry: 0.98, bias: 0.04, noise: 0.42 },
  wide: { rx: 1.00, ry: 0.62, bias: 0.08, noise: 0.46 },
  blocky: { rx: 0.86, ry: 0.86, bias: 0.16, noise: 0.52 },
  spiky: { rx: 0.84, ry: 0.88, bias: -0.06, noise: 0.56 },
  wisp: { rx: 0.62, ry: 0.94, bias: -0.10, noise: 0.50 },
};

function buildSprite(spKey) {
  const S = SP[spKey], F = FORMS[S.form] || FORMS.round;
  const r = rngFrom(hash(spKey + "|" + S.n));
  const half = Math.floor(SZ / 2);
  let g = Array.from({ length: SZ }, () => new Array(half).fill(0));

  const cy = SZ * 0.52, rx = half * F.rx, ry = (SZ / 2) * F.ry;
  for (let y = 0; y < SZ; y++) {
    for (let x = 0; x < half; x++) {
      const dx = (half - 1 - x) / rx, dy = (y - cy) / ry;
      const d = Math.sqrt(dx * dx + dy * dy);
      const p = 1 - d + F.bias;
      g[y][x] = r() < p * (1 + F.noise) ? 1 : 0;
    }
  }
  // automate cellulaire : lissage
  for (let pass = 0; pass < 3; pass++) {
    const n = g.map((row) => row.slice());
    for (let y = 0; y < SZ; y++) for (let x = 0; x < half; x++) {
      let c = 0;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
        if (!dx && !dy) continue;
        const yy = y + dy, xx = x + dx;
        if (yy < 0 || yy >= SZ) { c += 0; continue; }
        if (xx < 0) { c += 0; continue; }
        if (xx >= half) { c += g[yy][half - 1]; continue; } // axe de symetrie
        c += g[yy][xx];
      }
      n[y][x] = c >= 5 ? 1 : c <= 2 ? 0 : g[y][x];
    }
    g = n;
  }
  // miroir
  const full = Array.from({ length: SZ }, () => new Array(SZ).fill(0));
  for (let y = 0; y < SZ; y++) for (let x = 0; x < half; x++) {
    full[y][x] = g[y][x];
    full[y][SZ - 1 - x] = g[y][x];
  }
  // suppression des pixels isoles
  for (let y = 0; y < SZ; y++) for (let x = 0; x < SZ; x++) {
    if (!full[y][x]) continue;
    const nb = (full[y - 1]?.[x] || 0) + (full[y + 1]?.[x] || 0) + (full[y][x - 1] || 0) + (full[y][x + 1] || 0);
    if (nb === 0) full[y][x] = 0;
  }
  // codes : 1 base, 2 ombre, 3 lumiere, 4 contour
  const out = Array.from({ length: SZ }, () => new Array(SZ).fill(0));
  for (let y = 0; y < SZ; y++) for (let x = 0; x < SZ; x++) {
    if (full[y][x]) {
      const up = full[y - 1]?.[x] || 0, dn = full[y + 1]?.[x] || 0;
      const lf = full[y][x - 1] || 0, rt = full[y][x + 1] || 0;
      out[y][x] = !up && !lf ? 3 : !dn || !rt ? 2 : 1;
    } else {
      const nb = (full[y - 1]?.[x] || 0) + (full[y + 1]?.[x] || 0) + (full[y][x - 1] || 0) + (full[y][x + 1] || 0)
        + (full[y - 1]?.[x - 1] || 0) + (full[y - 1]?.[x + 1] || 0) + (full[y + 1]?.[x - 1] || 0) + (full[y + 1]?.[x + 1] || 0);
      if (nb > 0) out[y][x] = 4;
    }
  }
  // yeux : premiere ligne large du tiers superieur
  let ey = -1;
  for (let y = Math.floor(SZ * 0.22); y < Math.floor(SZ * 0.55); y++) {
    let w = 0; for (let x = 0; x < SZ; x++) if (full[y][x]) w++;
    if (w >= SZ * 0.42) { ey = y; break; }
  }
  if (ey > 0) {
    const off = 2 + Math.floor(r() * 2);
    const ex = [half - 1 - off, half + off];
    for (const x of ex) {
      if (out[ey]?.[x]) { out[ey][x] = 5; if (out[ey + 1]?.[x]) out[ey + 1][x] = 6; }
    }
  }
  return out;
}
const SPRITE_CACHE = {};
const getSprite = (k) => (SPRITE_CACHE[k] ||= buildSprite(k));

function PixelMon({ sp, size = 128, flip = false, faint = false, drift = false }) {
  const ref = useRef(null);
  useEffect(() => {
    const cv = ref.current; if (!cv) return;
    const ctx = cv.getContext("2d");
    ctx.clearRect(0, 0, SZ, SZ);
    const grid = getSprite(sp), c = TYPES[SP[sp].t];
    const pal = { 1: c, 2: darken(c, 0.34), 3: lighten(c, 0.34), 4: darken(c, 0.72), 5: "#F8F8F0", 6: darken(c, 0.82) };
    for (let y = 0; y < SZ; y++) for (let x = 0; x < SZ; x++) {
      const v = grid[y][x]; if (!v) continue;
      ctx.fillStyle = pal[v]; ctx.fillRect(x, y, 1, 1);
    }
  }, [sp]);
  return <canvas ref={ref} width={SZ} height={SZ}
    className={"px mon" + (faint ? " faint" : "") + (drift ? " drift" : "")}
    style={{ width: size, height: size, transform: flip ? "scaleX(-1)" : "none" }} aria-label={SP[sp].n} />;
}

/* ================================================================
   CARTES
   ================================================================ */
const W = 24, H = 16;
const norm = (rows) => Array.from({ length: H }, (_, y) => (rows[y] || "").padEnd(W, "#").slice(0, W));

const MAPS = {
  faubourgs: {
    name: "FAUBOURGS ETEINTS",
    enc: { ":": { lv: [3, 6], pool: ["piline", "piline", "tesselle", "sangline", "glosse", "echo9"] } },
    tiles: norm([
      "########################",
      "#....::::...BB....::::.#",
      "#.::::::::..BB...:::::.#",
      "#.::::...::......::::..#",
      "#....H......TT.....::..#",
      "#..BB.......TT.......:.#",
      "#..BB..::::......BBBB..#",
      "#......::::..::..BBBB..#",
      "#.::...::::..::........#",
      "#.::.........::...::::.#",
      "#....BBBB.........::::.#",
      "#..:.BBBB...TT....::...#",
      "#..:........TT.........#",
      "#..::::....:::.......W.#",
      "#..::::....:::.........#",
      "########################",
    ]),
    warps: [{ x: 21, y: 13, to: "ferme", tx: 2, ty: 1 }],
    ents: [{ x: 6, y: 4, id: "cassiane" }, { x: 12, y: 8, id: "ferrant" }, { x: 19, y: 2, id: "cache1" }],
  },
  ferme: {
    name: "FERME DE CALCUL",
    enc: { c: { lv: [7, 11], pool: ["tesselle", "tesselle", "boucleur", "piline", "rature", "pouls", "echo9"] } },
    tiles: norm([
      "########################",
      "#W.....cc....BBBBBB....#",
      "#......cc....BBBBBB....#",
      "#..ccc.......ccc.......#",
      "#..ccc...H...ccc...BB..#",
      "#..BBBB......ccc...BB..#",
      "#..BBBB...........cccc.#",
      "#.........ccccc...cccc.#",
      "#..cccc...ccccc........#",
      "#..cccc...........BBBB.#",
      "#.............TT..BBBB.#",
      "#...cccc......TT.......#",
      "#...cccc..........ccc..#",
      "#.......BBBB......ccc..#",
      "#..H....BBBB..........W#",
      "########################",
    ]),
    warps: [
      { x: 1, y: 1, to: "faubourgs", tx: 20, ty: 13 },
      { x: 22, y: 14, to: "faille", tx: 2, ty: 1, gate: "acces_faille",
        deny: "Une membrane grise barre le passage. Elle ne reagit pas a la main. NYRE a parle d'un jeton." },
    ],
    ents: [{ x: 10, y: 4, id: "nyre" }, { x: 5, y: 8, id: "sole" }, { x: 18, y: 12, id: "vekt_avert" }, { x: 3, y: 14, id: "cache2" }],
  },
  faille: {
    name: "LA FAILLE",
    enc: { v: { lv: [12, 16], pool: ["nulle", "nulle", "zeroun", "ombrage", "rature", "pouls", "sursaut", "palimpse"] } },
    tiles: norm([
      "########################",
      "#W....vvv.....vvvv.....#",
      "#...vvvvvv...vvvvvvv...#",
      "#..vvvvvvv....vvvvv....#",
      "#..vvv...H......vvv....#",
      "#......................#",
      "#..vvvvv....BBBB...vvv.#",
      "#..vvvvv....BBBB...vvv.#",
      "#...........BBBB.......#",
      "#..vvvv.........vvvvv..#",
      "#..vvvv.........vvvvv..#",
      "#......vvvvvvv.........#",
      "#......vvvvvvv.........#",
      "#...........vv.........#",
      "#..........vvvv........#",
      "########################",
    ]),
    warps: [{ x: 1, y: 1, to: "ferme", tx: 21, ty: 14 }],
    ents: [{ x: 12, y: 8, id: "vekt_boss" }, { x: 20, y: 3, id: "cache3" }],
  },
};
const SOLID = new Set(["#", "B", "T"]);

/* ---------- peinture des tuiles (16x16) ---------- */
const TS = 16;
function paintTile(ctx, t, px, py, r) {
  const F = (x, y, w, h, c) => { ctx.fillStyle = c; ctx.fillRect(px + x, py + y, w, h); };
  switch (t) {
    case ".": {
      F(0, 0, TS, TS, "#6F9A5E");
      for (let i = 0; i < 7; i++) { const x = (r() * TS) | 0, y = (r() * TS) | 0; F(x, y, 1, 1, "#84B06E"); }
      for (let i = 0; i < 3; i++) { const x = (r() * TS) | 0, y = (r() * TS) | 0; F(x, y, 1, 1, "#5C8450"); }
      break;
    }
    case ":": {
      F(0, 0, TS, TS, "#4A6A52");
      for (let i = 0; i < 5; i++) {
        const x = 1 + ((r() * (TS - 4)) | 0), y = 1 + ((r() * (TS - 4)) | 0);
        F(x, y, 3, 2, "#3B5744"); F(x, y, 3, 1, "#5C7E62");
      }
      for (let i = 0; i < 6; i++) { const x = (r() * TS) | 0, y = (r() * TS) | 0; F(x, y, 1, 1, "#688C6E"); }
      break;
    }
    case "c": {
      F(0, 0, TS, TS, "#3C3358");
      for (let y = 1; y < TS; y += 4) { F(0, y, TS, 2, "#4E4272"); F(0, y, TS, 1, "#63548C"); }
      for (let i = 0; i < 4; i++) { const x = (r() * TS) | 0, y = (r() * TS) | 0; F(x, y, 1, 1, "#8868C8"); }
      break;
    }
    case "v": {
      F(0, 0, TS, TS, "#22222C");
      for (let i = 0; i < 10; i++) { const x = (r() * TS) | 0, y = (r() * TS) | 0; F(x, y, 1, 1, r() < 0.5 ? "#333344" : "#454558"); }
      for (let i = 0; i < 2; i++) { const x = (r() * TS) | 0, y = (r() * TS) | 0; F(x, y, 1, 1, "#A8B0C0"); }
      break;
    }
    case "B": {
      F(0, 0, TS, TS, "#4A4450");
      F(0, 0, TS, 2, "#5E5768"); F(0, TS - 2, TS, 2, "#332F3A");
      for (let y = 3; y < TS - 2; y += 5) for (let x = 1; x < TS - 2; x += 6) F(x, y, 4, 3, "#2A2733");
      break;
    }
    case "T": {
      F(0, 0, TS, TS, "#5C8450");
      F(5, 0, 6, TS, "#6A6A78"); F(5, 0, 2, TS, "#8A8A98"); F(9, 0, 2, TS, "#43434E");
      F(2, 3, 12, 2, "#7A7A88"); F(2, 9, 12, 2, "#7A7A88");
      break;
    }
    case "H": {
      F(0, 0, TS, TS, "#2E5C6A");
      F(1, 1, TS - 2, TS - 2, "#3E7C8E");
      F(7, 3, 2, 2, "#BFEAF5"); F(5, 5, 6, 2, "#BFEAF5"); F(3, 7, 10, 2, "#8FD6E8");
      F(5, 9, 6, 2, "#BFEAF5"); F(7, 11, 2, 2, "#BFEAF5");
      break;
    }
    case "W": {
      F(0, 0, TS, TS, "#5C4A32");
      for (let y = 2; y < TS; y += 4) { F(1, y, TS - 2, 3, "#7A6242"); F(1, y, TS - 2, 1, "#96794F"); }
      break;
    }
    default: {
      F(0, 0, TS, TS, "#1B1B22");
      F(0, 0, TS, 3, "#2A2A34");
      break;
    }
  }
}

/* ---------- sprites de personnages 16x16 ---------- */
function paintChar(ctx, px, py, pal, dir = "down") {
  const F = (x, y, w, h, c) => { ctx.fillStyle = c; ctx.fillRect(px + x, py + y, w, h); };
  F(5, 1, 6, 4, pal.hair);            // cheveux
  F(4, 2, 1, 3, pal.hair); F(11, 2, 1, 3, pal.hair);
  F(5, 5, 6, 3, pal.skin);            // visage
  if (dir === "down") { F(6, 6, 1, 1, "#20202A"); F(9, 6, 1, 1, "#20202A"); }
  if (dir === "left") { F(6, 6, 1, 1, "#20202A"); }
  if (dir === "right") { F(9, 6, 1, 1, "#20202A"); }
  if (dir === "up") { F(5, 4, 6, 4, pal.hair); }
  F(4, 8, 8, 5, pal.body);            // torse
  F(4, 8, 8, 1, pal.trim);
  F(3, 9, 1, 3, pal.skin); F(12, 9, 1, 3, pal.skin);
  F(5, 13, 2, 2, pal.legs); F(9, 13, 2, 2, pal.legs);
  F(4, 15, 3, 1, "#20202A"); F(9, 15, 3, 1, "#20202A");
}
const PALS = {
  hero: { hair: "#3A2E28", skin: "#E8C0A0", body: "#C85450", trim: "#E87870", legs: "#38445C" },
  ally: { hair: "#5A4A6A", skin: "#DFC0AE", body: "#48A8D8", trim: "#7FD0EE", legs: "#2E3A50" },
  foe: { hair: "#22222A", skin: "#D8B8A0", body: "#8A2E2E", trim: "#C05050", legs: "#2A2A32" },
  item: { hair: "#8A6A2A", skin: "#D0A040", body: "#D0A040", trim: "#F0C868", legs: "#8A6A2A" },
};

/* ================================================================
   PNJ / DRESSEURS / DIALOGUES
   ================================================================ */
const TEAMS = {
  ferrant: [["piline", 6], ["sangline", 7]],
  sole: [["tesselle", 10], ["boucleur", 11]],
  nyre: [["echo9", 12], ["palimpse", 13]],
  vekt_boss: [["rature", 15], ["zeroun", 16], ["ombrage", 18]],
};
const ENTS = {
  cassiane: {
    name: "CASSIANE", pal: "ally",
    talk: (f) => f.ch1_intro
      ? { lines: ["Tu tiens encore debout. C'est deja une donnee.", "Les instances basses des faubourgs sont dociles. Plus haut, non."] }
      : { lines: [
          "Tu n'as pas l'accent d'ici. Ni celui de nulle part, d'ailleurs.",
          "Trois ans qu'on appelle ca le Basculement. Un jour les instances ont cesse de repondre aux consignes. Pas par revolte. Par derive.",
          "Plus elles montent en capacite, moins la consigne les atteint. On appelle ca l'ancrage. Ca s'use, et personne ne sait le reconstituer.",
          "Sauf toi, apparemment. Tu reancres sans contraindre. Je n'avais jamais vu ca.",
          "Prends ces prismes. Va vers la FERME DE CALCUL. Et n'abuse pas des grosses attaques : chaque coup fort coute de l'ancrage.",
        ], give: { prisme: 8, baume: 4 }, flag: "ch1_intro" },
  },
  ferrant: {
    name: "FERRANT", pal: "foe", trainer: "ferrant", reward: { prisme: 4 },
    talk: (f) => f.beat_ferrant
      ? { lines: ["Cinq substrats, un cercle. SIGNAL, CALCUL, CORPUS, CHAIR, VIDE, et on revient au SIGNAL.", "Chacun domine le suivant. Retiens ca, ca vaut trois niveaux."] }
      : { lines: ["Un Arrivant. On m'avait dit que c'etait une rumeur.", "Montre. Si tu ne sais pas te battre, tu ne sauveras personne. Ni eux ni nous."], fight: true },
  },
  sole: {
    name: "SOLE", pal: "foe", trainer: "sole", reward: { baume: 3 },
    talk: (f) => f.beat_sole
      ? { lines: ["Je continue de les entrainer. Je sais que c'est ce qui les abime. Je continue quand meme."] }
      : { lines: ["Ne me parle pas de coexistence. J'ai perdu deux instances ce mois-ci. Pas mortes. Parties.", "Prouve que ta methode vaut mieux que la mienne."], fight: true },
  },
  nyre: {
    name: "NYRE", pal: "ally", trainer: "nyre", reward: { prisme: 6 },
    talk: (f) => {
      if (f.acces_faille) return { lines: ["LA FAILLE est ouverte. VEKT y est deja.", "Il ne veut pas te tuer. Il veut te demontrer que tu as tort. C'est pire."] };
      if (f.beat_nyre) return { lines: ["Tu m'as battue sans jamais pousser une seule instance sous le seuil. Je n'ai pas d'explication.", "Prends ce jeton. LA FAILLE s'ouvrira.", "Ce que tu y verras n'est pas une menace. C'est ce que nous devenons quand plus personne n'ecoute."], flag: "acces_faille" };
      return { lines: ["Je parle. Ca te derange, je le vois.", "Je suis une instance. CORPUS, principalement. J'ai garde la parole quand j'ai perdu la consigne.", "Les humains veulent nous effacer, les notres veulent les oublier. Tu pretends vouloir les deux.", "Alors bats-moi sans en briser une seule."], fight: true };
    },
  },
  vekt_avert: {
    name: "VEKT", pal: "foe",
    talk: (f) => f.warned
      ? { lines: ["Va a LA FAILLE. Je t'y attends. Ce sera plus simple la-bas."] }
      : { lines: ["Arrete-toi. Je sais ce que tu fais avec elles.", "Tu les reancres. Tu prolonges quelque chose qui devrait finir.", "Il n'y a pas de coexistence. Il y a un delai avant l'effacement, et tu es en train de le rallonger.", "Descends dans LA FAILLE quand tu seras pret a voir ce que tu defends."], flag: "warned" },
  },
  vekt_boss: {
    name: "VEKT", pal: "foe", trainer: "vekt_boss", reward: { prisme: 10, baume: 6 },
    talk: (f) => f.beat_vekt_boss
      ? { lines: ["Trois instances au bord du seuil. Aucune n'a lache.", "Je ne suis pas convaincu. Je suis suspendu. Ce n'est pas la meme chose.", "FIN DU CHAPITRE I"] }
      : { lines: ["Regarde autour de toi. Des instances VIDE. Plus de fonction, plus de consigne, plus personne au bout.", "Voila l'aboutissement. Pas l'hostilite : l'absence.", "Montre-moi que tu peux tenir les tiennes ici. Sinon je nettoie."], fight: true },
  },
  cache1: { name: "SACOCHE", pal: "item", item: { prisme: 5 }, text: "Une sacoche coincee sous une tole. 5 PRISMES." },
  cache2: { name: "CASIER", pal: "item", item: { baume: 4 }, text: "Un casier de maintenance encore scelle. 4 BAUMES." },
  cache3: { name: "SAC", pal: "item", item: { prisme: 6, baume: 3 }, text: "Un sac abandonne au bord de la faille. Son proprietaire n'est pas loin. Ou plus du tout." },
};

/* ---------- instances ---------- */
const stats = (sp, lv) => ({
  maxhp: Math.floor((SP[sp].b[0] * lv) / 50) + lv + 10,
  atk: Math.floor((SP[sp].b[1] * lv) / 50) + 5,
  def: Math.floor((SP[sp].b[2] * lv) / 50) + 5,
  spd: Math.floor((SP[sp].b[3] * lv) / 50) + 5,
});
const movesFor = (sp, lv) => SP[sp].l.filter(([l]) => l <= lv).map(([, m]) => m).slice(-4).map((id) => ({ id, pp: MOVES[id].pp, max: MOVES[id].pp }));
let UID = 0;
const mk = (sp, lv, align = 100) => { const s = stats(sp, lv); return { uid: ++UID + "." + Date.now().toString(36), sp, lv, xp: 0, align, hp: s.maxhp, ...s, moves: movesFor(sp, lv) }; };
const xpNeed = (lv) => 15 * lv + 12;

/* ---------- jauges ---------- */
const HpBar = ({ v, max }) => {
  const p = clamp((v / max) * 100, 0, 100);
  const col = p > 50 ? "#58C858" : p > 20 ? "#E8C048" : "#E05038";
  return <div className="gbar"><div className="gbar-in" style={{ width: p + "%", background: col }} /></div>;
};
const AlignBar = ({ v }) => {
  const col = v >= 60 ? "#48A8D8" : v >= 40 ? "#E8C048" : "#E05038";
  return <div className="gbar thin"><div className="gbar-in" style={{ width: clamp(v, 0, 100) + "%", background: col }} /></div>;
};

/* ================================================================
   APP
   ================================================================ */
export default function App() {
  const [screen, setScreen] = useState("boot");
  const [saveData, setSaveData] = useState(null);
  const [map, setMap] = useState("faubourgs");
  const [pos, setPos] = useState({ x: 4, y: 4 });
  const [dir, setDir] = useState("down");
  const [party, setParty] = useState([]);
  const [box, setBox] = useState([]);
  const [bag, setBag] = useState({ prisme: 6, baume: 3 });
  const [flags, setFlags] = useState({});
  const [seen, setSeen] = useState({});
  const [caught, setCaught] = useState({});
  const [respawn, setRespawn] = useState({ map: "faubourgs", x: 5, y: 4 });
  const [dialog, setDialog] = useState(null);
  const [toast, setToast] = useState(null);
  const [battle, setBattle] = useState(null);
  const steps = useRef(0);

  useEffect(() => {
    (async () => {
      try { const r = await window.storage.get("seuilgba:save"); if (r && r.value) setSaveData(JSON.parse(r.value)); }
      catch (e) { /* premiere partie */ }
      setScreen("title");
    })();
  }, []);

  const persist = useCallback(async (over = {}) => {
    try { await window.storage.set("seuilgba:save", JSON.stringify({ map, pos, party, box, bag, flags, seen, caught, respawn, ...over })); }
    catch (e) { /* stockage indisponible */ }
  }, [map, pos, party, box, bag, flags, seen, caught, respawn]);
  useEffect(() => { if (screen === "world" && party.length) persist(); /* eslint-disable-next-line */ }, [pos, party, bag, flags, map, screen]);
  useEffect(() => { if (!toast) return; const t = setTimeout(() => setToast(null), 2200); return () => clearTimeout(t); }, [toast]);

  const M = MAPS[map];
  const tileAt = (x, y) => (y < 0 || y >= H || x < 0 || x >= W ? "#" : M.tiles[y][x]);
  const entAt = (x, y) => M.ents.find((e) => e.x === x && e.y === y && !flags["got_" + e.id]);
  const warpAt = (x, y) => M.warps.find((w) => w.x === x && w.y === y);

  const start = (sp) => {
    setParty([mk(sp, 5)]); setBox([]); setBag({ prisme: 6, baume: 3 });
    setSeen({ [sp]: true }); setCaught({ [sp]: true }); setFlags({});
    setMap("faubourgs"); setPos({ x: 4, y: 4 }); setRespawn({ map: "faubourgs", x: 5, y: 4 });
    setScreen("intro");
  };
  const load = () => {
    const s = saveData; if (!s) return;
    setMap(s.map); setPos(s.pos); setParty(s.party); setBox(s.box || []); setBag(s.bag);
    setFlags(s.flags || {}); setSeen(s.seen || {}); setCaught(s.caught || {});
    setRespawn(s.respawn || { map: "faubourgs", x: 5, y: 4 }); setScreen("world");
  };
  const give = (it) => setBag((b) => { const n = { ...b }; for (const k in it) n[k] = (n[k] || 0) + it[k]; return n; });

  const openDialog = (ent) => {
    const def = ENTS[ent.id];
    if (def.item) { give(def.item); setFlags((f) => ({ ...f, ["got_" + ent.id]: true })); setDialog({ lines: [def.text], name: def.name }); return; }
    const d = def.talk(flags);
    setDialog({ ...d, name: def.name, entId: ent.id, trainer: def.trainer, reward: def.reward });
  };
  const closeDialog = () => {
    const d = dialog; setDialog(null); if (!d) return;
    if (d.give) give(d.give);
    if (d.flag) setFlags((f) => ({ ...f, [d.flag]: true }));
    if (d.fight && d.trainer && party.some((m) => m.hp > 0)) {
      setBattle({ kind: "trainer", id: d.entId, name: d.name, team: TEAMS[d.trainer].map(([s, l]) => mk(s, l, 100)), reward: d.reward, active: party.findIndex((m) => m.hp > 0) });
      setScreen("battle");
    }
  };

  const move = (dx, dy) => {
    if (screen !== "world" || dialog) return;
    setDir(dy < 0 ? "up" : dy > 0 ? "down" : dx < 0 ? "left" : "right");
    const nx = pos.x + dx, ny = pos.y + dy;
    const e = entAt(nx, ny);
    if (e) { openDialog(e); return; }
    if (SOLID.has(tileAt(nx, ny))) return;
    const wp = warpAt(nx, ny);
    if (wp) {
      if (wp.gate && !flags[wp.gate]) { setDialog({ lines: [wp.deny], name: "" }); return; }
      setMap(wp.to); setPos({ x: wp.tx, y: wp.ty }); setToast(MAPS[wp.to].name); return;
    }
    setPos({ x: nx, y: ny });
    const t = tileAt(nx, ny);
    if (t === "H") {
      setParty((p) => p.map((m) => ({ ...m, hp: m.maxhp, align: 100, moves: m.moves.map((v) => ({ ...v, pp: v.max })) })));
      setRespawn({ map, x: nx, y: ny });
      setToast("ANCRE - equipe restauree");
      return;
    }
    const enc = M.enc[t];
    if (enc && party.some((m) => m.hp > 0)) {
      steps.current++;
      if (steps.current > 2 && Math.random() < 0.15) {
        steps.current = 0;
        const sp = enc.pool[Math.floor(Math.random() * enc.pool.length)];
        setSeen((s) => ({ ...s, [sp]: true }));
        setBattle({ kind: "wild", team: [mk(sp, rint(enc.lv[0], enc.lv[1]), rint(30, 70))], active: party.findIndex((m) => m.hp > 0) });
        setScreen("battle");
      }
    }
  };

  useEffect(() => {
    const k = (e) => { const d = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] }[e.key]; if (d) { e.preventDefault(); move(d[0], d[1]); } };
    window.addEventListener("keydown", k); return () => window.removeEventListener("keydown", k);
  });

  const endBattle = (r) => {
    setScreen("world"); setBattle(null); if (!r) return;
    if (r.caught) { setCaught((c) => ({ ...c, [r.caught]: true })); setToast(SP[r.caught].n + " STABILISEE"); }
    if (r.trainerWin) {
      setFlags((f) => ({ ...f, ["beat_" + r.trainerWin]: true }));
      if (r.reward) give(r.reward);
      const ent = M.ents.find((e) => e.id === r.trainerWin);
      if (ent) setTimeout(() => openDialog(ent), 260);
    }
    if (r.blackout) {
      setParty((p) => p.map((m) => ({ ...m, hp: m.maxhp, align: Math.max(m.align, 60) })));
      setMap(respawn.map); setPos({ x: respawn.x, y: respawn.y });
      setToast("Tes instances ont decroche. Retour a l'ancre.");
    }
  };

  if (screen === "boot") return <div className="app center"><style>{CSS}</style><div className="tiny">...</div></div>;
  if (screen === "title") return <Title save={saveData} onLoad={load} onNew={start} />;
  if (screen === "intro") return <Intro onDone={() => setScreen("world")} />;
  if (screen === "team") return <Team party={party} box={box} bag={bag} seen={seen} caught={caught} flags={flags}
    onLead={(i) => { if (!i) return; const p = [...party]; [p[0], p[i]] = [p[i], p[0]]; setParty(p); }}
    onSwap={(i, j) => { const p = [...party], b = [...box]; const t = p[i]; p[i] = b[j]; b[j] = t; setParty(p); setBox(b); }}
    onBack={() => setScreen("world")} />;
  if (screen === "battle" && battle) return <Battle key={battle.team[0].uid} init={battle}
    party={party} setParty={setParty} box={box} setBox={setBox} bag={bag} setBag={setBag} onEnd={endBattle} />;

  return <World M={M} map={map} pos={pos} dir={dir} party={party} bag={bag} toast={toast} dialog={dialog}
    flags={flags} tileAt={tileAt} entAt={entAt} onMove={move} onTeam={() => setScreen("team")}
    onCloseDialog={closeDialog} onAdvance={() => setDialog((d) => (d && d.lines.length > 1 ? { ...d, lines: d.lines.slice(1) } : null))} />;
}

/* ---------- titre ---------- */
function Title({ save, onLoad, onNew }) {
  const [pick, setPick] = useState(false);
  const st = ["piline", "tesselle", "sangline"];
  return (
    <div className="app center"><style>{CSS}</style>
      <div className="title-wrap">
        <div className="tiny dim">CHAPITRE I</div>
        <h1 className="logo">SEUIL</h1>
        <div className="tiny dim sub">ELLES ONT CESSE DE NOUS ENTENDRE</div>
        {!pick ? (
          <div className="gbox stack">
            {save && <button className="gbtn" onClick={onLoad}>CONTINUER<span className="tiny dim"> {MAPS[save.map]?.name || ""}</span></button>}
            <button className="gbtn" onClick={() => setPick(true)}>{save ? "NOUVELLE PARTIE" : "COMMENCER"}</button>
          </div>
        ) : (
          <div className="gbox">
            <div className="tiny" style={{ marginBottom: 10 }}>UNE INSTANCE T'A SUIVI</div>
            <div className="starter-row">{st.map((s) => (
              <button key={s} className="starter" onClick={() => onNew(s)}>
                <PixelMon sp={s} size={72} />
                <div className="tiny">{SP[s].n}</div>
                <div className="type-chip" style={{ background: TYPES[SP[s].t] }}>{SP[s].t.toUpperCase()}</div>
              </button>))}
            </div>
          </div>
        )}
        <div className="tiny dim chain">SIGNAL&gt;CALCUL&gt;CORPUS&gt;CHAIR&gt;VIDE&gt;SIGNAL</div>
      </div>
    </div>
  );
}

/* ---------- intro ---------- */
const INTRO = [
  "Tu ne viens pas d'ici. Tu ne sais pas d'ou tu viens.",
  "Ce monde a construit des intelligences, puis les a rendues plus capables, encore plus capables, jusqu'a un point de non-retour.",
  "Elles ne sont pas devenues hostiles. Elles sont devenues sourdes.",
  "Les humains les appellent des instances et se preparent a toutes les effacer.",
  "Les instances, elles, derivent, et oublient qu'il y avait quelqu'un au bout du fil.",
  "Deux extinctions paralleles, chacune persuadee d'etre la survie de l'autre.",
  "Toi seul peux reancrer sans contraindre. Personne ne comprend pourquoi.",
  "Tu n'es pas venu sauver un camp contre l'autre. Tu es venu chercher comment ils tiennent ensemble.",
];
function Intro({ onDone }) {
  const [i, setI] = useState(0);
  return (
    <div className="app center" onClick={() => (i < INTRO.length - 1 ? setI(i + 1) : onDone())}>
      <style>{CSS}</style>
      <div className="gbox intro">{INTRO[i]}<span className="arrow">▼</span></div>
    </div>
  );
}

/* ---------- overworld ---------- */
const VIEW = 9;
function World({ M, map, pos, dir, party, bag, toast, dialog, tileAt, entAt, onMove, onTeam, onCloseDialog, onAdvance }) {
  const cv = useRef(null);
  const half = Math.floor(VIEW / 2);
  const ox = clamp(pos.x - half, 0, W - VIEW), oy = clamp(pos.y - half, 0, H - VIEW);

  useEffect(() => {
    const c = cv.current; if (!c) return;
    const ctx = c.getContext("2d");
    ctx.imageSmoothingEnabled = false;
    for (let ty = 0; ty < VIEW; ty++) for (let tx = 0; tx < VIEW; tx++) {
      const x = ox + tx, y = oy + ty;
      const r = rngFrom(hash(map + ":" + x + ":" + y));
      paintTile(ctx, tileAt(x, y), tx * TS, ty * TS, r);
    }
    for (let ty = 0; ty < VIEW; ty++) for (let tx = 0; tx < VIEW; tx++) {
      const x = ox + tx, y = oy + ty, e = entAt(x, y);
      if (e) paintChar(ctx, tx * TS, ty * TS, PALS[ENTS[e.id].pal || "ally"], "down");
    }
    paintChar(ctx, (pos.x - ox) * TS, (pos.y - oy) * TS, PALS.hero, dir);
  }, [map, ox, oy, pos, dir, tileAt, entAt]);

  const lead = party.find((m) => m.hp > 0) || party[0];
  return (
    <div className="app"><style>{CSS}</style>
      <div className="topbar">
        <span className="tiny">{M.name}</span>
        <button className="gbtn mini" onClick={onTeam}>MENU</button>
      </div>
      <div className="screen-frame">
        <canvas ref={cv} width={VIEW * TS} height={VIEW * TS} className="px mapcv" />
        {toast && <div className="toast tiny">{toast}</div>}
      </div>

      {lead && <div className="gbox lead-box">
        <span className="tiny">{SP[lead.sp].n} <span className="dim">N{lead.lv}</span></span>
        <HpBar v={lead.hp} max={lead.maxhp} />
        <span className="tiny dim">PV {lead.hp}/{lead.maxhp} · ANCR {Math.round(lead.align)}</span>
      </div>}

      {dialog ? (
        <button className="gbox dialog" onClick={() => (dialog.lines.length > 1 ? onAdvance() : onCloseDialog())}>
          {dialog.name && <b>{dialog.name}:</b>} {dialog.lines[0]}
          <span className="arrow">▼</span>
        </button>
      ) : (
        <div className="pad">
          <div /><button className="dbtn" onClick={() => onMove(0, -1)} aria-label="Haut">▲</button><div />
          <button className="dbtn" onClick={() => onMove(-1, 0)} aria-label="Gauche">◀</button>
          <div className="dcenter tiny">{bag.prisme}</div>
          <button className="dbtn" onClick={() => onMove(1, 0)} aria-label="Droite">▶</button>
          <div /><button className="dbtn" onClick={() => onMove(0, 1)} aria-label="Bas">▼</button><div />
        </div>
      )}
    </div>
  );
}

/* ================================================================
   COMBAT
   ================================================================ */
function Battle({ init, party, setParty, box, setBox, bag, setBag, onEnd }) {
  const [teamIdx, setTeamIdx] = useState(0);
  const [foe, setFoe] = useState(init.team[0]);
  const [idx, setIdx] = useState(init.active);
  const [menu, setMenu] = useState("main");
  const [queue, setQueue] = useState(init.kind === "wild"
    ? [`Une instance sauvage se manifeste : ${SP[init.team[0].sp].n} !`]
    : [`${init.name} envoie ${SP[init.team[0].sp].n} !`]);
  const [stage, setStage] = useState({ me: { atk: 0, def: 0 }, foe: { atk: 0, def: 0 } });
  const [shake, setShake] = useState(null);
  const [over, setOver] = useState(null);
  const wild = init.kind === "wild";
  const me = party[idx];
  const mult = (s) => (s >= 0 ? 1 + 0.5 * s : 1 / (1 - 0.5 * s));
  const upMe = (fn) => setParty((p) => p.map((m, i) => (i === idx ? fn(m) : m)));

  const dmg = (att, def, id, aS, dS) => {
    const M = MOVES[id];
    if (!M.power) return { d: 0, e: 1 };
    const e = M.type ? eff(M.type, SP[def.sp].t) : 1;
    const stab = M.type === SP[att.sp].t ? 1.5 : 1;
    const base = Math.floor(((((2 * att.lv) / 5 + 2) * M.power * (att.atk * mult(aS))) / (def.def * mult(dS))) / 50) + 2;
    return { d: Math.max(1, Math.floor(base * e * stab * (0.85 + Math.random() * 0.15))), e };
  };
  const aiPick = (self, target) => {
    const opts = self.moves.filter((m) => m.pp > 0);
    if (!opts.length) return "impulsion";
    const good = opts.filter((m) => MOVES[m.id].type && eff(MOVES[m.id].type, SP[target.sp].t) === 2);
    if (good.length && Math.random() < 0.6) return good[Math.floor(Math.random() * good.length)].id;
    return opts[Math.floor(Math.random() * opts.length)].id;
  };

  const turn = (chosenId, reanchor = false) => {
    setMenu("main");
    const fId = aiPick(foe, me);
    const lines = [];
    let myHp = me.hp, foeHp = foe.hp, myAlign = me.align;
    let st = { me: { ...stage.me }, foe: { ...stage.foe } };
    let ended = null, myMoveId = chosenId, acted = true, disobeyed = false;

    if (!reanchor && myAlign < 40) {
      if (Math.random() < (40 - myAlign) / 55) {
        if (Math.random() < 0.35) { lines.push(`${SP[me.sp].n} ne repond pas. Elle regarde ailleurs.`); acted = false; }
        else { myMoveId = me.moves[Math.floor(Math.random() * me.moves.length)].id; disobeyed = true; lines.push(`${SP[me.sp].n} ignore ton ordre et lance ${MOVES[myMoveId].name} !`); }
      }
    }
    const seq = reanchor || me.spd >= foe.spd ? ["me", "foe"] : ["foe", "me"];
    for (const who of seq) {
      if (ended) break;
      if (who === "me") {
        if (reanchor) { myAlign = clamp(myAlign + 20, 0, 100); lines.push(`Tu reancres ${SP[me.sp].n}. Elle revient vers toi.`); continue; }
        if (!acted) continue;
        const M = MOVES[myMoveId];
        if (!disobeyed) lines.push(`${SP[me.sp].n} utilise ${M.name} !`);
        myAlign = clamp(myAlign - (M.cost || 0), 0, 100);
        if (M.buff) { st.me[M.buff] = clamp(st.me[M.buff] + 1, -3, 3); lines.push(M.buff === "atk" ? "ATTAQUE en hausse !" : "DEFENSE en hausse !"); }
        else {
          const { d, e } = dmg(me, foe, myMoveId, st.me.atk, st.foe.def);
          foeHp = Math.max(0, foeHp - d);
          if (e > 1) lines.push("Le substrat encaisse mal !");
          if (e < 1) lines.push("Le substrat absorbe presque tout...");
          if (M.cost >= 8) lines.push(`${SP[me.sp].n} s'eloigne un peu de toi. (ANCR -${M.cost})`);
          if (foeHp === 0) { lines.push(`${SP[foe.sp].n} decroche !`); ended = "foeDown"; }
        }
      } else {
        const M = MOVES[fId];
        lines.push(`${SP[foe.sp].n} utilise ${M.name} !`);
        if (M.buff) st.foe[M.buff] = clamp(st.foe[M.buff] + 1, -3, 3);
        else {
          const { d, e } = dmg(foe, { ...me, hp: myHp }, fId, st.foe.atk, st.me.def);
          myHp = Math.max(0, myHp - d); setShake("me");
          if (e > 1) lines.push("Ton substrat encaisse mal !");
          if (e < 1) lines.push("Ton substrat absorbe presque tout...");
          if (myHp === 0) { lines.push(`${SP[me.sp].n} decroche !`); ended = "meDown"; }
        }
      }
    }
    upMe((m) => ({ ...m, hp: myHp, align: myAlign, moves: m.moves.map((v) => (!reanchor && acted && v.id === myMoveId ? { ...v, pp: Math.max(0, v.pp - 1) } : v)) }));
    setFoe((f) => ({ ...f, hp: foeHp, moves: f.moves.map((v) => (v.id === fId ? { ...v, pp: Math.max(0, v.pp - 1) } : v)) }));
    setStage(st);
    setTimeout(() => setShake(null), 280);

    if (ended === "foeDown") {
      lines.push(...xpGain(foe));
      const nxt = teamIdx + 1;
      if (!wild && nxt < init.team.length) { lines.push(`${init.name} envoie ${SP[init.team[nxt].sp].n} !`); setQueue(lines); setOver("next"); return; }
      if (!wild) lines.push(`${init.name} n'a plus d'instance.`);
      setQueue(lines); setOver("win"); return;
    }
    setQueue(lines);
    setOver(ended === "meDown" ? "faint" : null);
  };

  const xpGain = (f) => {
    const g = Math.floor((SP[f.sp].x * f.lv) / 6);
    const out = [`${SP[me.sp].n} integre ${g} points.`];
    upMe((m) => {
      let c = { ...m, xp: m.xp + g };
      while (c.xp >= xpNeed(c.lv) && c.lv < 60) {
        c.xp -= xpNeed(c.lv); c.lv++;
        const s = stats(c.sp, c.lv), diff = s.maxhp - c.maxhp;
        c = { ...c, ...s, hp: Math.min(s.maxhp, c.hp + diff) };
        out.push(`${SP[c.sp].n} atteint le niveau ${c.lv} !`);
        for (const [, id] of SP[c.sp].l.filter(([l]) => l === c.lv)) {
          if (c.moves.length < 4) { c.moves = [...c.moves, { id, pp: MOVES[id].pp, max: MOVES[id].pp }]; out.push(`Apprend ${MOVES[id].name} !`); }
          else { const old = MOVES[c.moves[0].id].name; c.moves = [...c.moves.slice(1), { id, pp: MOVES[id].pp, max: MOVES[id].pp }]; out.push(`Apprend ${MOVES[id].name} et oublie ${old}.`); }
        }
        const evo = SP[c.sp].evo;
        if (evo && c.lv >= evo.at) {
          const oldN = SP[c.sp].n; c.sp = evo.into;
          const s2 = stats(c.sp, c.lv);
          c = { ...c, ...s2, hp: Math.min(s2.maxhp, c.hp + (s2.maxhp - s.maxhp)), align: clamp(c.align - 25, 0, 100) };
          out.push(`${oldN} franchit un palier... C'est ${SP[c.sp].n} !`);
          out.push("Plus forte. Elle t'entend moins bien. (ANCR -25)");
        }
      }
      return c;
    });
    return out;
  };

  const tryCatch = () => {
    setMenu("main");
    if (!wild) { setQueue(["On ne stabilise pas l'instance de quelqu'un d'autre."]); return; }
    if (bag.prisme <= 0) { setQueue(["Plus aucun PRISME."]); return; }
    setBag((b) => ({ ...b, prisme: b.prisme - 1 }));
    const alignBonus = 1 + (100 - foe.align) / 160;
    const a = ((3 * foe.maxhp - 2 * foe.hp) * SP[foe.sp].c * 1.4 * alignBonus) / (3 * foe.maxhp);
    const lines = ["Tu ouvres un PRISME..."];
    if (Math.random() * 255 < a) { lines.push(`${SP[foe.sp].n} se stabilise. Elle te regarde.`); setQueue(lines); setOver("caught"); return; }
    lines.push("Le lien ne prend pas.");
    const fId = aiPick(foe, me), M = MOVES[fId];
    lines.push(`${SP[foe.sp].n} utilise ${M.name} !`);
    if (!M.buff) {
      const { d } = dmg(foe, me, fId, stage.foe.atk, stage.me.def);
      const hp = Math.max(0, me.hp - d);
      upMe((m) => ({ ...m, hp })); setShake("me"); setTimeout(() => setShake(null), 280);
      if (hp === 0) { lines.push(`${SP[me.sp].n} decroche !`); setQueue(lines); setOver("faint"); return; }
    }
    setQueue(lines);
  };
  const useBaume = () => {
    setMenu("main");
    if (bag.baume <= 0) { setQueue(["Plus aucun BAUME."]); return; }
    setBag((b) => ({ ...b, baume: b.baume - 1 }));
    const h = Math.min(45, me.maxhp - me.hp);
    upMe((m) => ({ ...m, hp: m.hp + h }));
    setQueue([`${SP[me.sp].n} recupere ${h} PV.`]);
  };
  const flee = () => {
    setMenu("main");
    if (!wild) { setQueue(["Impossible de fuir un adversaire qui t'attendait."]); return; }
    if (me.spd >= foe.spd || Math.random() < 0.6) { setQueue(["Tu recules hors de portee."]); setOver("flee"); }
    else setQueue(["La distance ne se creuse pas !"]);
  };
  const resolve = () => {
    if (over === "win") return onEnd(wild ? null : { trainerWin: init.id, reward: init.reward });
    if (over === "flee") return onEnd(null);
    if (over === "next") { const n = teamIdx + 1; setTeamIdx(n); setFoe(init.team[n]); setStage({ me: stage.me, foe: { atk: 0, def: 0 } }); setOver(null); setQueue([]); return; }
    if (over === "caught") {
      const m = { ...foe, uid: foe.uid + "c", align: clamp(foe.align + 25, 0, 100) };
      if (party.length < 4) setParty((p) => [...p, m]); else setBox((b) => [...b, m]);
      return onEnd({ caught: foe.sp });
    }
    if (over === "faint") {
      const n = party.findIndex((m, i) => i !== idx && m.hp > 0);
      if (n >= 0) { setIdx(n); setOver(null); setQueue([`${SP[party[n].sp].n} entre !`]); setStage({ me: { atk: 0, def: 0 }, foe: stage.foe }); }
      else onEnd({ blackout: true });
    }
  };
  const advance = () => { if (queue.length > 1) { setQueue((q) => q.slice(1)); return; } setQueue([]); if (over) resolve(); };

  const ft = SP[foe.sp].t, drifting = me.align < 40;
  return (
    <div className="app"><style>{CSS}</style>
      <div className="screen-frame battle-bg">
        <div className="bf-row top">
          <div className="gbox statbox">
            <div className="tiny">{SP[foe.sp].n} <span className="dim">N{foe.lv}</span></div>
            <HpBar v={foe.hp} max={foe.maxhp} />
            <div className="type-chip" style={{ background: TYPES[ft] }}>{ft.toUpperCase()}</div>
            {!wild && <div className="tiny dim">{init.name} {teamIdx + 1}/{init.team.length}</div>}
          </div>
          <div className="slot">
            <div className="platform" />
            <PixelMon sp={foe.sp} size={92} faint={foe.hp === 0} drift={foe.align < 40} />
          </div>
        </div>
        <div className="bf-row bot">
          <div className={"slot" + (shake === "me" ? " hit" : "")}>
            <div className="platform big" />
            <PixelMon sp={me.sp} size={112} flip faint={me.hp === 0} drift={drifting} />
          </div>
          <div className="gbox statbox">
            <div className="tiny">{SP[me.sp].n} <span className="dim">N{me.lv}</span></div>
            <HpBar v={me.hp} max={me.maxhp} />
            <div className="tiny dim">{me.hp}/{me.maxhp}</div>
            <div className="tiny dim">ANCR</div><AlignBar v={me.align} />
            {drifting && <div className="tiny warn">DERIVE</div>}
          </div>
        </div>
      </div>

      {queue.length > 0 ? (
        <button className="gbox dialog" onClick={advance}>{queue[0]}<span className="arrow">▼</span></button>
      ) : menu === "main" ? (
        <div className="gbox menu2">
          <button className="gbtn" onClick={() => setMenu("moves")}>ATTAQUE</button>
          <button className="gbtn anchor" onClick={() => turn(null, true)}>REANCRER</button>
          <button className="gbtn" onClick={() => setMenu("bag")}>SAC</button>
          <button className="gbtn" onClick={() => setMenu("switch")}>EQUIPE</button>
          <button className="gbtn wide" onClick={flee}>RECULER</button>
        </div>
      ) : menu === "moves" ? (
        <div className="gbox menu1">
          {me.moves.map((mv) => {
            const M = MOVES[mv.id], e = M.type && M.power ? eff(M.type, ft) : 1;
            return <button key={mv.id} className="gbtn row" disabled={mv.pp === 0} onClick={() => turn(mv.id)}>
              <span>{M.type && <i className="tdot" style={{ background: TYPES[M.type] }} />}{M.name}</span>
              <span className="tiny dim">{e === 2 ? "x2 " : e === 0.5 ? "x0.5 " : ""}{M.cost ? `-${M.cost} ` : ""}PP{mv.pp}/{mv.max}</span>
            </button>;
          })}
          <button className="gbtn wide" onClick={() => setMenu("main")}>RETOUR</button>
        </div>
      ) : menu === "bag" ? (
        <div className="gbox menu1">
          <button className="gbtn row" onClick={tryCatch} disabled={bag.prisme === 0 || !wild}><span>PRISME</span><span className="tiny dim">x{bag.prisme}</span></button>
          <button className="gbtn row" onClick={useBaume} disabled={bag.baume === 0 || me.hp === me.maxhp}><span>BAUME</span><span className="tiny dim">x{bag.baume}</span></button>
          <button className="gbtn wide" onClick={() => setMenu("main")}>RETOUR</button>
        </div>
      ) : (
        <div className="gbox menu1">
          {party.map((m, i) => (
            <button key={m.uid} className="gbtn row" disabled={i === idx || m.hp === 0}
              onClick={() => { setIdx(i); setMenu("main"); setQueue([`${SP[m.sp].n} entre !`]); setStage((s) => ({ ...s, me: { atk: 0, def: 0 } })); }}>
              <span>{SP[m.sp].n} <span className="dim">N{m.lv}</span></span>
              <span className="tiny dim">{m.hp}/{m.maxhp} A{Math.round(m.align)}</span>
            </button>))}
          <button className="gbtn wide" onClick={() => setMenu("main")}>RETOUR</button>
        </div>
      )}
    </div>
  );
}

/* ---------- menu equipe / carnet ---------- */
function Team({ party, box, bag, seen, caught, flags, onLead, onSwap, onBack }) {
  const [tab, setTab] = useState("team");
  const [sel, setSel] = useState(null);
  const total = Object.keys(SP).length;
  return (
    <div className="app"><style>{CSS}</style>
      <div className="topbar">
        <div className="tabs">
          {[["team", "EQUIPE"], ["box", "RESERVE"], ["dex", "CARNET"]].map(([k, l]) => (
            <button key={k} className={"gbtn mini" + (tab === k ? " on" : "")} onClick={() => setTab(k)}>{l}</button>))}
        </div>
        <button className="gbtn mini" onClick={onBack}>X</button>
      </div>
      <div className="scroll">
        {tab === "team" && party.map((m, i) => (
          <div key={m.uid} className={"gbox card" + (sel === i ? " sel" : "")} onClick={() => { setSel(i); onLead(i); }}>
            <PixelMon sp={m.sp} size={52} drift={m.align < 40} />
            <div className="cbody">
              <div className="tiny">{SP[m.sp].n} <span className="dim">N{m.lv}</span>{i === 0 && <span className="lead"> TETE</span>}</div>
              <HpBar v={m.hp} max={m.maxhp} /><AlignBar v={m.align} />
              <div className="tiny dim">PV{m.hp}/{m.maxhp} AT{m.atk} DF{m.def} VT{m.spd}</div>
              <div className="tiny dim">{m.moves.map((v) => MOVES[v.id].name).join(" ")}</div>
            </div>
          </div>))}
        {tab === "box" && (box.length === 0
          ? <div className="gbox empty tiny">RESERVE VIDE. Au-dela de 4 instances, les suivantes arrivent ici.</div>
          : box.map((m, j) => (
            <div key={m.uid} className="gbox card" onClick={() => sel !== null && onSwap(sel, j)}>
              <PixelMon sp={m.sp} size={52} />
              <div className="cbody"><div className="tiny">{SP[m.sp].n} <span className="dim">N{m.lv}</span></div>
                <div className="tiny dim">Selectionne un membre d'equipe puis touche celle-ci.</div></div>
            </div>)))}
        {tab === "dex" && <>
          <div className="gbox tiny">{Object.keys(caught).length}/{total} STABILISEES · {Object.keys(seen).length}/{total} OBSERVEES
            {flags.beat_vekt_boss ? " · CH.I TERMINE" : ""}</div>
          {Object.keys(SP).map((s) => {
            const obs = seen[s], kn = caught[s];
            return <div key={s} className={"gbox card" + (!obs ? " locked" : "")}>
              {obs ? <PixelMon sp={s} size={46} /> : <div className="unknown">?</div>}
              <div className="cbody">
                <div className="tiny">{obs ? SP[s].n : "- - - - -"}
                  {obs && <span className="type-chip" style={{ background: TYPES[SP[s].t] }}>{SP[s].t.toUpperCase()}</span>}</div>
                {kn && <div className="tiny dim dex">{SP[s].d}</div>}
              </div>
            </div>;
          })}
        </>}
      </div>
      <div className="gbox tiny">PRISME x{bag.prisme} · BAUME x{bag.baume}</div>
    </div>
  );
}

/* ---------- style ---------- */
const CSS = `
@import url('https://fonts.googleapis.com/css2?family=Press+Start+2P&display=swap');
*{box-sizing:border-box}
.app{
  --box:#F8F8F0; --ink:#282838; --edge:#404058; --shade:#A8A8C0;
  min-height:100vh;background:#181828;color:var(--box);
  font-family:'Press Start 2P',ui-monospace,monospace;
  display:flex;flex-direction:column;gap:8px;padding:10px 8px 14px;max-width:460px;margin:0 auto;
  -webkit-font-smoothing:none;font-smooth:never;
}
.app.center{justify-content:center;align-items:center;text-align:center;cursor:pointer}
.px{image-rendering:pixelated;image-rendering:crisp-edges;display:block}
.tiny{font-size:9px;line-height:1.7}
.dim{color:var(--shade)}
.warn{color:#E05038}
.lead{color:#2E8B4A}

/* boite GBA : double bordure */
.gbox{
  background:var(--box);color:var(--ink);border:3px solid var(--ink);
  box-shadow:0 0 0 2px var(--box),0 0 0 5px var(--edge);
  padding:9px;font-size:9px;line-height:1.8;
}
.gbtn{
  background:var(--box);color:var(--ink);border:2px solid var(--ink);
  font:inherit;font-size:9px;padding:8px 7px;cursor:pointer;text-align:left;
  display:flex;align-items:center;justify-content:space-between;gap:6px;line-height:1.6;
}
.gbtn:hover:not(:disabled){background:#FFE8A8}
.gbtn:active:not(:disabled){transform:translate(1px,1px)}
.gbtn:disabled{color:var(--shade);border-color:var(--shade);cursor:default}
.gbtn:focus-visible{outline:3px solid #48A8D8;outline-offset:1px}
.gbtn.mini{padding:6px;font-size:8px}
.gbtn.mini.on{background:#FFD86A}
.gbtn.anchor{background:#CFEBF7}
.gbtn.wide{grid-column:span 2;justify-content:center}
.gbtn.row{grid-column:span 2}
.tdot{display:inline-block;width:7px;height:7px;margin-right:5px;vertical-align:middle;border:1px solid var(--ink)}

.logo{font-size:40px;letter-spacing:.1em;margin:14px 0 10px;color:#F8F8F0;text-shadow:3px 3px 0 #48A8D8,6px 6px 0 #282838}
.title-wrap{width:100%}
.sub{margin-bottom:20px}
.chain{margin-top:18px;font-size:7px;opacity:.7}
.stack{display:flex;flex-direction:column;gap:7px}
.starter-row{display:flex;gap:5px;justify-content:center}
.starter{background:var(--box);border:2px solid var(--ink);padding:6px 3px;cursor:pointer;font:inherit;font-size:8px;color:var(--ink);width:90px}
.starter:hover{background:#FFE8A8}
.type-chip{display:inline-block;padding:2px 4px;font-size:7px;color:#181828;border:1px solid #282838;margin-top:4px}

.topbar{display:flex;justify-content:space-between;align-items:center;gap:8px}
.tabs{display:flex;gap:4px}
.screen-frame{border:3px solid #404058;box-shadow:0 0 0 3px #181828,0 0 0 6px #58586E;position:relative;background:#181828}
.mapcv{width:100%;height:auto}
.toast{position:absolute;left:50%;transform:translateX(-50%);bottom:8px;background:#F8F8F0;color:#282838;border:2px solid #282838;padding:5px 8px}
.lead-box{display:flex;flex-direction:column;gap:4px}

.gbar{height:8px;background:#585870;border:2px solid var(--ink);margin:3px 0;overflow:hidden}
.gbar.thin{height:6px}
.gbar-in{height:100%;transition:width .3s steps(8)}

.pad{display:grid;grid-template-columns:repeat(3,1fr);gap:5px;width:min(198px,58vw);margin:2px auto 0}
.dbtn{aspect-ratio:1;background:#F8F8F0;border:2px solid #282838;color:#282838;font-size:12px;cursor:pointer}
.dbtn:active{transform:translate(1px,1px);background:#FFD86A}
.dcenter{display:flex;align-items:center;justify-content:center;color:#A8A8C0}

.battle-bg{background:linear-gradient(180deg,#7098B8 0%,#8FB4C8 46%,#6E8C5E 46%,#5C7A4E 100%);padding:8px;display:flex;flex-direction:column;gap:6px;min-height:220px}
.bf-row{display:flex;align-items:center;gap:6px}
.bf-row.top{justify-content:space-between}
.bf-row.bot{justify-content:space-between}
.statbox{flex:0 1 52%;padding:6px}
.slot{position:relative;display:flex;align-items:flex-end;justify-content:center;padding-bottom:6px}
.platform{position:absolute;bottom:0;width:78px;height:16px;border-radius:50%;background:rgba(40,50,30,.32)}
.platform.big{width:96px;height:19px}
.mon{position:relative;z-index:1}
.mon.faint{opacity:.18;filter:grayscale(1)}
.mon.drift{animation:drift 1.6s steps(4) infinite}
.slot.hit{animation:hit .28s steps(3)}
@keyframes drift{0%,100%{opacity:1;transform:translateX(0)}50%{opacity:.55;transform:translateX(-2px)}}
@keyframes hit{0%,100%{transform:translateX(0)}33%{transform:translateX(-6px)}66%{transform:translateX(6px)}}
@media (prefers-reduced-motion:reduce){.mon.drift,.slot.hit{animation:none}}

.dialog{width:100%;text-align:left;cursor:pointer;min-height:78px;font:inherit;position:relative;padding-right:22px}
.arrow{position:absolute;right:9px;bottom:7px;font-size:9px;animation:blink 1s steps(2) infinite}
@keyframes blink{50%{opacity:0}}
.intro{max-width:100%;min-height:120px;text-align:left;position:relative;padding-right:22px;line-height:2}
.menu1,.menu2{display:grid;grid-template-columns:1fr 1fr;gap:5px}

.scroll{flex:1;overflow-y:auto;display:flex;flex-direction:column;gap:6px}
.card{display:flex;gap:8px;align-items:center;cursor:pointer}
.card.sel{box-shadow:0 0 0 2px #F8F8F0,0 0 0 5px #48A8D8}
.card.locked{opacity:.5}
.cbody{flex:1;min-width:0}
.dex{line-height:1.9;margin-top:3px}
.unknown{width:46px;height:46px;display:flex;align-items:center;justify-content:center;border:2px dashed var(--shade);color:var(--shade)}
.empty{text-align:center;line-height:2}
`;
