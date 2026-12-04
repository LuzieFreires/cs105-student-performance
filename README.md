# Early Warning for Failing Students (CS 105 ML Final Project)

Predicts whether a secondary-school student is likely to **fail** the Portuguese-language course (final grade G3 < 10). It uses only information known at the start of the school year, so advisers can step in early.

> **Educational use only.** The model was trained on data from two schools in Portugal (2005–2006). It is a class project and must not be used for real academic decisions.

## Group members
| Name | Role | Responsibilities | Deliverables |
|---|---|---|---|
| Trexan Sanico | Project Lead and Technical Writer | Problem framing, project proposal, coordination, ethics and data-privacy discussion | 1. Project Proposal · 5. Technical Report |
| Mary Coolen Nandin | Technical Writer and Documentation Lead | IMRaD technical report, APA 7th references, AI Use Statement, member contributions | 1. Project Proposal · 5. Technical Report |
| Cassandra Jielin Rocillo | Data Analyst and Data Engineer | EDA and visualizations, preprocessing, feature engineering, leakage-safe pipeline | 2. Jupyter Notebook |
| Marvin Luiz Palabrica | ML Engineer and Evaluator | Model training and comparison, hyperparameter tuning, test-set evaluation, error analysis, SHAP and permutation importance | 2. Jupyter Notebook |
| Luzie Ann Freires | App Developer and Repository Manager | GitHub repository, prediction API, Render deployment, APK release | 3. Source Code Repository · 4. Deployed Application |
| Czharina Mae Jacildo | App Developer and QA Tester | Flutter mobile app (form, results, About page), input validation, testing on devices | 3. Source Code Repository · 4. Deployed Application |

All six members present their own part in the video (deliverable 6). Contribution percentages are listed in the technical report.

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
api/         FastAPI prediction server (loads the saved pipeline), deployed on Render
app/         Flutter Android app (calls the API)
docs/        proposal, report, video link
render.yaml  Render Blueprint for the API
```

## How to run the notebook
**Google Colab:** open `notebooks/Student_Performance_PassFail.ipynb` and choose Runtime → Run all. When asked, upload `data/student-por.csv` and `src/student_features.py`.

**Locally (Python 3.11+):**
```bash
pip install -r requirements.txt
jupyter notebook notebooks/Student_Performance_PassFail.ipynb
```

## Results
5-fold stratified cross-validation on the training set (Model A, no G1/G2):

| Model | Macro-F1 | Fail recall | ROC-AUC |
|---|---|---|---|
| Dummy (always "Pass") | 0.458 | 0.000 | 0.500 |
| Logistic Regression (baseline) | 0.649 | 0.637 | 0.773 |
| SVM (RBF) | 0.670 | 0.512 | 0.797 |
| XGBoost | 0.673 | 0.388 | 0.807 |
| Random Forest | 0.688 | 0.425 | 0.837 |
| **XGBoost, tuned (final)** | **0.709** | 0.662 | 0.829 |

Held-out test set (130 students, 20 failing), threshold 0.5:

| | Accuracy | Macro-F1 | Fail precision | Fail recall | ROC-AUC |
|---|---|---|---|---|---|
| **Model A: XGBoost, no G1/G2 (deployed)** | 0.808 | 0.686 | 0.414 | 0.600 | 0.760 |
| Model B: XGBoost, with G1/G2 | 0.885 | 0.791 | 0.609 | 0.700 | 0.925 |

Most important inputs (permutation importance): past class failures, school, and wanting higher education. 68% of test errors are students whose final grade was 8–11, close to the pass mark.

## Mobile app (Android APK)
Download the APK from the [Releases page](../../releases/latest) and install it (allow "Install unknown apps"). The app:
- has an input form with validation (required fields, whole numbers, valid ranges)
- shows the prediction in plain language with the probability of failing
- lists the top contributing inputs (exact TreeSHAP from XGBoost, grouped by form field)
- has an "About the Model" page (algorithm, dataset, test performance), friendly error messages, dark mode, and a server address setting

Build it yourself (Flutter 3.47+):
```bash
cd app
flutter pub get
flutter build apk --release      # output: app/build/app/outputs/flutter-apk/app-release.apk
```
If `models/model_metadata.json` changes, copy it to `app/assets/` before building.

## Prediction API
- **Live:** https://cs105-student-performance-api.onrender.com (interactive docs: https://cs105-student-performance-api.onrender.com/docs). The free plan sleeps when idle, so the first request can take up to a minute.
- **Endpoints:** `GET /health`, `GET /model-info`, `POST /predict`
- **Run locally:**
  ```bash
  pip install -r api/requirements.txt
  uvicorn api.main:app --reload       # from the repository root, then open http://127.0.0.1:8000/docs
  ```
- **Deploy on Render:** New → Blueprint → select this repository. `render.yaml` sets everything up: Python 3.12.10, the build and start commands, and the health check.

## Dataset
Cortez, P. (2008). *Student Performance* [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5TG7T (CC BY 4.0)

Cortez, P., & Silva, A. M. G. (2008). Using data mining to predict secondary school student performance. In A. Brito & J. Teixeira (Eds.), *Proceedings of 5th Future Business Technology Conference* (pp. 5–12). EUROSIS.
