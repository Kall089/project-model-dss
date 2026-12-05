import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import mysql from 'mysql2/promise';
import { dbConfig } from '../src/db.js';
import { computeAhp, computeTopsis } from '../src/topsis.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export const SEED_TPS = [
  {
    id: 'A1',
    nama: 'TPS Area Ciseke',
    kawasan: 'Klaster Indekos Ciseke, Cikeruh',
    zona: 'kampus',
    lat: -6.9346,
    lon: 107.7765,
    jurnal: 1,
    jarak: 6.5,
  },
  {
    id: 'A2',
    nama: 'TPS Area Hegarmanah',
    kawasan: 'Klaster Indekos Jl. Hegarmanah',
    zona: 'kampus',
    lat: -6.9387,
    lon: 107.7786,
    jurnal: 1,
    jarak: 8.0,
  },
  {
    id: 'A3',
    nama: 'TPS Area Sayang',
    kawasan: 'Klaster Permukiman Desa Sayang',
    zona: 'warga',
    lat: -6.9472,
    lon: 107.7718,
    jurnal: 1,
    jarak: 4.5,
  },
  {
    id: 'A4',
    nama: 'TPS Area Cikeruh',
    kawasan: 'Dusun Cikeruh, Jl. Kol. Ahmad Syam',
    zona: 'warga',
    lat: -6.9382,
    lon: 107.7720,
    jurnal: 0,
    jarak: 7.2,
  },
  {
    id: 'A5',
    nama: 'TPS Pasar Sehat',
    kawasan: 'Pasar Sehat Jatinangor, Cikeruh',
    zona: 'warga',
    lat: -6.9318,
    lon: 107.7728,
    jurnal: 0,
    jarak: 5.4,
  },
  {
    id: 'A6',
    nama: 'TPS Area Cibeusi',
    kawasan: 'Kawasan Kos Cibeusi & GKPN',
    zona: 'kampus',
    lat: -6.9410,
    lon: 107.7680,
    jurnal: 0,
    jarak: 7.8,
  },
  {
    id: 'A7',
    nama: 'TPS Area Caringin',
    kawasan: 'Desa Caringin, Akses Utara Unpad',
    zona: 'kampus',
    lat: -6.9262,
    lon: 107.7695,
    jurnal: 0,
    jarak: 6.1,
  },
  {
    id: 'A8',
    nama: 'TPS Area Jatiroke',
    kawasan: 'Permukiman Desa Jatiroke',
    zona: 'warga',
    lat: -6.9335,
    lon: 107.7615,
    jurnal: 0,
    jarak: 8.6,
  },
  {
    id: 'A9',
    nama: 'TPS Area Cileles',
    kawasan: 'Desa Cileles, Barat Jatinangor',
    zona: 'warga',
    lat: -6.9478,
    lon: 107.7585,
    jurnal: 0,
    jarak: 9.4,
  },
  {
    id: 'A10',
    nama: 'TPS Area Mekargalih',
    kawasan: 'Permukiman Desa Mekargalih',
    zona: 'warga',
    lat: -6.9455,
    lon: 107.7868,
    jurnal: 0,
    jarak: 5.1,
  },
];

