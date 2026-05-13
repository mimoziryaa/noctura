import argparse
import json
from pathlib import Path

import numpy as np
import pandas as pd
import xgboost as xgb
from sklearn.metrics import accuracy_score, classification_report, f1_score
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder


FEATURES = [
    "heart_rate",
    "sleep_hours",
    "sleep_quality_score",
    "steps",
    "baseline_heart_rate",
    "hr_delta",
    "hr_ratio",
    "sleep_deficit",
    "activity_score",
]


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output-dir", default="models_manual")
    parser.add_argument("--samples-per-class", type=int, default=6000)
    parser.add_argument("--seed", type=int, default=42)
    return parser.parse_args()


def clamp(values, minimum, maximum):
    return np.clip(values, minimum, maximum)


def make_class_samples(label, count, rng):
    if label == "low":
        baseline = rng.normal(68, 6, count)
        heart_rate = rng.normal(67, 7, count)
        sleep_hours = rng.normal(8.3, 0.9, count)
        sleep_quality = rng.normal(0.93, 0.06, count)
        steps = rng.normal(11000, 3500, count)
    elif label == "medium":
        baseline = rng.normal(71, 7, count)
        heart_rate = rng.normal(84, 10, count)
        sleep_hours = rng.normal(6.0, 1.0, count)
        sleep_quality = rng.normal(0.75, 0.10, count)
        steps = rng.normal(5500, 2500, count)
    elif label == "high":
        baseline = rng.normal(73, 8, count)
        heart_rate = rng.normal(108, 13, count)
        sleep_hours = rng.normal(3.2, 1.2, count)
        sleep_quality = rng.normal(0.52, 0.11, count)
        steps = rng.normal(1800, 1600, count)
    else:
        raise ValueError(f"Unknown label: {label}")

    baseline = clamp(baseline, 50, 100)
    heart_rate = clamp(heart_rate, 45, 145)
    sleep_hours = clamp(sleep_hours, 0.5, 11)
    sleep_quality = clamp(sleep_quality, 0.30, 1.0)
    steps = clamp(steps, 0, 25000)

    hr_delta = heart_rate - baseline
    hr_ratio = heart_rate / baseline
    sleep_deficit = clamp(8.0 - sleep_hours, 0, 8)
    activity_score = clamp(steps / 10000, 0, 2.5)

    frame = pd.DataFrame(
        {
            "heart_rate": heart_rate,
            "sleep_hours": sleep_hours,
            "sleep_quality_score": sleep_quality,
            "steps": steps,
            "baseline_heart_rate": baseline,
            "hr_delta": hr_delta,
            "hr_ratio": hr_ratio,
            "sleep_deficit": sleep_deficit,
            "activity_score": activity_score,
            "label": label,
        }
    )

    return frame


def build_dataset(samples_per_class, seed):
    rng = np.random.default_rng(seed)
    frames = [
        make_class_samples("low", samples_per_class, rng),
        make_class_samples("medium", samples_per_class, rng),
        make_class_samples("high", samples_per_class, rng),
    ]
    dataset = pd.concat(frames, ignore_index=True)

    # A little noise makes the model less brittle and closer to manual input.
    noisy_indices = rng.choice(
        dataset.index,
        size=int(len(dataset) * 0.035),
        replace=False,
    )
    dataset.loc[noisy_indices, "label"] = rng.choice(
        ["low", "medium", "high"],
        size=len(noisy_indices),
    )

    return dataset.sample(frac=1, random_state=seed).reset_index(drop=True)


def main():
    args = parse_args()
    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    dataset = build_dataset(args.samples_per_class, args.seed)

    x = dataset[FEATURES].to_numpy(dtype=np.float32)
    raw_labels = dataset["label"].to_numpy()

    label_encoder = LabelEncoder()
    y = label_encoder.fit_transform(raw_labels)

    x_train, x_test, y_train, y_test = train_test_split(
        x,
        y,
        test_size=0.2,
        random_state=args.seed,
        stratify=y,
    )

    model = xgb.XGBClassifier(
        objective="multi:softprob",
        num_class=len(label_encoder.classes_),
        n_estimators=180,
        max_depth=4,
        learning_rate=0.05,
        subsample=0.9,
        colsample_bytree=0.9,
        eval_metric="mlogloss",
        random_state=args.seed,
    )
    model.fit(x_train, y_train)

    probabilities = model.predict_proba(x_test)
    predictions = probabilities.argmax(axis=1)

    metrics = {
        "accuracy": float(accuracy_score(y_test, predictions)),
        "f1_weighted": float(f1_score(y_test, predictions, average="weighted")),
        "classes": label_encoder.classes_.tolist(),
        "classification_report": classification_report(
            y_test,
            predictions,
            target_names=label_encoder.classes_,
            output_dict=True,
        ),
    }

    model.save_model(str(output_dir / "manual_xgboost_model.json"))
    dataset.to_csv(output_dir / "manual_training_data.csv", index=False)

    (output_dir / "manual_preprocessing.json").write_text(
        json.dumps(
            {
                "features": FEATURES,
                "classes": label_encoder.classes_.tolist(),
                "sleep_quality_mapping": {
                    "Плохое": 0.50,
                    "Среднее": 0.72,
                    "Хорошее": 0.88,
                    "Отличное": 0.97,
                },
            },
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )
    (output_dir / "manual_metrics.json").write_text(
        json.dumps(metrics, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )

    print("Manual stress model trained.")
    print(f"Output dir: {output_dir.resolve()}")
    print(json.dumps(metrics, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
