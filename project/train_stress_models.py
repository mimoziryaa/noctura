import argparse
import json
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
import pandas as pd
import tensorflow as tf
import xgboost as xgb
from imblearn.over_sampling import SMOTE
from sklearn.impute import SimpleImputer
from sklearn.metrics import (
    accuracy_score,
    cohen_kappa_score,
    f1_score,
    roc_auc_score,
)
from sklearn.model_selection import GroupShuffleSplit
from sklearn.preprocessing import LabelEncoder
from sklearn.utils.class_weight import compute_class_weight


AGGREGATE_FEATURES = [
    "resting_hr",
    "hrv",
    "sleep_duration",
    "sleep_quality_score",
    "steps",
    "calories",
    "avg_hr_24h",
    "std_hr_24h",
    "day_night_hr_delta",
    "hr_baseline",
    "hr_delta",
    "hr_ratio",
]


@dataclass
class SplitData:
    aggregate_x: np.ndarray
    sequence_x: np.ndarray
    labels: np.ndarray
    user_ids: np.ndarray
    sample_ids: np.ndarray


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--aggregate-csv", required=True)
    parser.add_argument("--sequence-npy", required=True)
    parser.add_argument("--sequence-meta", required=True)
    parser.add_argument("--output-dir", required=True)
    parser.add_argument("--epochs", type=int, default=50)
    parser.add_argument("--batch-size", type=int, default=32)
    parser.add_argument("--seed", type=int, default=42)
    return parser.parse_args()


def set_seed(seed: int) -> None:
    np.random.seed(seed)
    tf.random.set_seed(seed)


def ensure_required_columns(
    frame: pd.DataFrame,
    required: List[str],
    name: str,
) -> None:
    missing = [column for column in required if column not in frame.columns]
    if missing:
        raise ValueError(f"{name} is missing required columns: {missing}")


def load_data(
    aggregate_csv: str,
    sequence_npy: str,
    sequence_meta_csv: str,
) -> Tuple[pd.DataFrame, np.ndarray, pd.DataFrame]:
    aggregate = pd.read_csv(aggregate_csv)
    sequence_x = np.load(sequence_npy)
    sequence_meta = pd.read_csv(sequence_meta_csv)

    ensure_required_columns(
        aggregate,
        ["sample_id", "user_id", "label", *AGGREGATE_FEATURES],
        "aggregate.csv",
    )
    ensure_required_columns(
        sequence_meta,
        ["sample_id", "user_id", "label"],
        "sequence_meta.csv",
    )

    if len(sequence_meta) != len(sequence_x):
        raise ValueError(
            "sequence_meta.csv and sequence_features.npy have different lengths"
        )

    if sequence_x.ndim != 3:
        raise ValueError(
            f"sequence_features.npy must be 3D, got shape {sequence_x.shape}"
        )

    return aggregate, sequence_x, sequence_meta


def align_modalities(
    aggregate: pd.DataFrame,
    sequence_x: np.ndarray,
    sequence_meta: pd.DataFrame,
) -> Tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    sequence_frame = sequence_meta.copy()
    sequence_frame["sequence_index"] = np.arange(len(sequence_frame))

    merged = aggregate.merge(
        sequence_frame[["sample_id", "user_id", "label", "sequence_index"]],
        on=["sample_id", "user_id", "label"],
        how="inner",
    )

    if merged.empty:
        raise ValueError("No matching rows between aggregate and sequence metadata")

    aggregate_x = merged[AGGREGATE_FEATURES].to_numpy(dtype=np.float32)
    sequence_indices = merged["sequence_index"].to_numpy(dtype=np.int64)
    aligned_sequence_x = sequence_x[sequence_indices].astype(np.float32)
    labels = merged["label"].to_numpy()
    user_ids = merged["user_id"].to_numpy()
    sample_ids = merged["sample_id"].to_numpy()

    return aggregate_x, aligned_sequence_x, labels, user_ids, sample_ids


def grouped_split(
    aggregate_x: np.ndarray,
    sequence_x: np.ndarray,
    labels: np.ndarray,
    user_ids: np.ndarray,
    sample_ids: np.ndarray,
    seed: int,
) -> Tuple[SplitData, SplitData, SplitData]:
    outer_split = GroupShuffleSplit(n_splits=1, test_size=0.2, random_state=seed)
    train_val_idx, test_idx = next(
        outer_split.split(aggregate_x, labels, groups=user_ids)
    )

    inner_split = GroupShuffleSplit(n_splits=1, test_size=0.2, random_state=seed + 1)
    inner_train_idx, inner_val_idx = next(
        inner_split.split(
            aggregate_x[train_val_idx],
            labels[train_val_idx],
            groups=user_ids[train_val_idx],
        )
    )

    train_idx = train_val_idx[inner_train_idx]
    val_idx = train_val_idx[inner_val_idx]

    def build(indices: np.ndarray) -> SplitData:
        return SplitData(
            aggregate_x=aggregate_x[indices],
            sequence_x=sequence_x[indices],
            labels=labels[indices],
            user_ids=user_ids[indices],
            sample_ids=sample_ids[indices],
        )

    return build(train_idx), build(val_idx), build(test_idx)


