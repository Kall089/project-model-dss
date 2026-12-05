import cors from 'cors';
import express from 'express';
import { dbConfig, pool } from './db.js';
import { setupAndSeedDatabase } from '../scripts/setup-db.js';

const app = express();
app.use(cors());
app.use(express.json({ limit: '1mb' }));

const ALLOWED_TABLES = {
  v_matriks_keputusan_terkini: 'SELECT * FROM v_matriks_keputusan_terkini',
  v_ranking_terakhir: 'SELECT * FROM v_ranking_terakhir',
  tps: 'SELECT id, nama, kawasan, zona, latitude, longitude, klaster_jurnal, aktif FROM tps ORDER BY klaster_jurnal DESC, CAST(SUBSTRING(id, 2) AS UNSIGNED)',
  kriteria: 'SELECT * FROM kriteria ORDER BY kode',
  shift_penugasan: 'SELECT * FROM shift_penugasan ORDER BY tanggal DESC, id DESC',
  observasi_tps:
    'SELECT o.id, s.tanggal, s.shift, o.tps_id, t.nama, o.volume_persen, o.kepadatan, o.jarak_km, o.aksesibilitas, o.sumber_jarak FROM observasi_tps o JOIN shift_penugasan s ON s.id = o.shift_id JOIN tps t ON t.id = o.tps_id ORDER BY s.tanggal DESC, s.id DESC, CAST(SUBSTRING(o.tps_id, 2) AS UNSIGNED) LIMIT 100',
  ahp_perbandingan: 'SELECT * FROM ahp_perbandingan ORDER BY id',
  sesi_perhitungan:
    'SELECT se.id, s.tanggal, s.shift, se.cakupan, se.bobot_c1, se.bobot_c2, se.bobot_c3, se.bobot_c4, se.cr, se.sumber, se.created_at FROM sesi_perhitungan se JOIN shift_penugasan s ON s.id = se.shift_id ORDER BY se.id DESC LIMIT 30',
  hasil_ranking:
    'SELECT h.sesi_id, se.cakupan, s.tanggal, s.shift, h.peringkat, h.tps_id, t.nama, h.skor_c, h.d_plus, h.d_minus FROM hasil_ranking h JOIN sesi_perhitungan se ON se.id = h.sesi_id JOIN shift_penugasan s ON s.id = se.shift_id JOIN tps t ON t.id = h.tps_id ORDER BY h.sesi_id DESC, h.peringkat ASC LIMIT 80',
};

const PAIR_KEYS = [
  ['C1', 'C2'],
  ['C1', 'C3'],
  ['C1', 'C4'],
  ['C2', 'C3'],
  ['C2', 'C4'],
  ['C3', 'C4'],
];

async function getTableCounts() {
  const names = [
    'kriteria',
    'tps',
    'shift_penugasan',
    'observasi_tps',
    'ahp_perbandingan',
    'sesi_perhitungan',
    'hasil_ranking',
  ];
  const counts = {};
  for (const table of names) {
    const [rows] = await pool.query(`SELECT COUNT(*) AS c FROM \`${table}\``);
    counts[table] = Number(rows[0].c);
  }
  return counts;
}

async function resolveShift(requestedShiftId) {
  const [shifts] = await pool.query(
    'SELECT id, tanggal, shift, petugas, catatan FROM shift_penugasan ORDER BY tanggal DESC, id DESC',
  );
  if (!shifts.length) return { shifts: [], activeShift: null };
  const activeShift =
    shifts.find((s) => Number(s.id) === Number(requestedShiftId)) || shifts[0];
  return { shifts, activeShift };
}

app.get('/api/health', async (_req, res) => {
  try {
    const counts = await getTableCounts();
    res.json({
      ok: true,
      database: dbConfig.database,
      host: `${dbConfig.host}:${dbConfig.port}`,
      counts,
    });
  } catch (err) {
    res.status(500).json({ ok: false, error: String(err.message || err) });
  }
});

