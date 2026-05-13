from __future__ import annotations

import json
from pathlib import Path
from typing import Literal

import numpy as np
import xgboost as xgb
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field


PROJECT_ROOT = Path(__file__).resolve().parents[1]

FULL_MODEL_DIR = PROJECT_ROOT / "models"
FULL_XGBOOST_MODEL_PATH = FULL_MODEL_DIR / "xgboost_model.json"
FULL_PREPROCESSING_PATH = FULL_MODEL_DIR / "preprocessing.json"
FULL_ENSEMBLE_CONFIG_PATH = FULL_MODEL_DIR / "ensemble_config.json"

MANUAL_MODEL_DIR = PROJECT_ROOT / "models_manual"
MANUAL_XGBOOST_MODEL_PATH = MANUAL_MODEL_DIR / "manual_xgboost_model.json"
MANUAL_PREPROCESSING_PATH = MANUAL_MODEL_DIR / "manual_preprocessing.json"


def _load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


full_preprocessing = _load_json(FULL_PREPROCESSING_PATH)
full_ensemble_config = _load_json(FULL_ENSEMBLE_CONFIG_PATH)
manual_preprocessing = _load_json(MANUAL_PREPROCESSING_PATH)

FULL_FEATURES: list[str] = full_preprocessing["aggregate_features"]
FULL_IMPUTER_DEFAULTS: dict[str, float] = dict(
    zip(FULL_FEATURES, full_preprocessing["imputer_statistics"])
)
FULL_CLASS_NAMES: list[str] = full_ensemble_config["classes"]

MANUAL_FEATURES: list[str] = manual_preprocessing["features"]
MANUAL_CLASS_NAMES: list[str] = manual_preprocessing["classes"]

full_xgboost_model = xgb.XGBClassifier()
full_xgboost_model.load_model(str(FULL_XGBOOST_MODEL_PATH))

manual_xgboost_model = xgb.XGBClassifier()
manual_xgboost_model.load_model(str(MANUAL_XGBOOST_MODEL_PATH))


class StressRequest(BaseModel):
    heartRate: float = Field(..., ge=30, le=220)
    sleepHours: float = Field(..., ge=0, le=24)
    sleepQuality: str
    steps: float = Field(..., ge=0)

    hrv: float | None = Field(default=None, ge=0)
    calories: float | None = Field(default=None, ge=0)
    restingHeartRate: float | None = Field(default=None, ge=30, le=220)
    avgHeartRate24h: float | None = Field(default=None, ge=30, le=220)
    stdHeartRate24h: float | None = Field(default=None, ge=0)
    dayNightHeartRateDelta: float | None = Field(default=None, ge=0)
    baselineHeartRate: float | None = Field(default=None, ge=30, le=220)


class StressResponse(BaseModel):
    stressPercent: int
    level: Literal["low", "medium", "high"]
    lowProbability: float
    mediumProbability: float
    highProbability: float
    predictedClass: str
    modelType: Literal["manual", "full"]
    features: dict[str, float]


