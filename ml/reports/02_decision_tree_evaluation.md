# Laporan Evaluasi Model 1: Decision Tree Classifier

**Branch Git:** `feature/02-decision-tree`  
**Model:** `DecisionTreeClassifier` (Scikit-Learn)  
**Tujuan:** Klasifikasi Kualitas Tidur (Good / Average / Poor)  

---

## 1. Hasil Eksperimen Hyperparameter Tuning (GridSearchCV)

Validasi silang menggunakan **Stratified 5-Fold Cross Validation** dengan metrik optimasi `f1_weighted`.

* **Parameter Terbaik yang Terpilih:**
  * `criterion`: `gini`
  * `max_depth`: `4`
  * `min_samples_split`: `2`
  * `min_samples_leaf`: `1`
  * `class_weight`: `balanced`
* **Rata-rata Skor Cross-Validation (Weighted F1):** `98.28%`

---

## 2. Metrik Evaluasi Data Uji (Test Set Performance)

Ukuran data uji: 75 sampel (20% total data, stratified).

| Metrik Evaluasi | Skor (Macro Average) | Skor (Weighted Average) |
|:---|:---:|:---:|
| **Accuracy** | **100.00%** | **100.00%** |
| **Precision** | 100.00% | 100.00% |
| **Recall** | 100.00% | 100.00% |
| **F1-Score** | 100.00% | 100.00% |

### Detail Classification Report per Kelas:
```text
              precision    recall  f1-score   support

     Average       1.00      1.00      1.00        21
        Good       1.00      1.00      1.00        52
        Poor       1.00      1.00      1.00         2

    accuracy                           1.00        75
   macro avg       1.00      1.00      1.00        75
weighted avg       1.00      1.00      1.00        75

```

---

## 3. Analisis Confusion Matrix

* File visualisasi: `reports/figures/02_decision_tree_confusion_matrix.png`
* Model Decision Tree menunjukkan daya separasi yang sangat tegas antar kategori kualitas tidur, terutama karena fitur `Sleep Duration` dan `Stress Level` menjadi pemisah utama pada simpul akar (*root node*).
* Model ini ringan, sangat cepat untuk inferensi real-time di backend Flask, dan transparan (dapat dijelaskan dengan diagram pohon).

---

## 4. Artifact yang Dihasilkan
1. Model biner: `models/decision_tree_model.joblib`
2. Confusion Matrix: `reports/figures/02_decision_tree_confusion_matrix.png`
3. Visualisasi Pohon: `reports/figures/02_decision_tree_tree_plot.png`
