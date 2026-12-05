-- Skema basis data DSS Prioritas Rute TPS Jatinangor (AHP–TOPSIS)
-- Mengikuti Bab IV jurnal: alternatif (TPS), kriteria C1–C4, matriks keputusan X
-- per awal shift, perbandingan berpasangan AHP, dan hasil Relative Closeness (C*).

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW IF EXISTS v_ranking_terakhir;
DROP VIEW IF EXISTS v_matriks_keputusan_terkini;
DROP VIEW IF EXISTS v_shift_terbaru;
DROP TABLE IF EXISTS hasil_ranking;
DROP TABLE IF EXISTS sesi_perhitungan;
DROP TABLE IF EXISTS ahp_perbandingan;
DROP TABLE IF EXISTS observasi_tps;
DROP TABLE IF EXISTS shift_penugasan;
DROP TABLE IF EXISTS tps;
DROP TABLE IF EXISTS kriteria;
SET FOREIGN_KEY_CHECKS = 1;

-- Bab IV.B: empat kriteria keputusan
CREATE TABLE kriteria (
  kode        CHAR(2)      NOT NULL PRIMARY KEY,
  nama        VARCHAR(80)  NOT NULL,
  tipe        ENUM('benefit', 'cost') NOT NULL,
  satuan      VARCHAR(20)  NOT NULL,
  keterangan  VARCHAR(255) NULL
) ENGINE = InnoDB;