export const SEED_SHIFTS = [
  {
    tanggal: '2026-12-03',
    shift: 'pagi',
    petugas: 'Asep Sudrajat',
    catatan: 'Shift pagi tengah pekan — kawasan kuliner malam Ciseke mulai penuh',
    obs: {
      A1: [84, 5, 4],
      A2: [78, 4, 4],
      A3: [68, 3, 2],
      A4: [55, 3, 3],
      A5: [88, 4, 4],
      A6: [76, 5, 4],
      A7: [64, 4, 3],
      A8: [48, 3, 2],
      A9: [42, 2, 2],
      A10: [59, 3, 2],
    },
  },
  {
    tanggal: '2026-12-03',
    shift: 'siang',
    petugas: 'Dedi Kurniawan',
    catatan: 'Shift siang — bak Ciseke & Pasar Sehat sudah diangkut pagi, Hegarmanah naik',
    obs: {
      A1: [38, 4, 4],
      A2: [86, 5, 5],
      A3: [74, 3, 3],
      A4: [62, 3, 3],
      A5: [45, 4, 3],
      A6: [83, 5, 4],
      A7: [71, 4, 3],
      A8: [54, 3, 2],
      A9: [47, 2, 2],
      A10: [66, 3, 2],
    },
  },
  {
    tanggal: '2026-12-04',
    shift: 'pagi',
    petugas: 'Rudi Hartono',
    catatan: 'Shift pagi Kamis — permukiman Sayang & Pasar Sehat meningkat pasca hari pasar',
    obs: {
      A1: [62, 4, 3],
      A2: [58, 4, 4],
      A3: [85, 4, 2],
      A4: [70, 3, 3],
      A5: [92, 5, 4],
      A6: [67, 4, 3],
      A7: [59, 3, 3],
      A8: [53, 3, 2],
      A9: [51, 2, 2],
      A10: [73, 3, 2],
    },
  },
  {
    tanggal: '2026-12-04',
    shift: 'siang',
    petugas: 'Ujang Suryana',
    catatan: 'Shift siang Kamis — lalu lintas Jl. Raya Jatinangor padat jam pulang kuliah',
    obs: {
      A1: [79, 5, 5],
      A2: [75, 5, 5],
      A3: [44, 3, 3],
      A4: [57, 3, 4],
      A5: [52, 4, 5],
      A6: [89, 5, 4],
      A7: [81, 4, 4],
      A8: [60, 3, 2],
      A9: [46, 2, 2],
      A10: [55, 3, 3],
    },
  },
  {
    tanggal: '2026-12-05',
    shift: 'pagi',
    petugas: 'Cecep Rohman',
    catatan: 'Shift pagi Jumat — persiapan akhir pekan di kantong kos mahasiswa',
    obs: {
      A1: [88, 5, 4],
      A2: [84, 5, 4],
      A3: [60, 3, 2],
      A4: [54, 3, 3],
      A5: [79, 4, 4],
      A6: [81, 5, 4],
      A7: [69, 4, 3],
      A8: [50, 3, 2],
      A9: [45, 2, 2],
      A10: [58, 3, 2],
    },
  },
  {
    tanggal: '2026-12-05',
    shift: 'siang',
    petugas: 'Hendra Gunawan',
    catatan: 'Shift aktif studi kasus jurnal (Bab IV.A): klaster kos meluap, Sayang belum penuh',
    obs: {
      A1: [95, 5, 5],
      A2: [90, 5, 5],
      A3: [65, 3, 3],
      A4: [58, 3, 3],
      A5: [82, 4, 4],
      A6: [86, 5, 4],
      A7: [74, 4, 3],
      A8: [52, 3, 2],
      A9: [49, 2, 2],
      A10: [61, 3, 2],
    },
  },
];

export const DEFAULT_AHP_PAIRS = [
  ['C1', 'C2', 2.0],
  ['C1', 'C3', 4.0],
  ['C1', 'C4', 3.0],
  ['C2', 'C3', 3.0],
  ['C2', 'C4', 2.0],
  ['C3', 'C4', 0.5],
];