app.get('/api/bootstrap', async (req, res) => {
  try {
    const { shifts, activeShift } = await resolveShift(req.query.shiftId);
    if (!activeShift) {
      return res.status(404).json({ ok: false, error: 'Belum ada data shift.' });
    }

    const [tpsRows] = await pool.execute(
      `SELECT t.id, t.nama, t.kawasan, t.zona, t.latitude, t.longitude, t.klaster_jurnal,
              COALESCE(o.volume_persen, 50) AS volume_persen,
              COALESCE(o.kepadatan, 3) AS kepadatan,
              COALESCE(o.jarak_km, 6.0) AS jarak_km,
              COALESCE(o.aksesibilitas, 3) AS aksesibilitas
       FROM tps t
       LEFT JOIN observasi_tps o ON o.tps_id = t.id AND o.shift_id = ?
       WHERE t.aktif = 1
       ORDER BY t.klaster_jurnal DESC, CAST(SUBSTRING(t.id, 2) AS UNSIGNED) ASC`,
      [activeShift.id],
    );

    const [ahpRows] = await pool.query(
      'SELECT kriteria_a, kriteria_b, nilai FROM ahp_perbandingan',
    );
    const ahpPairs = PAIR_KEYS.map(([a, b]) => {
      const found = ahpRows.find((r) => r.kriteria_a === a && r.kriteria_b === b);
      return found ? Number(found.nilai) : 1.0;
    });

    const counts = await getTableCounts();
    res.json({
      ok: true,
      database: dbConfig.database,
      activeShift,
      shifts,
      tps: tpsRows,
      ahpPairs,
      counts,
    });
  } catch (err) {
    res.status(500).json({ ok: false, error: String(err.message || err) });
  }
});

app.put('/api/tps/:id', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    const id = String(req.params.id).trim().toUpperCase();
    const {
      name,
      description = '',
      isCampusArea = false,
      latitude = null,
      longitude = null,
      c1Volume,
      c2Density,
      c3Distance,
      c4Congestion,
      shiftId,
    } = req.body;

    const { activeShift } = await resolveShift(shiftId);
    if (!activeShift) {
      return res.status(400).json({ ok: false, error: 'Shift tidak ditemukan.' });
    }

    const isJurnal = ['A1', 'A2', 'A3'].includes(id) ? 1 : 0;
    const zona = isCampusArea ? 'kampus' : 'warga';

    await conn.beginTransaction();
    await conn.execute(
      `INSERT INTO tps (id, nama, kawasan, zona, latitude, longitude, klaster_jurnal, aktif)
       VALUES (?, ?, ?, ?, ?, ?, ?, 1)
       ON DUPLICATE KEY UPDATE
         nama = VALUES(nama),
         kawasan = VALUES(kawasan),
         zona = VALUES(zona),
         latitude = VALUES(latitude),
         longitude = VALUES(longitude),
         aktif = 1`,
      [id, name, description, zona, latitude, longitude, isJurnal],
    );

    await conn.execute(
      `INSERT INTO observasi_tps
         (shift_id, tps_id, volume_persen, kepadatan, jarak_km, aksesibilitas, sumber_jarak)
       VALUES (?, ?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         volume_persen = VALUES(volume_persen),
         kepadatan = VALUES(kepadatan),
         jarak_km = VALUES(jarak_km),
         aksesibilitas = VALUES(aksesibilitas),
         sumber_jarak = VALUES(sumber_jarak)`,
      [
        activeShift.id,
        id,
        Number(c1Volume),
        Math.round(Number(c2Density)),
        Number(c3Distance),
        Math.round(Number(c4Congestion)),
        latitude != null && longitude != null ? 'api_rute' : 'manual',
      ],
    );
    await conn.commit();
    res.json({ ok: true, id, shiftId: activeShift.id });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ ok: false, error: String(err.message || err) });
  } finally {
    conn.release();
  }
});

