import argparse
from pathlib import Path

import numpy as np
import pandas as pd


SEQUENCE_LENGTH = 60
ROLLING_BASELINE_MINUTES = 24 * 60


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--fitbit-dir", required=True)
    parser.add_argument("--output-dir", required=True)
    return parser.parse_args()


def load_fitbit_data(data_dir: Path):
    heart = pd.read_csv(data_dir / "heartrate_seconds_merged.csv")
    steps = pd.read_csv(data_dir / "minuteStepsNarrow_merged.csv")
    calories = pd.read_csv(data_dir / "minuteCaloriesNarrow_merged.csv")
    sleep = pd.read_csv(data_dir / "sleepDay_merged.csv")

    heart["Time"] = pd.to_datetime(heart["Time"], errors="coerce")
    steps["ActivityMinute"] = pd.to_datetime(steps["ActivityMinute"], errors="coerce")
    calories["ActivityMinute"] = pd.to_datetime(
        calories["ActivityMinute"], errors="coerce"
    )
    sleep["SleepDay"] = pd.to_datetime(sleep["SleepDay"], errors="coerce")

    heart = heart.dropna(subset=["Time"])
    steps = steps.dropna(subset=["ActivityMinute"])
    calories = calories.dropna(subset=["ActivityMinute"])
    sleep = sleep.dropna(subset=["SleepDay"])

    return heart, steps, calories, sleep


def aggregate_heart_to_minute(heart_df: pd.DataFrame) -> pd.DataFrame:
    heart = heart_df.rename(columns={"Time": "datetime", "Value": "hr"}).copy()
    heart["datetime"] = heart["datetime"].dt.floor("min")

    heart = (
        heart.groupby(["Id", "datetime"], as_index=False)
        .agg(
            hr=("hr", "mean"),
            hr_min=("hr", "min"),
            hr_max=("hr", "max"),
        )
        .sort_values(["Id", "datetime"])
    )

    return heart


def aggregate_minute_frame(
    frame: pd.DataFrame,
    datetime_column: str,
    value_column: str,
    output_name: str,
) -> pd.DataFrame:
    df = frame.rename(columns={datetime_column: "datetime", value_column: output_name}).copy()
    df["datetime"] = df["datetime"].dt.floor("min")

    df = (
        df.groupby(["Id", "datetime"], as_index=False)[output_name]
        .sum()
        .sort_values(["Id", "datetime"])
    )

    return df


def merge_timeseries(heart, steps, calories):
    heart_min = aggregate_heart_to_minute(heart)
    steps_min = aggregate_minute_frame(
        steps,
        datetime_column="ActivityMinute",
        value_column="Steps",
        output_name="steps",
    )
    calories_min = aggregate_minute_frame(
        calories,
        datetime_column="ActivityMinute",
        value_column="Calories",
        output_name="calories",
    )

    df = heart_min.merge(steps_min, on=["Id", "datetime"], how="left")
    df = df.merge(calories_min, on=["Id", "datetime"], how="left")

    df["steps"] = df["steps"].fillna(0)
    df["calories"] = df["calories"].fillna(0)
    df["date"] = df["datetime"].dt.date

    return df


def prepare_sleep(sleep_df):
    sleep = sleep_df.copy()
    sleep["date"] = sleep["SleepDay"].dt.date

    sleep = (
        sleep.groupby(["Id", "date"], as_index=False)
        .agg(
            TotalMinutesAsleep=("TotalMinutesAsleep", "sum"),
            TotalTimeInBed=("TotalTimeInBed", "sum"),
        )
        .sort_values(["Id", "date"])
    )

    sleep["sleep_duration"] = sleep["TotalMinutesAsleep"]
    sleep["sleep_efficiency"] = (
        sleep["TotalMinutesAsleep"] / sleep["TotalTimeInBed"]
    ).replace([np.inf, -np.inf], np.nan).fillna(0)

    return sleep[["Id", "date", "sleep_duration", "sleep_efficiency"]]


def reindex_user_to_minute_grid(user_df: pd.DataFrame) -> pd.DataFrame:
    user_df = user_df.sort_values("datetime").copy()
    full_index = pd.date_range(
        start=user_df["datetime"].min(),
        end=user_df["datetime"].max(),
        freq="min",
    )

    user_df = user_df.set_index("datetime").reindex(full_index)
    user_df.index.name = "datetime"
    user_df = user_df.reset_index()

    user_df["Id"] = user_df["Id"].ffill().bfill()
    user_df["hr"] = user_df["hr"].interpolate(limit_direction="both")
    user_df["hr_min"] = user_df["hr_min"].interpolate(limit_direction="both")
    user_df["hr_max"] = user_df["hr_max"].interpolate(limit_direction="both")
    user_df["steps"] = user_df["steps"].fillna(0)
    user_df["calories"] = user_df["calories"].fillna(0)
    user_df["date"] = user_df["datetime"].dt.date
    user_df["sleep_duration"] = user_df["sleep_duration"].ffill().fillna(0)
    user_df["sleep_efficiency"] = user_df["sleep_efficiency"].ffill().fillna(0)

    return user_df