export async function setupAndSeedDatabase() {
  const { database, ...serverOnlyConfig } = dbConfig;
  const conn = await mysql.createConnection({
    ...serverOnlyConfig,
    multipleStatements: true,
  });

  try {
    await conn.query(
      `CREATE DATABASE IF NOT EXISTS \`${database}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`,
    );
    await conn.query(`USE \`${database}\`;`);

    const schemaPath = path.resolve(__dirname, '../db/schema.sql');
    const schemaSql = await fs.readFile(schemaPath, 'utf8');
    await conn.query(schemaSql);

    await conn.query(
      `INSERT INTO kriteria (kode, nama, tipe, satuan, keterangan) VALUES
        ('C1', 'Volume Aktual Sampah', 'benefit', '%', 'Estimasi tingkat kepenuhan bak penampungan (0-100%)'),
        ('C2', 'Kepadatan Penduduk Sekitar TPS', 'benefit', 'Skala 1 - 5', 'Prioritas kesehatan masyarakat sekitar sumber pencemaran'),
        ('C3', 'Jarak Tempuh ke TPA', 'cost', 'km', 'Panjang rute aktual armada menuju TPA via API rute peta'),
        ('C4', 'Tingkat Aksesibilitas Jalan', 'cost', 'Skala 1 - 5', 'Faktor bottleneck kemacetan & lebar jalan Jatinangor');`,
    );

    for (const t of SEED_TPS) {
      await conn.execute(
        `INSERT INTO tps (id, nama, kawasan, zona, latitude, longitude, klaster_jurnal, aktif)
         VALUES (?, ?, ?, ?, ?, ?, ?, 1)`,
        [t.id, t.nama, t.kawasan, t.zona, t.lat, t.lon, t.jurnal],
      );
    }

    for (const [a, b, nilai] of DEFAULT_AHP_PAIRS) {
      await conn.execute(
        `INSERT INTO ahp_perbandingan (kriteria_a, kriteria_b, nilai) VALUES (?, ?, ?)`,
        [a, b, nilai],
      );
    }

    const ahp = computeAhp(DEFAULT_AHP_PAIRS.map((p) => p[2]));

    for (const s of SEED_SHIFTS) {
      const [shiftRes] = await conn.execute(
        `INSERT INTO shift_penugasan (tanggal, shift, petugas, catatan) VALUES (?, ?, ?, ?)`,
        [s.tanggal, s.shift, s.petugas, s.catatan],
      );
      const shiftId = shiftRes.insertId;

      const obsRows = [];
      for (const t of SEED_TPS) {
        const [vol, kep, aks] = s.obs[t.id];
        await conn.execute(
          `INSERT INTO observasi_tps
             (shift_id, tps_id, volume_persen, kepadatan, jarak_km, aksesibilitas, sumber_jarak)
           VALUES (?, ?, ?, ?, ?, ?, 'api_rute')`,
          [shiftId, t.id, vol, kep, t.jarak, aks],
        );
        obsRows.push({
          id: t.id,
          jurnal: t.jurnal,
          volume_persen: vol,
          kepadatan: kep,
          jarak_km: t.jarak,
          aksesibilitas: aks,
        });
      }

      for (const cakupan of ['semua', 'jurnal']) {
        const subset =
          cakupan === 'jurnal' ? obsRows.filter((r) => r.jurnal === 1) : obsRows;
        const ranked = computeTopsis(subset, ahp.weights);
        const [sesiRes] = await conn.execute(
          `INSERT INTO sesi_perhitungan
             (shift_id, cakupan, bobot_c1, bobot_c2, bobot_c3, bobot_c4, cr, sumber)
           VALUES (?, ?, ?, ?, ?, ?, ?, 'seed')`,
          [
            shiftId,
            cakupan,
            ahp.weights[0].toFixed(4),
            ahp.weights[1].toFixed(4),
            ahp.weights[2].toFixed(4),
            ahp.weights[3].toFixed(4),
            ahp.cr.toFixed(4),
          ],
        );
        const sesiId = sesiRes.insertId;
        for (const r of ranked) {
          await conn.execute(
            `INSERT INTO hasil_ranking (sesi_id, tps_id, d_plus, d_minus, skor_c, peringkat)
             VALUES (?, ?, ?, ?, ?, ?)`,
            [sesiId, r.tps_id, r.d_plus, r.d_minus, r.skor_c, r.peringkat],
          );
        }
      }
    }

    return { database, tpsCount: SEED_TPS.length, shiftCount: SEED_SHIFTS.length };
  } finally {
    await conn.end();
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  setupAndSeedDatabase()
    .then((info) => {
      console.log(
        `[OK] Database "${info.database}" siap (${info.tpsCount} TPS, ${info.shiftCount} shift, ${info.tpsCount * info.shiftCount} observasi).`,
      );
      process.exit(0);
    })
    .catch((err) => {
      console.error('[GAGAL] Setup database MySQL:', err);
      process.exit(1);
    });
}