def normalize_sequences(
    train_x: np.ndarray,
    val_x: np.ndarray,
    test_x: np.ndarray,
) -> Tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    mean = train_x.mean(axis=(0, 1), keepdims=True)
    std = train_x.std(axis=(0, 1), keepdims=True)
    std = np.where(std < 1e-6, 1.0, std)

    train_norm = (train_x - mean) / std
    val_norm = (val_x - mean) / std
    test_norm = (test_x - mean) / std

    return (
        train_norm.astype(np.float32),
        val_norm.astype(np.float32),
        test_norm.astype(np.float32),
        mean.reshape(-1),
        std.reshape(-1),
    )


def build_lstm(input_shape: Tuple[int, int], num_classes: int) -> tf.keras.Model:
    model = tf.keras.Sequential(
        [
            tf.keras.layers.Input(shape=input_shape),
            tf.keras.layers.LSTM(64, return_sequences=True),
            tf.keras.layers.Dropout(0.3),
            tf.keras.layers.LSTM(32),
            tf.keras.layers.Dropout(0.3),
            tf.keras.layers.Dense(32, activation="relu"),
            tf.keras.layers.Dense(num_classes, activation="softmax"),
        ]
    )

    model.compile(
        optimizer=tf.keras.optimizers.Adam(),
        loss="sparse_categorical_crossentropy",
        metrics=["accuracy"],
    )
    return model


def safe_multiclass_roc_auc(
    y_true: np.ndarray,
    probabilities: np.ndarray,
) -> float | None:
    present_classes = np.unique(y_true)
    num_classes = probabilities.shape[1]

    if len(present_classes) < 2:
        return None

    one_hot = np.eye(num_classes)[y_true]

    try:
        return float(
            roc_auc_score(
                one_hot,
                probabilities,
                multi_class="ovr",
                average="weighted",
            )
        )
    except ValueError:
        return None


def compute_metrics(y_true: np.ndarray, probabilities: np.ndarray) -> Dict[str, float | None]:
    predictions = probabilities.argmax(axis=1)

    return {
        "accuracy": float(accuracy_score(y_true, predictions)),
        "f1_weighted": float(f1_score(y_true, predictions, average="weighted")),
        "roc_auc_weighted_ovr": safe_multiclass_roc_auc(y_true, probabilities),
        "cohen_kappa": float(cohen_kappa_score(y_true, predictions)),
    }


def grid_search_ensemble_weight(
    y_true: np.ndarray,
    xgb_prob: np.ndarray,
    lstm_prob: np.ndarray,
) -> Tuple[float, Dict[str, float | None]]:
    best_weight = 0.5
    best_score = -1.0
    best_metrics: Dict[str, float | None] = {}

    for xgb_weight in np.linspace(0.0, 1.0, 21):
        lstm_weight = 1.0 - xgb_weight
        probabilities = (xgb_prob * xgb_weight) + (lstm_prob * lstm_weight)
        metrics = compute_metrics(y_true, probabilities)

        if metrics["f1_weighted"] > best_score:
            best_score = metrics["f1_weighted"]
            best_weight = float(xgb_weight)
            best_metrics = metrics

    return best_weight, best_metrics