app.post('/api/tps/bulk', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    const { items = [], replaceAll = false, shiftId } = req.body;
    const { activeShift } = await resolveShift(shiftId);
    if (!activeShift) {
      return res.status(400).json({ ok: false, error: 'Shift tidak ditemukan.' });
    }

    await conn.beginTransaction();
    if (replaceAll && items.length >= 2) {
      const ids = items.map((t) => String(t.id).toUpperCase());
      const placeholders = ids.map(() => '?').join(',');
      await conn.execute(
        `UPDATE tps SET aktif = 0 WHERE id NOT IN (${placeholders})`,
        ids,
      );
    }

    for (const item of items) {
      const id = String(item.id).trim().toUpperCase();
      const isJurnal = ['A1', 'A2', 'A3'].includes(id) ? 1 : 0;
      const zona = item.isCampusArea ? 'kampus' : 'warga';
      await conn.execute(
        `INSERT INTO tps (id, nama, kawasan, zona, latitude, longitude, klaster_jurnal, aktif)
         VALUES (?, ?, ?, ?, ?, ?, ?, 1)
         ON DUPLICATE KEY UPDATE
           nama = VALUES(nama),
           kawasan = VALUES(kawasan),
           zona = VALUES(zona),
           latitude = COALESCE(VALUES(latitude), latitude),
           longitude = COALESCE(VALUES(longitude), longitude),
           aktif = 1`,
        [
          id,
          item.name,
          item.description ?? '',
          zona,
          item.latitude ?? null,
          item.longitude ?? null,
          isJurnal,
        ],
      );

      await conn.execute(
        `INSERT INTO observasi_tps
           (shift_id, tps_id, volume_persen, kepadatan, jarak_km, aksesibilitas, sumber_jarak)
         VALUES (?, ?, ?, ?, ?, ?, 'manual')
         ON DUPLICATE KEY UPDATE
           volume_persen = VALUES(volume_persen),
           kepadatan = VALUES(kepadatan),
           jarak_km = VALUES(jarak_km),
           aksesibilitas = VALUES(aksesibilitas)`,
        [
          activeShift.id,
          id,
          Number(item.c1Volume),
          Math.round(Number(item.c2Density)),
          Number(item.c3Distance),
          Math.round(Number(item.c4Congestion)),
        ],
      );
    }
    await conn.commit();
    res.json({ ok: true, count: items.length, shiftId: activeShift.id });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ ok: false, error: String(err.message || err) });
  } finally {
    conn.release();
  }
});

app.delete('/api/tps/:id', async (req, res) => {
  try {
    const id = String(req.params.id).trim().toUpperCase();
    await pool.execute('UPDATE tps SET aktif = 0 WHERE id = ?', [id]);
    res.json({ ok: true, id });
  } catch (err) {
    res.status(500).json({ ok: false, error: String(err.message || err) });
  }
});

app.put('/api/ahp', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    const { pairs = [] } = req.body;
    if (pairs.length !== 6) {
      return res.status(400).json({ ok: false, error: 'Butuh 6 pasangan AHP.' });
    }
    await conn.beginTransaction();
    for (let i = 0; i < PAIR_KEYS.length; i++) {
      const [a, b] = PAIR_KEYS[i];
      await conn.execute(
        `INSERT INTO ahp_perbandingan (kriteria_a, kriteria_b, nilai)
         VALUES (?, ?, ?)
         ON DUPLICATE KEY UPDATE nilai = VALUES(nilai)`,
        [a, b, Number(pairs[i])],
      );
    }
    await conn.commit();
    res.json({ ok: true });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ ok: false, error: String(err.message || err) });
  } finally {
    conn.release();
  }
});

