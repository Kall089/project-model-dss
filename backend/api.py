from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from data.scenarios import ALTERNATIVES
from engine.ai_model import (
    load_training_dataset,
    predict_daily_matrix,
    train_waste_ai
)

app = FastAPI( 
    title="Jatinangor Smart Waste AI API",
    description="Backend RandomForestRegressor untuk aplikasi Flutter DSS AHP-TOPSIS"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"]
)

df_train = load_training_dataset(n_dummy_samples=600)
MODEL_BUNDLE = train_waste_ai(df_train)

class PredictRequest(BaseModel):
    musim_akademik:int = 1
    akhir_pekan: int = 0
    curah_hujan_mm: float = 10.0
    only_core_three: bool = True

@app.get("/status")
def get_status():
    return {
        "status": "online",
        "r2_score": round(MODEL_BUNDLE["r2_score"], 4),
        "mae_c1": round(MODEL_BUNDLE["mae_c1"], 2),
        "mae_c4": round(MODEL_BUNDLE["mae_c4"], 2),
        "train_rows": MODEL_BUNDLE["train_rows"],
        "test_rows": MODEL_BUNDLE["test_rows"]
    }

@app.post("/predict")
def predict_tps(req: PredictRequest):
    df_pred = predict_daily_matrix(
        MODEL_BUNDLE["model"],
        musim_akademik=req.musim_akademik,
        akhir_pekan=req.akhir_pekan,
        curah_hujan_mm=req.curah_hujan_mm
    )

    alternatives = []

    for full_name, row in df_pred.iterrows():
        parts = full_name.split(" - ", 1)
        code = parts[0]
        short_name = parts[1] if len(parts) > 1 else full_name
        info = ALTERNATIVES[full_name]

        alternatives.append({
            "id": code, 
            "name": short_name,
            "description": info["deskripsi"],
            "is_campus_area": bool(info["is_campus_area"]),
            "c1_volume": float(row["C1"]),
            "c2_density": float(row["C2"]),
            "c3_distance": float(row["C3"]),
            "c4_congestion": float(row["C4"])
        })

    if req.only_core_three:
        alternatives = alternatives[:3]

    return {
        "metrics": {
            "r2_score": round(MODEL_BUNDLE["r2_score"], 4),
            "mae_c1": round(MODEL_BUNDLE["mae_c1"], 2),
            "mae_c4": round(MODEL_BUNDLE["mae_c4"], 2)
        },
       "alternatives": alternatives
    }

