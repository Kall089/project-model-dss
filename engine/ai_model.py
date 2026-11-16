import numpy as np
import pandas as pd

from sklearn.ensemble import RandomForestRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import mean_absolute_error, r2_score

from data.scenarios import ALTERNATIVES, CRITERIA_CODES, generate_ai_training_data

FEATURE_COLS = ["id_klaster", "musim_akademik", "akhir_pekan", "curah_hujan_mm", "C2", "C3"]
TARGET_COLS = ["C1", "C4"]

def load_training_dataset(csv_file=None, n_dummy_samples: int = 600) -> pd.DataFrame:

    if csv_file is not None: 
        df = pd.read_csv(csv_file)
        missing = [c for c in FEATURE_COLS + TARGET_COLS if c not in df.columns]

        if missing:
            raise ValueError(f"Kolom berikut wajib ada di CSV Anda: {missing}" )
        return df
    return generate_ai_training_data(n_samples=n_dummy_samples)

def train_waste_ai(df: pd.DataFrame) -> dict: 
    x = df[FEATURE_COLS]
    y = df[TARGET_COLS]

    x_train, x_test, y_train, y_test = train_test_split(
        x, y, test_size=0.2, random_state=42
    )

    model = RandomForestRegressor(n_estimators=150, random_state=42)
    model.fit(x_train, y_train)

    y_pred = model.predict(x_test)

    return {
        "model": model,
        "mae_c1": float(mean_absolute_error(y_test["C1"], y_pred[:, 0])),
        "mae_c4": float(mean_absolute_error(y_test["C4"], y_pred[:, 1])),
        "r2_score": float(r2_score(y_test, y_pred)),
        "train_rows": len(x_train),
        "test_rows": len(x_test)
    }

def predict_daily_matrix(model: RandomForestRegressor, musim_akademik: int = 1, akhir_pekan: int = 0, curah_hujan_mm: float = 10.0) -> pd.DataFrame:
    input_rows = []
    index_names = []

    for alt_name, info in ALTERNATIVES.items():
        c2 = info["base_c2"] if (musim_akademik != 0 or not info["is_campus_area"]) else max(2, info["base_c2"] - 3)
        c3 = info["jarak_c3"]
        index_names.append(alt_name)
        input_rows.append({
            "id_klaster": info["id"],
            "musim_akademik": musim_akademik,
            "akhir_pekan": akhir_pekan,
            "curah_hujan_mm": curah_hujan_mm,
            "C2": c2,
            "C3": c3
        })

    x_today = pd.DataFrame(input_rows)[FEATURE_COLS]
    preds = model.predict(x_today)

    result_df = pd.DataFrame({
        "C1": np.round(np.clip(preds[:, 0], 0.0, 100.0), 1),
        "C2": x_today["C2"].values,
        "C3": x_today["C3"].values,
        "C4": np.round(np.clip(preds[:, 1], 1.0, 5.0)).astype(int),
    }, index=index_names)[CRITERIA_CODES]

    return result_df

if __name__ == "__main__":
    print("1. Memuat data latihan (dummy)...")
    df_train = load_training_dataset(n_dummy_samples=600)

    print("2. Melatih model ai random forest...")
    hasil_latih = train_waste_ai(df_train)
    print(f"  -> Akurasi R2 Score: {hasil_latih['r2_score']:.4f}")
    print(f"  -> Error rerata Volume (MAE C1) : ±{hasil_latih['mae_c1']:.2f}%")
    print(f"  -> Error rerata Macet (MAE C4)  : ±{hasil_latih['mae_c4']:.2f} poin")
    print(f"  -> Cek banyak x_train: : {hasil_latih['train_rows']}" )
    print(f"  -> Cek banyak x_test: : {hasil_latih['test_rows']}" )

    print("\n3. Hasil Prediksi AI untuk hari ini (Masa ujian, akhir pekan, hujan 25mm) : ")
    matriks_prediksi = predict_daily_matrix(
        hasil_latih["model"], musim_akademik=0, akhir_pekan=1, curah_hujan_mm=25.0
    )

    print(matriks_prediksi)

    