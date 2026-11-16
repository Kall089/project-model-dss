import numpy as np
import pandas as pd

CRITERIA_INFO = {
    "C1": {"name": "Volume Aktual Sampah (%)", "type": "benefit", "range": (0.0, 100.0)},
    "C2": {"name": "Kepadatan penduduk (1-5)", "type": "benefit", "range": (1, 5)},
    "C3": {"name": "Jarak Tempuh ke TPA (km)", "type": "cost", "range": (1.0, 15.0)},
    "C4": {"name": "Tingkat Kemacetan Jalan (1-5)", "type": "cost", "range": (1, 5)}
}

CRITERIA_CODES = list(CRITERIA_INFO.keys())
CRITERIA_TYPES = [v["type"] for v in CRITERIA_INFO.values()]


ALTERNATIVES = {
    "A1 - TPS Ciseke": {
        "id": 0,
        "deskripsi": "Padat indekos & kuliner mahasiswa",
        "is_campus_area": True,
        "base_c2": 5,
        "jarak_c3": 12.5
    },
    "A2 - TPS Hegarmanah": {
        "id": 1,
        "deskripsi": "Padat hunian mahasiswa & akses jalan sempit",
        "is_campus_area": True,
        "base_c2": 5,
        "jarak_c3": 13.2
    },
    "A3 - TPS Sayang": {
        "id": 2,
        "deskripsi": "Campuran permukiman warga & kos mahasiswa",
        "is_campus_area": True,
        "base_c2": 4,
        "jarak_c3": 11.0
    },
    "A4 - TPS Cikeruh": {
        "id": 3,
        "deskripsi": "Area penyangga & permukiman penduduk lokal",
        "is_campus_area": False,
        "base_c2": 3,
        "jarak_c3": 9.5
    },
    "A5 - TPS Pasar Sehat": {
        "id": 4,
        "deskripsi": "Pusat aktivitas niaga & pasar tradisional Jatinangor",
        "is_campus_area": False,
        "base_c2": 4,
        "jarak_c3": 10.2
    }
}

def get_default_ahp_matrix() -> np.ndarray:
    return np.array([
        [1.0, 2.0, 3.0, 4.0],
        [1/2, 1.0, 2.0, 2.0],
        [1/3, 1/2, 1.0, 1.5],
        [1/4, 1/2, 1/1.5, 1.0]
    ], dtype= float)

def get_preset_scenarios() -> dict[str, pd.DataFrame]:
    index_names = list(ALTERNATIVES.keys())

    df_normal = pd.DataFrame(
        data=[
            [62.0, 5, 12.5, 3],
            [58.0, 5, 13.2, 3],
            [50.0, 4, 11.0, 2],
            [42.0, 3, 9.5, 2],
            [60.0, 4, 10.2, 3]
        ],
        index=index_names,
        columns=CRITERIA_CODES,
    )

    df_ujian = pd.DataFrame(
        data=[
            [96.0, 5, 12.5, 5],
            [92.0, 5, 13.2, 5],
            [85.0, 4, 11.0, 4],
            [55.0, 3,  9.5, 3],
            [72.0, 4, 10.2, 4],
        ],
        index=index_names,
        columns=CRITERIA_CODES
    )

    df_libur = pd.DataFrame(
        data=[
            [18.0, 2, 12.5, 1],
            [15.0, 2, 13.2, 2],
            [24.0, 3, 11.0, 2],
            [50.0, 3, 9.5, 2],
            [78.0, 4, 10.2, 3]
        ],
        index=index_names,
        columns=CRITERIA_CODES
    )

    return {
        "Skenario Normal": df_normal,
        "Skenario Mahasiswa Aktif / Masa Ujian": df_ujian,
        "Skenario Libur Semester": df_libur
    }

def generate_ai_training_data(n_samples: int = 600, seed: int = 42) -> pd.DataFrame:
    rng = np.random.default_rng(seed)
    alt_list = list(ALTERNATIVES.items())
    rows = []

    for _ in range(n_samples):
        alt_name, info = alt_list[rng.integers(0, len(alt_list))]

        musim = int(rng.integers(0, 3)) #0: Libur, 1: Normal, 2: Ujian
        akhir_pekan = int(rng.integers(0, 2)) #0: Hari Kerja, 1: Akhir Pekan
        curah_hujan = round(float(rng.uniform(0.0, 40.0)), 1)

        c2 = info["base_c2"] if (musim != 0 or not info["is_campus_area"]) else max(2, info["base_c2"] - 3)
        c3 = info["jarak_c3"]

        if info["is_campus_area"]:
            base_c1 = {0: 18.0, 1: 58.0, 2: 92.0}[musim]
            base_c4 = {0: 1.5, 1: 3.0, 2: 4.6}[musim]
        else:
            base_c1 = {0: 62.0, 1: 55.0, 2: 68.0}[musim]
            base_c4 = {0: 2.5, 1: 2.5, 2: 3.2}[musim]

        c1_val = np.clip(base_c1 + (akhir_pekan * 6.0) + rng.normal(0, 4.5), 5.0, 100.0)
        c4_val = np.clip(np.round(base_c4 + (curah_hujan / 25.0) + rng.normal(0, 0.35)), 1, 5)

        rows.append({
            "nama_tps": alt_name,
            "id_klaster": info["id"],
            "musim_akademik": musim,
            "akhir_pekan": akhir_pekan,
            "curah_hujan_mm": curah_hujan,
            "C2": int(c2),
            "C3": float(c3),
            "C1": round(float(c1_val), 1),
            "C4": int(c4_val)
        })

    return pd.DataFrame(rows)

if __name__ == "__main__":
    print("=== CONTOH SKENARIO NORMAL ===")
    print(get_preset_scenarios()["Skenario Normal"])
    print("\n=== CONTOH 5 BARIS DATA LATIH AI ===")
    print(generate_ai_training_data(5))