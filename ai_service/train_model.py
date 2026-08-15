"""Train the crime-report classification model.

Reads ``dataset.csv`` (description -> category), trains a TF-IDF + Decision
Tree pipeline, prints an evaluation report, and saves the fitted pipeline to
``model.pkl`` with joblib.

Usage:
    python train_model.py
"""

from __future__ import annotations

import os

import joblib
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics import classification_report
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.tree import DecisionTreeClassifier

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATASET_PATH = os.path.join(BASE_DIR, "dataset.csv")
MODEL_PATH = os.path.join(BASE_DIR, "model.pkl")


def build_pipeline() -> Pipeline:
    """TF-IDF features feeding a Decision Tree classifier."""
    return Pipeline(
        steps=[
            (
                "tfidf",
                TfidfVectorizer(
                    lowercase=True,
                    stop_words="english",
                    ngram_range=(1, 2),
                    min_df=1,
                ),
            ),
            (
                "clf",
                DecisionTreeClassifier(
                    max_depth=None,
                    min_samples_leaf=1,
                    random_state=42,
                ),
            ),
        ]
    )


def main() -> None:
    df = pd.read_csv(DATASET_PATH)
    df = df.dropna(subset=["description", "category"])
    x = df["description"].astype(str)
    y = df["category"].astype(str)

    # Small dataset: stratify so every class appears in train.
    x_train, x_test, y_train, y_test = train_test_split(
        x, y, test_size=0.25, random_state=42, stratify=y
    )

    pipeline = build_pipeline()
    pipeline.fit(x_train, y_train)

    print("=== Evaluation on held-out test set ===")
    predictions = pipeline.predict(x_test)
    print(classification_report(y_test, predictions, zero_division=0))

    # Refit on the full dataset before saving for best production accuracy.
    pipeline.fit(x, y)
    joblib.dump(pipeline, MODEL_PATH)
    print(f"Saved model to {MODEL_PATH}")
    print(f"Known categories: {sorted(set(y))}")


if __name__ == "__main__":
    main()
