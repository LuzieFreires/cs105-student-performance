"""Feature engineering shared by the notebook AND the app.

Why this lives in its own file:
joblib saves the pipeline, but for a custom function it only stores a
*reference* ("student_features.add_engineered_features"), not the code.
So the app must be able to `import student_features` too. Keeping the
function here guarantees the notebook and the app run exactly the same
transformation (requirement 4.1, "Model persistence").
"""
import pandas as pd

ENGINEERED_FEATURES = ["parent_edu", "total_alcohol", "any_failure", "support_count"]


def add_engineered_features(df: pd.DataFrame) -> pd.DataFrame:
    """Return a copy of df with 4 extra columns. Never changes the input."""
    out = df.copy()
    # Highest education of either parent (Medu and Fedu are strongly correlated, r = 0.65)
    out["parent_edu"] = out[["Medu", "Fedu"]].max(axis=1)
    # Workday + weekend alcohol use, 2..10 (Dalc and Walc are correlated, r = 0.62)
    out["total_alcohol"] = out["Dalc"] + out["Walc"]
    # 1 if the student has failed any class before (the fail rate jumps from 9% to 46%+)
    out["any_failure"] = (out["failures"] > 0).astype(int)
    # How many kinds of support the student gets: school, family, paid classes (0..3)
    out["support_count"] = (out[["schoolsup", "famsup", "paid"]] == "yes").sum(axis=1)
    return out
