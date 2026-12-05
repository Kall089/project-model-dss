const RI_4 = 0.9;
const PAIR_INDICES = [
  [0, 1],
  [0, 2],
  [0, 3],
  [1, 2],
  [1, 3],
  [2, 3],
];
const IS_BENEFIT = [true, true, false, false];

export function computeAhp(pairs = [2, 4, 3, 3, 2, 0.5]) {
  const n = 4;
  const mat = Array.from({ length: n }, (_, i) =>
    Array.from({ length: n }, (__, j) => (i === j ? 1 : 1)),
  );
  PAIR_INDICES.forEach(([i, j], idx) => {
    const v = Number(pairs[idx] ?? 1);
    mat[i][j] = v;
    mat[j][i] = 1 / v;
  });

  const colSums = Array.from({ length: n }, (_, j) =>
    mat.reduce((acc, row) => acc + row[j], 0),
  );
  const weights = Array.from({ length: n }, (_, i) => {
    let rowAvg = 0;
    for (let j = 0; j < n; j++) rowAvg += mat[i][j] / colSums[j];
    return rowAvg / n;
  });

  let lambdaMax = 0;
  for (let i = 0; i < n; i++) {
    let aw = 0;
    for (let j = 0; j < n; j++) aw += mat[i][j] * weights[j];
    lambdaMax += aw / weights[i];
  }
  lambdaMax /= n;

  const ci = (lambdaMax - n) / (n - 1);
  const cr = ci / RI_4;
  return { weights, lambdaMax, ci, cr };
}

export function computeTopsis(tpsRows, weights) {
  if (!tpsRows.length) return [];
  const x = tpsRows.map((t) => [
    Number(t.volume_persen ?? t.c1Volume),
    Number(t.kepadatan ?? t.c2Density),
    Number(t.jarak_km ?? t.c3Distance),
    Number(t.aksesibilitas ?? t.c4Congestion),
  ]);

  const divisors = [0, 1, 2, 3].map((j) =>
    Math.sqrt(x.reduce((s, row) => s + row[j] * row[j], 0)),
  );

  const v = x.map((row) =>
    row.map((val, j) => (divisors[j] > 0 ? (val / divisors[j]) * weights[j] : 0)),
  );

  const idealPos = [0, 1, 2, 3].map((j) => {
    const col = v.map((r) => r[j]);
    return IS_BENEFIT[j] ? Math.max(...col) : Math.min(...col);
  });
  const idealNeg = [0, 1, 2, 3].map((j) => {
    const col = v.map((r) => r[j]);
    return IS_BENEFIT[j] ? Math.min(...col) : Math.max(...col);
  });

  const scored = tpsRows.map((t, i) => {
    let sumPos = 0;
    let sumNeg = 0;
    for (let j = 0; j < 4; j++) {
      sumPos += (v[i][j] - idealPos[j]) ** 2;
      sumNeg += (v[i][j] - idealNeg[j]) ** 2;
    }
    const dPlus = Math.sqrt(sumPos);
    const dMinus = Math.sqrt(sumNeg);
    const denom = dPlus + dMinus;
    const skorC = denom > 0 ? dMinus / denom : 0;
    return {
      tps_id: t.id ?? t.tps_id,
      d_plus: Number(dPlus.toFixed(4)),
      d_minus: Number(dMinus.toFixed(4)),
      skor_c: Number(skorC.toFixed(4)),
    };
  });

  scored.sort((a, b) => b.skor_c - a.skor_c);
  return scored.map((item, idx) => ({ ...item, peringkat: idx + 1 }));
}