def save_json(path: Path, payload: Dict) -> None:
    path.write_text(
        json.dumps(payload, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )


def maybe_apply_smote(
    x: np.ndarray,
    y: np.ndarray,
    seed: int,
) -> Tuple[np.ndarray, np.ndarray, Dict[str, int]]:
    class_counts = np.bincount(y)
    non_zero_counts = class_counts[class_counts > 0]

    if len(non_zero_counts) < 2:
        return x, y, {"used": 0, "k_neighbors": 0}

    min_class_count = int(non_zero_counts.min())

    if min_class_count < 2:
        return x, y, {"used": 0, "k_neighbors": 0}

    k_neighbors = min(5, min_class_count - 1)
    smote = SMOTE(random_state=seed, k_neighbors=k_neighbors)
    x_balanced, y_balanced = smote.fit_resample(x, y)
    return x_balanced, y_balanced, {"used": 1, "k_neighbors": k_neighbors}


def build_class_weights(y: np.ndarray) -> Dict[int, float]:
    classes = np.unique(y)
    weights = compute_class_weight(
        class_weight="balanced",
        classes=classes,
        y=y,
    )
    return {int(cls): float(weight) for cls, weight in zip(classes, weights)}


def main() -> None:
    args = parse_args()
    set_seed(args.seed)

    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    aggregate, raw_sequence_x, sequence_meta = load_data(
        args.aggregate_csv,
        args.sequence_npy,
        args.sequence_meta,
    )

    aggregate_x, sequence_x, raw_labels, user_ids, sample_ids = align_modalities(
        aggregate,
        raw_sequence_x,
        sequence_meta,
    )

    label_encoder = LabelEncoder()
    labels = label_encoder.fit_transform(raw_labels)
    class_names = label_encoder.classes_.tolist()

    train, val, test = grouped_split(
        aggregate_x,
        sequence_x,
        labels,
        user_ids,
        sample_ids,
        args.seed,
    )

    imputer = SimpleImputer(strategy="median")
    train_agg = imputer.fit_transform(train.aggregate_x)
    val_agg = imputer.transform(val.aggregate_x)
    test_agg = imputer.transform(test.aggregate_x)

    (
        train_seq,
        val_seq,
        test_seq,
        sequence_mean,
        sequence_std,
    ) = normalize_sequences(
        train.sequence_x,
        val.sequence_x,
        test.sequence_x,
    )

    train_agg_balanced, train_labels_balanced, smote_info = maybe_apply_smote(
        train_agg,
        train.labels,
        args.seed,
    )

    xgb_model = xgb.XGBClassifier(
        objective="multi:softprob",
        num_class=len(class_names),
        n_estimators=300,
        max_depth=5,
        learning_rate=0.05,
        subsample=0.9,
        colsample_bytree=0.9,
        eval_metric="mlogloss",
        random_state=args.seed,
    )
    xgb_model.fit(train_agg_balanced, train_labels_balanced)

    xgb_val_prob = xgb_model.predict_proba(val_agg)
    xgb_test_prob = xgb_model.predict_proba(test_agg)

    lstm_model = build_lstm(
        input_shape=(train_seq.shape[1], train_seq.shape[2]),
        num_classes=len(class_names),
    )

    callbacks = [
        tf.keras.callbacks.EarlyStopping(
            monitor="val_loss",
            patience=8,
            restore_best_weights=True,
        ),
        tf.keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss",
            factor=0.5,
            patience=4,
            min_lr=1e-5,
        ),
    ]

    class_weights = build_class_weights(train.labels)

    lstm_model.fit(
        train_seq,
        train.labels,
        validation_data=(val_seq, val.labels),
        epochs=args.epochs,
        batch_size=args.batch_size,
        verbose=1,
        callbacks=callbacks,
        class_weight=class_weights,
    )

    lstm_val_prob = lstm_model.predict(val_seq, verbose=0)
    lstm_test_prob = lstm_model.predict(test_seq, verbose=0)

    xgb_weight, val_ensemble_metrics = grid_search_ensemble_weight(
        val.labels,
        xgb_val_prob,
        lstm_val_prob,
    )
    lstm_weight = 1.0 - xgb_weight

    ensemble_test_prob = (xgb_test_prob * xgb_weight) + (lstm_test_prob * lstm_weight)

    metrics = {
        "xgboost_validation": compute_metrics(val.labels, xgb_val_prob),
        "lstm_validation": compute_metrics(val.labels, lstm_val_prob),
        "ensemble_validation": val_ensemble_metrics,
        "xgboost_test": compute_metrics(test.labels, xgb_test_prob),
        "lstm_test": compute_metrics(test.labels, lstm_test_prob),
        "ensemble_test": compute_metrics(test.labels, ensemble_test_prob),
    }

    xgb_model.save_model(str(output_dir / "xgboost_model.json"))
    lstm_model.save(output_dir / "lstm_model.keras")

    save_json(
        output_dir / "ensemble_config.json",
        {
            "classes": class_names,
            "aggregate_features": AGGREGATE_FEATURES,
            "xgboost_weight": xgb_weight,
            "lstm_weight": lstm_weight,
        },
    )

    save_json(
        output_dir / "preprocessing.json",
        {
            "aggregate_features": AGGREGATE_FEATURES,
            "imputer_statistics": imputer.statistics_.tolist(),
            "sequence_shape": list(train_seq.shape[1:]),
            "sequence_mean": sequence_mean.tolist(),
            "sequence_std": sequence_std.tolist(),
        },
    )

    save_json(
        output_dir / "training_info.json",
        {
            "class_names": class_names,
            "train_class_counts": {
                class_names[i]: int((train.labels == i).sum())
                for i in range(len(class_names))
            },
            "val_class_counts": {
                class_names[i]: int((val.labels == i).sum())
                for i in range(len(class_names))
            },
            "test_class_counts": {
                class_names[i]: int((test.labels == i).sum())
                for i in range(len(class_names))
            },
            "lstm_class_weights": class_weights,
            "smote": smote_info,
        },
    )

    save_json(output_dir / "metrics.json", metrics)

    try:
        converter = tf.lite.TFLiteConverter.from_keras_model(lstm_model)
        converter.optimizations = [tf.lite.Optimize.DEFAULT]
        converter.target_spec.supported_ops = [
            tf.lite.OpsSet.TFLITE_BUILTINS,
            tf.lite.OpsSet.SELECT_TF_OPS,
        ]
        converter._experimental_lower_tensor_list_ops = False

        tflite_model = converter.convert()
        (output_dir / "lstm_model.tflite").write_bytes(tflite_model)
        print("TFLite export complete.")
    except Exception as error:
        print(f"TFLite export failed: {error}")

    print("Training complete.")
    print(json.dumps(metrics, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