def compute_hrv(hr_series: pd.Series) -> float:
    rr_ms = 60000.0 / hr_series.replace(0, np.nan)
    rr_ms = rr_ms.replace([np.inf, -np.inf], np.nan).dropna()

    if len(rr_ms) < 2:
        return 0.0

    rr_diff = rr_ms.diff().dropna()
    if rr_diff.empty:
        return 0.0

    rmssd = np.sqrt(np.mean(np.square(rr_diff)))
    return float(rmssd)


def generate_label(hr_mean, hrv, sleep_eff, hr_delta):
    if hr_delta > 15 and hrv < 35 and sleep_eff < 0.85:
        return "high"
    if hr_delta > 5 or sleep_eff < 0.90 or hrv < 50:
        return "medium"
    return "low"


def get_window_baseline(user_df: pd.DataFrame, start_idx: int) -> float:
    if start_idx == 0:
        return float(user_df["hr"].iloc[:SEQUENCE_LENGTH].mean())

    baseline_start = max(0, start_idx - ROLLING_BASELINE_MINUTES)
    baseline_window = user_df.iloc[baseline_start:start_idx]["hr"]

    if baseline_window.empty:
        return float(user_df["hr"].iloc[:start_idx].mean())

    return float(baseline_window.mean())


def build_samples(df):
    samples = []
    sequences = []
    meta = []

    sample_id = 0

    for user_id, raw_user_df in df.groupby("Id"):
        user_df = reindex_user_to_minute_grid(raw_user_df)

        for i in range(0, len(user_df) - SEQUENCE_LENGTH + 1, SEQUENCE_LENGTH):
            window = user_df.iloc[i:i + SEQUENCE_LENGTH]

            if len(window) != SEQUENCE_LENGTH:
                continue

            hr = window["hr"].to_numpy(dtype=np.float32)
            steps = window["steps"].to_numpy(dtype=np.float32)
            calories = window["calories"].to_numpy(dtype=np.float32)

            hrv = compute_hrv(window["hr"])
            hr_mean = float(np.mean(hr))
            hr_std = float(np.std(hr))

            baseline_hr = get_window_baseline(user_df, i)
            hr_delta = hr_mean - baseline_hr
            hr_ratio = hr_mean / baseline_hr if baseline_hr > 0 else 0.0

            sleep_duration = float(window["sleep_duration"].iloc[0])
            sleep_eff = float(window["sleep_efficiency"].iloc[0])

            aggregate = {
                "sample_id": sample_id,
                "user_id": user_id,
                "resting_hr": float(np.min(hr)),
                "hrv": float(hrv),
                "sleep_duration": sleep_duration,
                "sleep_quality_score": sleep_eff,
                "steps": float(np.sum(steps)),
                "calories": float(np.sum(calories)),
                "avg_hr_24h": hr_mean,
                "std_hr_24h": hr_std,
                "day_night_hr_delta": float(np.max(hr) - np.min(hr)),
                "hr_baseline": baseline_hr,
                "hr_delta": float(hr_delta),
                "hr_ratio": float(hr_ratio),
            }

            label = generate_label(hr_mean, hrv, sleep_eff, hr_delta)

            samples.append({**aggregate, "label": label})

            sequence = np.stack([hr, steps, calories], axis=1)
            sequences.append(sequence)

            meta.append(
                {
                    "sample_id": sample_id,
                    "user_id": user_id,
                    "label": label,
                }
            )

            sample_id += 1

    return pd.DataFrame(samples), np.array(sequences, dtype=np.float32), pd.DataFrame(meta)


def main():
    args = parse_args()

    fitbit_dir = Path(args.fitbit_dir)
    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    heart, steps, calories, sleep = load_fitbit_data(fitbit_dir)

    df = merge_timeseries(heart, steps, calories)
    sleep_prepared = prepare_sleep(sleep)

    df = df.merge(
        sleep_prepared,
        on=["Id", "date"],
        how="left",
    )

    df["sleep_duration"] = df["sleep_duration"].fillna(0)
    df["sleep_efficiency"] = df["sleep_efficiency"].fillna(0)

    aggregate_df, sequences, meta_df = build_samples(df)

    aggregate_df.to_csv(output_dir / "aggregate.csv", index=False)
    np.save(output_dir / "sequence_features.npy", sequences)
    meta_df.to_csv(output_dir / "sequence_meta.csv", index=False)

    print("Done")
    print(f"Samples: {len(aggregate_df)}")
    print(f"Sequence shape: {sequences.shape}")
    print("Label distribution:")
    print(aggregate_df["label"].value_counts(dropna=False))


if __name__ == "__main__":
    main()
