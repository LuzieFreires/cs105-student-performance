# Early Warning for Failing Students (CS 105 ML Final Project)

Predicts whether a secondary-school student is likely to **fail** the Portuguese-language course (final grade G3 < 10). It uses only information known at the start of the school year, so advisers can step in early.

> **Educational use only.** The model was trained on data from two schools in Portugal (2005–2006). It is a class project and must not be used for real academic decisions.

## Group members
| Name | Role | Contribution |
|---|---|---|
| _Member 1_ | Project lead | |
| _Member 2_ | Data analyst (EDA) | |
| _Member 3_ | Data engineer (preprocessing) | |
| _Member 4_ | ML engineer (models and tuning) | |
| _Member 5_ | Evaluator (metrics and interpretability) | |
| _Member 6_ | App developer | |

## Problem
- **Users:** class advisers, guidance counselors, subject teachers
- **Target:** `fail` = 1 if G3 < 10, otherwise 0 (binary classification, about 15% fail)
- **Main model (deployed):** excludes the period grades G1/G2, so it works at enrollment
- **Comparison model:** includes G1/G2 to show how much they add

## Repository structure
```
data/        student-por.csv (used), student-mat.csv, student.txt (data dictionary)
notebooks/   Student_Performance_PassFail.ipynb: EDA, preprocessing, models, tuning, evaluation
src/         student_features.py: feature engineering shared by the notebook and the app
models/      final_pipeline.joblib + model_metadata.json (created by the notebook)
app/         mobile app and API (coming)
docs/        proposal, report, video link
```

## How to run the notebook
**Google Colab:** open `notebooks/Student_Performance_PassFail.ipynb` and choose Runtime → Run all. When asked, upload `data/student-por.csv` and `src/student_features.py`.

**Locally (Python 3.11+):**
```bash
pip install -r requirements.txt
jupyter notebook notebooks/Student_Performance_PassFail.ipynb
```

## Results
_To be filled in after the final run: CV comparison table, test-set metrics, top features._

## Live app
_Link coming._

## Dataset
Cortez, P. (2008). *Student Performance* [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5TG7T (CC BY 4.0)

Cortez, P., & Silva, A. M. G. (2008). Using data mining to predict secondary school student performance. In A. Brito & J. Teixeira (Eds.), *Proceedings of 5th Future Business Technology Conference* (pp. 5–12). EUROSIS.