app = FastAPI(
    title="Stress Prediction API",
    description="XGBoost API for manual and full stress classification.",
    version="1.1.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _sleep_quality_score(value: str) -> float:
    normalized = value.strip().lower()

    if normalized in {"\u043f\u043b\u043e\u0445\u043e\u0435", "bad", "poor"}:
        return 0.50
    if normalized in {"\u0441\u0440\u0435\u0434\u043d\u0435\u0435", "medium", "average", "normal"}:
        return 0.72
    if normalized in {"\u0445\u043e\u0440\u043e\u0448\u0435\u0435", "good"}:
        return 0.88
    if normalized in {"\u043e\u0442\u043b\u0438\u0447\u043d\u043e\u0435", "excellent", "great"}:
        return 0.97

    return 0.72


def _build_manual_features(request: StressRequest) -> dict[str, float]:
    baseline_hr = request.baselineHeartRate or 72.0
    heart_rate = request.heartRate
    sleep_quality_score = _sleep_quality_score(request.sleepQuality)

    hr_delta = heart_rate - baseline_hr
    hr_ratio = heart_rate / baseline_hr if baseline_hr > 0 else 1.0
    sleep_deficit = float(np.clip(8.0 - request.sleepHours, 0.0, 8.0))
    activity_score = float(np.clip(request.steps / 10000.0, 0.0, 2.5))

    features = {
        "heart_rate": float(heart_rate),
        "sleep_hours": float(request.sleepHours),
        "sleep_quality_score": float(sleep_quality_score),
        "steps": float(request.steps),
        "baseline_heart_rate": float(baseline_hr),
        "hr_delta": float(hr_delta),
        "hr_ratio": float(hr_ratio),
        "sleep_deficit": float(sleep_deficit),
        "activity_score": float(activity_score),
    }

    return {feature: float(features[feature]) for feature in MANUAL_FEATURES}


def _build_full_features(request: StressRequest) -> dict[str, float]:
    features = dict(FULL_IMPUTER_DEFAULTS)

    baseline_hr = request.baselineHeartRate or FULL_IMPUTER_DEFAULTS["hr_baseline"]
    avg_hr = request.avgHeartRate24h or request.heartRate
    resting_hr = request.restingHeartRate or min(request.heartRate, avg_hr)
    hr_delta = avg_hr - baseline_hr
    hr_ratio = avg_hr / baseline_hr if baseline_hr > 0 else FULL_IMPUTER_DEFAULTS["hr_ratio"]
    hourly_steps = request.steps / 16.0

    estimated_calories = request.calories
    if estimated_calories is None:
        estimated_calories = 45.0 + (hourly_steps * 0.04)

    features.update(
        {
            "resting_hr": float(resting_hr),
            "hrv": float(request.hrv or FULL_IMPUTER_DEFAULTS["hrv"]),
            "sleep_duration": float(request.sleepHours * 60.0),
            "sleep_quality_score": float(_sleep_quality_score(request.sleepQuality)),
            "steps": float(hourly_steps),
            "calories": float(estimated_calories),
            "avg_hr_24h": float(avg_hr),
            "std_hr_24h": float(
                request.stdHeartRate24h
                if request.stdHeartRate24h is not None
                else max(3.0, abs(hr_delta) * 0.35)
            ),
            "day_night_hr_delta": float(
                request.dayNightHeartRateDelta
                if request.dayNightHeartRateDelta is not None
                else max(8.0, abs(hr_delta) * 1.8)
            ),
            "hr_baseline": float(baseline_hr),
            "hr_delta": float(hr_delta),
            "hr_ratio": float(hr_ratio),
        }
    )

    return {feature: float(features[feature]) for feature in FULL_FEATURES}


def _probabilities_by_class(
    probabilities: np.ndarray,
    class_names: list[str],
) -> dict[str, float]:
    return {
        class_name: float(probabilities[index])
        for index, class_name in enumerate(class_names)
    }


def _stress_percent(probabilities: dict[str, float]) -> int:
    expected_score = (
        probabilities.get("low", 0.0) * 20.0
        + probabilities.get("medium", 0.0) * 55.0
        + probabilities.get("high", 0.0) * 85.0
    )
    return int(round(np.clip(expected_score, 1.0, 99.0)))


def _predict(
    *,
    model: xgb.XGBClassifier,
    class_names: list[str],
    feature_names: list[str],
    features: dict[str, float],
    model_type: Literal["manual", "full"],
) -> StressResponse:
    x = np.array(
        [[features[feature] for feature in feature_names]],
        dtype=np.float32,
    )

    probabilities_raw = model.predict_proba(x)[0]
    probabilities = _probabilities_by_class(probabilities_raw, class_names)
    predicted_class = max(probabilities, key=probabilities.get)

    return StressResponse(
        stressPercent=_stress_percent(probabilities),
        level=predicted_class,
        lowProbability=probabilities.get("low", 0.0),
        mediumProbability=probabilities.get("medium", 0.0),
        highProbability=probabilities.get("high", 0.0),
        predictedClass=predicted_class,
        modelType=model_type,
        features=features,
    )


@app.get("/")
def root() -> dict[str, str]:
    return {
        "status": "ok",
        "message": "Stress API is running. Use POST /predict-stress/manual.",
    }


@app.get("/health")
def health() -> dict[str, str]:
    return {
        "status": "ok",
        "fullModel": str(FULL_XGBOOST_MODEL_PATH),
        "manualModel": str(MANUAL_XGBOOST_MODEL_PATH),
    }


@app.get("/predict-stress")
def predict_stress_help() -> dict:
    return {
        "message": "Use POST /predict-stress/manual for manual input or POST /predict-stress/full for wearable features.",
        "example": {
            "heartRate": 72,
            "sleepHours": 7,
            "sleepQuality": "\u041e\u0442\u043b\u0438\u0447\u043d\u043e\u0435",
            "steps": 15500,
        },
    }


@app.post("/predict-stress/manual", response_model=StressResponse)
def predict_manual_stress(request: StressRequest) -> StressResponse:
    features = _build_manual_features(request)
    return _predict(
        model=manual_xgboost_model,
        class_names=MANUAL_CLASS_NAMES,
        feature_names=MANUAL_FEATURES,
        features=features,
        model_type="manual",
    )


@app.post("/predict-stress/full", response_model=StressResponse)
def predict_full_stress(request: StressRequest) -> StressResponse:
    features = _build_full_features(request)
    return _predict(
        model=full_xgboost_model,
        class_names=FULL_CLASS_NAMES,
        feature_names=FULL_FEATURES,
        features=features,
        model_type="full",
    )


@app.post("/predict-stress", response_model=StressResponse)
def predict_stress(request: StressRequest) -> StressResponse:
    return predict_manual_stress(request)