app.post('/api/rankings', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    const { shiftId, cakupan = 'jurnal', weights = [], cr = 0, ranked = [] } = req.body;
    if (weights.length !== 4 || !ranked.length) {
      return res.status(400).json({ ok: false, error: 'Payload ranking belum lengkap.' });
    }
    const { activeShift } = await resolveShift(shiftId);
    if (!activeShift) {
      return res.status(400).json({ ok: false, error: 'Shift tidak ditemukan.' });
    }

    await conn.beginTransaction();
    const [sesiRes] = await conn.execute(
      `INSERT INTO sesi_perhitungan
         (shift_id, cakupan, bobot_c1, bobot_c2, bobot_c3, bobot_c4, cr, sumber)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'aplikasi')`,
      [
        activeShift.id,
        cakupan === 'semua' ? 'semua' : 'jurnal',
        Number(weights[0]).toFixed(4),
        Number(weights[1]).toFixed(4),
        Number(weights[2]).toFixed(4),
        Number(weights[3]).toFixed(4),
        Number(cr).toFixed(4),
      ],
    );
    const sesiId = sesiRes.insertId;

    for (const r of ranked) {
      await conn.execute(
        `INSERT INTO hasil_ranking (sesi_id, tps_id, d_plus, d_minus, skor_c, peringkat)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [
          sesiId,
          r.id,
          Number(r.dPlus).toFixed(4),
          Number(r.dMinus).toFixed(4),
          Number(r.score).toFixed(4),
          Number(r.rank),
        ],
      );
    }
    await conn.commit();
    res.json({ ok: true, sesiId });
  } catch (err) {
    await conn.rollback();
    res.status(500).json({ ok: false, error: String(err.message || err) });
  } finally {
    conn.release();
  }
});

app.post('/api/reset', async (_req, res) => {
  try {
    const info = await setupAndSeedDatabase();
    res.json({ ok: true, ...info });
  } catch (err) {
    res.status(500).json({ ok: false, error: String(err.message || err) });
  }
});

app.get('/api/tables/:name', async (req, res) => {
  try {
    const sql = ALLOWED_TABLES[req.params.name];
    if (!sql) {
      return res.status(404).json({ ok: false, error: 'Tabel tidak terdaftar.' });
    }
    const [rows] = await pool.query(sql);
    res.json({ ok: true, table: req.params.name, count: rows.length, rows });
  } catch (err) {
    res.status(500).json({ ok: false, error: String(err.message || err) });
  }
});

app.get('/', (_req, res) => {
  res.type('html').send(`<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>MySQL Explorer — DSS Sampah Jatinangor</title>
  <style>
    :root {
      --bg: #F6F4EF;
      --surface: #FFFFFF;
      --border: #E5E0D5;
      --text: #1B1A17;
      --muted: #6E6A61;
      --blue: #1D4ED8;
      --blue-soft: #E8EFFD;
      --green: #15803D;
      --green-soft: #DCFCE7;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, "Plus Jakarta Sans", sans-serif;
      background: var(--bg);
      color: var(--text);
      padding: 24px;
    }
    .wrap { max-width: 1120px; margin: 0 auto; }
    .top {
      display: flex; flex-wrap: wrap; gap: 12px;
      align-items: center; justify-content: space-between;
      margin-bottom: 18px;
    }
    h1 { margin: 0; font-size: 24px; letter-spacing: -0.5px; }
    .sub { color: var(--muted); font-size: 13.5px; margin-top: 4px; }
    .badge {
      background: var(--green-soft); color: var(--green);
      padding: 6px 12px; border-radius: 999px;
      font-size: 12.5px; font-weight: 700;
    }
    .stats {
      display: grid; grid-template-columns: repeat(auto-fit, minmax(135px, 1fr));
      gap: 10px; margin-bottom: 18px;
    }
    .stat {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 14px; padding: 12px 14px;
    }
    .stat .k { font-size: 11.5px; color: var(--muted); font-weight: 600; }
    .stat .v { font-size: 20px; font-weight: 800; margin-top: 2px; font-variant-numeric: tabular-nums; }
    .tabs { display: flex; flex-wrap: wrap; gap: 8px; margin-bottom: 14px; }
    button.tab {
      border: 1px solid var(--border); background: var(--surface);
      color: var(--text); padding: 8px 14px; border-radius: 999px;
      font-size: 12.5px; font-weight: 700; cursor: pointer;
    }
    button.tab.active { background: var(--blue); color: #fff; border-color: var(--blue); }
    .card {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: 18px; overflow: hidden;
    }
    .card-head {
      padding: 14px 18px; border-bottom: 1px solid var(--border);
      display: flex; justify-content: space-between; align-items: center;
      font-size: 13px; color: var(--muted);
    }
    .table-wrap { overflow-x: auto; }
    table { width: 100%; border-collapse: collapse; font-size: 13px; }
    th, td { padding: 10px 14px; text-align: left; border-bottom: 1px solid var(--border); white-space: nowrap; }
    th { background: #FAF8F4; font-size: 11.5px; text-transform: uppercase; letter-spacing: 0.3px; color: var(--muted); }
    tr:last-child td { border-bottom: none; }
    code { background: var(--blue-soft); color: var(--blue); padding: 2px 6px; border-radius: 6px; font-size: 12px; }
  </style>
</head>
<body>
  <div class="wrap">
    <div class="top">
      <div>
        <h1>Basis Data MySQL — DSS Sampah Jatinangor</h1>
        <div class="sub">Database: <code>${dbConfig.database}</code> di <code>${dbConfig.host}:${dbConfig.port}</code> · Arsitektur Client–Server AHP–TOPSIS</div>
      </div>
      <div class="badge" id="status">Memeriksa MySQL...</div>
    </div>
    <div class="stats" id="stats"></div>
    <div class="tabs" id="tabs"></div>
    <div class="card">
      <div class="card-head">
        <span id="tableTitle">Memuat tabel...</span>
        <span id="rowCount"></span>
      </div>
      <div class="table-wrap" id="tableWrap"></div>
    </div>
  </div>
  <script>
    const TABS = [
      ['v_matriks_keputusan_terkini', 'Matriks X Terkini (View)'],
      ['v_ranking_terakhir', 'Ranking Terakhir (View)'],
      ['tps', 'Master TPS (10 Lokasi)'],
      ['shift_penugasan', 'Shift Penugasan'],
      ['observasi_tps', 'Observasi per Shift'],
      ['kriteria', 'Kriteria C1-C4'],
      ['ahp_perbandingan', 'Matriks AHP'],
      ['sesi_perhitungan', 'Riwayat Sesi'],
      ['hasil_ranking', 'Detail Skor C*'],
    ];
    let active = TABS[0][0];

    async function loadHealth() {
      const r = await fetch('/api/health').then(x => x.json());
      document.getElementById('status').textContent = r.ok ? 'MySQL Aktif · ' + r.host : 'Gagal Terhubung';
      const statsEl = document.getElementById('stats');
      statsEl.innerHTML = Object.entries(r.counts || {}).map(([k, v]) =>
        '<div class="stat"><div class="k">' + k + '</div><div class="v">' + v + '</div></div>'
      ).join('');
    }

    async function loadTable(name) {
      active = name;
      renderTabs();
      const r = await fetch('/api/tables/' + name).then(x => x.json());
      document.getElementById('tableTitle').innerHTML = 'SELECT * FROM <code>' + name + '</code>';
      document.getElementById('rowCount').textContent = (r.rows || []).length + ' baris ditampilkan';
      const rows = r.rows || [];
      if (!rows.length) {
        document.getElementById('tableWrap').innerHTML = '<div style="padding:20px;color:#6E6A61">Belum ada baris.</div>';
        return;
      }
      const cols = Object.keys(rows[0]);
      const thead = '<thead><tr>' + cols.map(c => '<th>' + c + '</th>').join('') + '</tr></thead>';
      const tbody = '<tbody>' + rows.map(row =>
        '<tr>' + cols.map(c => '<td>' + (row[c] ?? '—') + '</td>').join('') + '</tr>'
      ).join('') + '</tbody>';
      document.getElementById('tableWrap').innerHTML = '<table>' + thead + tbody + '</table>';
    }

    function renderTabs() {
      document.getElementById('tabs').innerHTML = TABS.map(([k, label]) =>
        '<button class="tab ' + (k === active ? 'active' : '') + '" onclick="loadTable(\\'' + k + '\\')">' + label + '</button>'
      ).join('');
    }

    loadHealth();
    loadTable(active);
  </script>
</body>
</html>`);
});

const port = Number(process.env.PORT || 3000);
app.listen(port, '0.0.0.0', () => {
  console.log(`DSS MySQL API berjalan di http://127.0.0.1:${port}`);
});
