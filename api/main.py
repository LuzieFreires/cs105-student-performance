"""Student pass/fail prediction API (CS 105 final project).

Loads the exact pipeline saved by the notebook (models/final_pipeline.joblib), so
the mobile app gets the same feature engineering, imputation, scaling, encoding
and model that were evaluated in the notebook.

Run locally:   uvicorn api.main:app --reload        (from the repository root)
Endpoints:     GET /health   GET /model-info   POST /predict   GET /docs
"""
import json
import logging
import sys
from pathlib import Path
from typing import Literal

import joblib
import pandas as pd
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))  # the pipeline needs student_features.add_engineered_features

log = logging.getLogger("student-api")
PIPELINE = joblib.load(ROOT / "models" / "final_pipeline.joblib")
META = json.loads((ROOT / "models" / "model_metadata.json").read_text(encoding="utf-8"))
THRESHOLD = float(META["decision_threshold"])
INPUT_COLUMNS = META["input_columns"]
# Typical training-set student (median / most common value); numeric codes rounded to whole numbers
BASELINE = {k: int(round(v)) if isinstance(v, float) else v for k, v in META["baseline_values"].items()}

DISCLAIMER = ("For educational purposes only. The model was trained on public data from two "
              "Portuguese schools (2005-2006) and must not be used for real academic decisions.")

# Plain-language names for the explanation shown in the app
LABELS = {
    "school": "School", "sex": "Sex", "age": "Age", "address": "Home address (urban/rural)",
    "famsize": "Family size", "Pstatus": "Parents living together", "Medu": "Mother's education",
    "Fedu": "Father's education", "Mjob": "Mother's job", "Fjob": "Father's job",
    "reason": "Reason for choosing the school", "guardian": "Guardian", "traveltime": "Travel time to school",
    "studytime": "Weekly study time", "failures": "Past class failures", "schoolsup": "Extra school support",
    "famsup": "Family educational support", "paid": "Extra paid classes", "activities": "Extra-curricular activities",
    "nursery": "Attended nursery school", "higher": "Wants higher education", "internet": "Internet at home",
    "romantic": "In a romantic relationship", "famrel": "Family relationship quality", "freetime": "Free time after school",
    "goout": "Going out with friends", "Dalc": "Workday alcohol use", "Walc": "Weekend alcohol use",
    "health": "Health status", "absences": "School absences",
}

YesNo = Literal["yes", "no"]
Job = Literal["teacher", "health", "services", "at_home", "other"]


class StudentInput(BaseModel):
    """One student. Ranges come from the dataset's data dictionary (student.txt)."""
    model_config = ConfigDict(extra="forbid")  # reject unknown fields instead of silently ignoring them

    school: Literal["GP", "MS"]
    sex: Literal["F", "M"]
    age: int = Field(ge=15, le=22)
    address: Literal["U", "R"]
    famsize: Literal["LE3", "GT3"]
    Pstatus: Literal["T", "A"]
    Medu: int = Field(ge=0, le=4)
    Fedu: int = Field(ge=0, le=4)
    Mjob: Job
    Fjob: Job
    reason: Literal["home", "reputation", "course", "other"]
    guardian: Literal["mother", "father", "other"]
    traveltime: int = Field(ge=1, le=4)
    studytime: int = Field(ge=1, le=4)
    failures: int = Field(ge=0, le=4)
    schoolsup: YesNo
    famsup: YesNo
    paid: YesNo
    activities: YesNo
    nursery: YesNo
    higher: YesNo
    internet: YesNo
    romantic: YesNo
    famrel: int = Field(ge=1, le=5)
    freetime: int = Field(ge=1, le=5)
    goout: int = Field(ge=1, le=5)
    Dalc: int = Field(ge=1, le=5)
    Walc: int = Field(ge=1, le=5)
    health: int = Field(ge=1, le=5)
    absences: int = Field(ge=0, le=93)