-- Bab IV.A: alternatif klaster TPS (master data)
CREATE TABLE tps (
  id              VARCHAR(10)   NOT NULL PRIMARY KEY,
  nama            VARCHAR(100)  NOT NULL,
  kawasan         VARCHAR(150)  NOT NULL DEFAULT '',
  zona            ENUM('kampus', 'warga') NOT NULL DEFAULT 'warga',
  latitude        DECIMAL(9, 6) NULL,
  longitude       DECIMAL(9, 6) NULL,
  klaster_jurnal  TINYINT(1)    NOT NULL DEFAULT 0,
  aktif           TINYINT(1)    NOT NULL DEFAULT 1,
  created_at      TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE = InnoDB;

-- Pemeringkatan dilakukan setiap awal shift penugasan
CREATE TABLE shift_penugasan (
  id          INT          NOT NULL AUTO_INCREMENT PRIMARY KEY,
  tanggal     DATE         NOT NULL,
  shift       ENUM('pagi', 'siang') NOT NULL,
  petugas     VARCHAR(80)  NOT NULL,
  catatan     VARCHAR(255) NULL,
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_shift (tanggal, shift)
) ENGINE = InnoDB;

-- Matriks keputusan X = [x_ij] per shift (Data Acquisition Layer, Bab IV.D.1)
CREATE TABLE observasi_tps (
  id             INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
  shift_id       INT           NOT NULL,
  tps_id         VARCHAR(10)   NOT NULL,
  volume_persen  DECIMAL(5, 2) NOT NULL,
  kepadatan      TINYINT       NOT NULL,
  jarak_km       DECIMAL(5, 2) NOT NULL,
  aksesibilitas  TINYINT       NOT NULL,
  sumber_jarak   ENUM('api_rute', 'manual') NOT NULL DEFAULT 'api_rute',
  updated_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_observasi (shift_id, tps_id),
  CONSTRAINT fk_obs_shift FOREIGN KEY (shift_id) REFERENCES shift_penugasan (id) ON DELETE CASCADE,
  CONSTRAINT fk_obs_tps FOREIGN KEY (tps_id) REFERENCES tps (id) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_volume CHECK (volume_persen BETWEEN 0 AND 100),
  CONSTRAINT ck_kepadatan CHECK (kepadatan BETWEEN 1 AND 5),
  CONSTRAINT ck_jarak CHECK (jarak_km BETWEEN 0.5 AND 50),
  CONSTRAINT ck_akses CHECK (aksesibilitas BETWEEN 1 AND 5)
) ENGINE = InnoDB;

-- Bab IV.C: matriks perbandingan berpasangan AHP (skala Saaty)
CREATE TABLE ahp_perbandingan (
  id          INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
  kriteria_a  CHAR(2)       NOT NULL,
  kriteria_b  CHAR(2)       NOT NULL,
  nilai       DECIMAL(8, 4) NOT NULL,
  UNIQUE KEY uq_pasangan (kriteria_a, kriteria_b),
  CONSTRAINT fk_ahp_a FOREIGN KEY (kriteria_a) REFERENCES kriteria (kode),
  CONSTRAINT fk_ahp_b FOREIGN KEY (kriteria_b) REFERENCES kriteria (kode)
) ENGINE = InnoDB;

-- Decision Engine Layer: satu kali perhitungan AHP–TOPSIS
CREATE TABLE sesi_perhitungan (
  id          INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
  shift_id    INT           NOT NULL,
  cakupan     ENUM('jurnal', 'semua') NOT NULL,
  bobot_c1    DECIMAL(6, 4) NOT NULL,
  bobot_c2    DECIMAL(6, 4) NOT NULL,
  bobot_c3    DECIMAL(6, 4) NOT NULL,
  bobot_c4    DECIMAL(6, 4) NOT NULL,
  cr          DECIMAL(6, 4) NOT NULL,
  sumber      ENUM('aplikasi', 'seed') NOT NULL DEFAULT 'aplikasi',
  created_at  TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sesi_shift FOREIGN KEY (shift_id) REFERENCES shift_penugasan (id) ON DELETE CASCADE
) ENGINE = InnoDB;

-- Hasil D+, D-, Relative Closeness (C*), dan peringkat rute
CREATE TABLE hasil_ranking (
  id         INT           NOT NULL AUTO_INCREMENT PRIMARY KEY,
  sesi_id    INT           NOT NULL,
  tps_id     VARCHAR(10)   NOT NULL,
  d_plus     DECIMAL(8, 4) NOT NULL,
  d_minus    DECIMAL(8, 4) NOT NULL,
  skor_c     DECIMAL(8, 4) NOT NULL,
  peringkat  INT           NOT NULL,
  UNIQUE KEY uq_hasil (sesi_id, tps_id),
  CONSTRAINT fk_hasil_sesi FOREIGN KEY (sesi_id) REFERENCES sesi_perhitungan (id) ON DELETE CASCADE,
  CONSTRAINT fk_hasil_tps FOREIGN KEY (tps_id) REFERENCES tps (id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE = InnoDB;

-- View bantu untuk melihat data dengan cepat
CREATE VIEW v_shift_terbaru AS
  SELECT * FROM shift_penugasan ORDER BY tanggal DESC, shift DESC LIMIT 1;

CREATE VIEW v_matriks_keputusan_terkini AS
  SELECT t.id AS kode, t.nama, t.kawasan, t.zona, t.klaster_jurnal,
         o.volume_persen AS c1_volume, o.kepadatan AS c2_kepadatan,
         o.jarak_km AS c3_jarak_km, o.aksesibilitas AS c4_aksesibilitas,
         o.sumber_jarak, s.tanggal, s.shift
  FROM observasi_tps o
  JOIN tps t ON t.id = o.tps_id AND t.aktif = 1
  JOIN v_shift_terbaru s ON s.id = o.shift_id
  ORDER BY t.klaster_jurnal DESC, CAST(SUBSTRING(t.id, 2) AS UNSIGNED);

CREATE VIEW v_ranking_terakhir AS
  SELECT h.peringkat, t.id AS kode, t.nama, h.skor_c, h.d_plus, h.d_minus,
         se.cakupan, s.tanggal, s.shift, se.created_at AS dihitung_pada
  FROM hasil_ranking h
  JOIN tps t ON t.id = h.tps_id
  JOIN sesi_perhitungan se ON se.id = h.sesi_id
  JOIN shift_penugasan s ON s.id = se.shift_id
  WHERE h.sesi_id = (SELECT MAX(id) FROM sesi_perhitungan)
  ORDER BY h.peringkat;