app = FastAPI(title="Student Pass/Fail Early Warning API", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


@app.exception_handler(RequestValidationError)
async def friendly_validation_error(request: Request, exc: RequestValidationError):
    """Turn pydantic errors into short messages the app can show (no stack traces)."""
    details = []
    for err in exc.errors():
        field = str(err["loc"][-1]) if err.get("loc") else "input"
        details.append({"field": field, "label": LABELS.get(field, field), "message": err["msg"]})
    return JSONResponse(status_code=422, content={"error": "Some inputs are missing or out of range.",
                                                  "details": details})


@app.exception_handler(Exception)
async def friendly_server_error(request: Request, exc: Exception):
    log.exception("Unhandled error")  # full trace goes to the server log only
    return JSONResponse(status_code=500, content={"error": "Something went wrong on the server. Please try again."})


def risk_level(p: float) -> str:
    if p >= 0.70:
        return "very high"
    if p >= THRESHOLD:
        return "high"
    if p >= 0.30:
        return "moderate"
    return "low"


# Engineered / related columns are grouped so the explanation talks about things a teacher entered
GROUPS = {"Medu": "parents_edu", "Fedu": "parents_edu", "parent_edu": "parents_edu",
          "Dalc": "alcohol", "Walc": "alcohol", "total_alcohol": "alcohol",
          "failures": "failures", "any_failure": "failures",
          "schoolsup": "support", "famsup": "support", "paid": "support", "support_count": "support"}
GROUP_LABELS = {"parents_edu": "Parents' education", "alcohol": "Alcohol use",
                "failures": "Past class failures", "support": "Support received (school / family / paid classes)"}
GROUP_COLUMNS = {"parents_edu": ["Medu", "Fedu"], "alcohol": ["Dalc", "Walc"], "failures": ["failures"],
                 "support": ["schoolsup", "famsup", "paid"]}

# Map every model input column (after one-hot encoding) back to the form field it came from
_PRE_NAMES = PIPELINE.named_steps["pre"].get_feature_names_out()
_SOURCE = []
for name in _PRE_NAMES:
    kind, col = name.split("__", 1)
    if kind == "cat":
        col = col.split("_", 1)[0]  # "Mjob_at_home" -> "Mjob" (no raw column name contains "_")
    _SOURCE.append(GROUPS.get(col, col))


def _display_value(key: str, values: dict) -> str:
    cols = GROUP_COLUMNS.get(key, [key])
    return ", ".join(f"{c}={values[c]}" for c in cols) if len(cols) > 1 else str(values[cols[0]])


def explain_tree_shap(values: dict, row: pd.DataFrame, top_k: int = 5) -> list[dict]:
    """Exact TreeSHAP from XGBoost itself (pred_contribs=True), same idea as the notebook's SHAP plot.
    Contributions are in log-odds; one-hot and engineered columns are summed back to their form field."""
    import xgboost as xgb
    model = PIPELINE.named_steps["model"]
    xt = PIPELINE[:-1].transform(row)
    contribs = model.get_booster().predict(xgb.DMatrix(xt), pred_contribs=True)[0][:-1]  # last = bias
    totals: dict[str, float] = {}
    for key, c in zip(_SOURCE, contribs):
        totals[key] = totals.get(key, 0.0) + float(c)
    total_abs = sum(abs(v) for v in totals.values()) or 1.0
    factors = [{"feature": k, "label": GROUP_LABELS.get(k, LABELS.get(k, k)), "value": _display_value(k, values),
                "effect": "raises" if v > 0 else "lowers", "impact": round(v, 4),
                "share": round(abs(v) / total_abs, 4)} for k, v in totals.items()]
    factors.sort(key=lambda f: abs(f["impact"]), reverse=True)
    return factors[:top_k]


def explain_what_if(values: dict, p_fail: float, top_k: int = 5) -> list[dict]:
    """Model-agnostic fallback: replace one input at a time with a typical student's value
    and measure how much P(fail) changes. Positive = this input raises the risk."""
    variants, changed = [], []
    for col in INPUT_COLUMNS:
        if values[col] == BASELINE[col]:
            continue  # already typical -> contributes nothing
        variants.append({**values, col: BASELINE[col]})
        changed.append(col)
    if not variants:
        return []
    probs = PIPELINE.predict_proba(pd.DataFrame(variants)[INPUT_COLUMNS])[:, 1]  # one batch call
    total_abs = sum(abs(p_fail - p) for p in probs) or 1.0
    factors = [{"feature": col, "label": LABELS[col], "value": str(values[col]),
                "effect": "raises" if p_fail - p > 0 else "lowers", "impact": round(float(p_fail - p), 4),
                "share": round(abs(p_fail - p) / total_abs, 4)} for col, p in zip(changed, probs)]
    factors.sort(key=lambda f: abs(f["impact"]), reverse=True)
    return factors[:top_k]


def explain(values: dict, row: pd.DataFrame, p_fail: float) -> tuple[str, list[dict]]:
    if META["model_name"] == "XGBoost":
        try:
            return "TreeSHAP (XGBoost)", explain_tree_shap(values, row)
        except Exception:
            log.exception("TreeSHAP failed, using what-if explanation")
    return "what-if comparison with a typical student", explain_what_if(values, p_fail)


@app.get("/")
def root():
    return {"message": "Student Pass/Fail Early Warning API. See /docs.", "status": "ok"}


@app.get("/health")
def health():
    return {"status": "ok", "model": META["model_name"]}


@app.get("/model-info")
def model_info():
    return {
        "algorithm": META["model_name"],
        "best_params": META["best_params"],
        "decision_threshold": THRESHOLD,
        "positive_class": META["positive_class"],
        "dataset": META["dataset"],
        "test_size": META["test_size"],
        "test_metrics": META["test_metrics"],
        "cv_results_model_A": META["cv_results_model_A"],
        "model_B_test_metrics": META["model_B_test_metrics"],
        "top_features_permutation": META["top_features_permutation"],
        "disclaimer": DISCLAIMER,
    }


@app.post("/predict")
def predict(student: StudentInput):
    values = student.model_dump()
    row = pd.DataFrame([values])[INPUT_COLUMNS]
    p_fail = float(PIPELINE.predict_proba(row)[0, 1])
    will_fail = p_fail >= THRESHOLD
    method, factors = explain(values, row, p_fail)
    if will_fail:
        message = f"This student is LIKELY TO FAIL ({p_fail:.0%} probability of failing)."
    else:
        message = f"This student is likely to PASS ({1 - p_fail:.0%} probability of passing)."
    return {
        "prediction": "Fail" if will_fail else "Pass",
        "probability_fail": round(p_fail, 4),
        "probability_pass": round(1 - p_fail, 4),
        "threshold": THRESHOLD,
        "risk_level": risk_level(p_fail),
        "message": message,
        "explanation_method": method,
        "top_factors": factors,
        "disclaimer": DISCLAIMER,
    }
