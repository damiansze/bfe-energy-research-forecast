# Modell-Erkenntnisse

Erstes Ziel ist es, REP-Beiträge pro Oberkategorie für das Folgejahr zu schätzen. Als Baseline gilt die naive Schätzung "Vorjahreswert = Prognose" (hier: 2023 = 2024). Ein Modell gilt als Fortschritt, wenn es diese Baseline schlägt.

Modelliert wird **REP** (~70% des Totals) pro Oberkategorie und Jahr. OWN, OHC und CRD werden vorerst ausgeklammert.

---

## Experiment 1: Lineare Regression

**File:** `model_linreg.qmd`

| Modell | Methode | MAE 2024 | RMSE 2024 |
|---|---|---|---|
| **Naiv (Baseline)** | Vorhersage = Wert 2023 | **5.10 Mio.** | **7.04 Mio.** |
| LinReg | OLS `REP ~ JAHR` auf 2018–2023 | 5.76 Mio. | 9.68 Mio. |
| LinReg+Bruch | OLS + Niveau-Dummy ab 2022 | 5.24 Mio. | 8.51 Mio. |

**Fazit: gescheitert.** Beide Varianten schlagen die Naiv-Baseline nicht. Die Anomalien 2021/2022 drücken die OLS-Trendlinie systematisch nach unten, was bei Energieeffizienz zu einer Unterschätzung von -16.6% führt. LinReg+Bruch verbessert dies leicht (-14.5%), reicht aber nicht. Mit nur 6 Trainingspunkten pro Kategorie sind die Prognoseintervalle zudem sehr breit (Beispiel Energieeffizienz: 57 bis 135 Mio. CHF).

---

## Experiment 2: XGBoost

**File:** `model_xgboost.qmd`

### REP-Prognose (4 Oberkategorien)

XGBoost mit Feature Engineering (Lag-Features, Zusammensetzungsmasse, Strukturbruch-Dummy), konservativen Hyperparametern und Leave-One-Year-Out CV. Training auf 2020–2023 (lag2 benötigt 2 Vorjahre), Test auf 2024.

**Ergebnis:** Siehe detaillierte Metrik-Tabellen in `model_xgboost.html`.

**Fazit:** XGBoost bringt keinen systematischen Vorteil gegenüber der Naiv-Baseline für die REP-Prognose auf Oberkategorieebene. Hauptgrund: nur 16 Trainingsbeobachtungen (4 Kategorien × 4 nutzbare Jahre) — zu wenig für einen baumbasierten Algorithmus.

### α-Faktor-Prognose (Zell-Ebene)

XGBoost mit Lag-Features, Zell-Identifikatoren, globalen Statistiken. 5-Fold CV für Hyperparameter-Tuning. ~7'000 Trainingsbeobachtungen.

**Ergebnis:** α ist hochgradig autokorreliert. Die Naive Baseline (Vorjahr) nutzt diese Eigenschaft optimal. XGBoost profitiert von der grösseren Datenmenge, kann aber die Autokorrelation nicht besser ausnutzen als der direkte Vorjahreswert.

### Machbarkeit

| Aspekt | REP | α-Faktor |
|---|---|---|
| Datenmenge | ⚠️ 16 nutzbare Zeilen | ✅ ~7'000 Zeilen |
| XGBoost-Eignung | ❌ zu wenig Daten | ✅ ausreichend |
| vs. Naive Baseline | Kein Vorteil | marginal |
| Empfehlung | Naiv beibehalten | Hybrid: Naiv + XGBoost für instabile Zellen |

---

## Experiment 3: Mixed-Effects-Modell

**File:** `model_mixedeffects.qmd`

Modellierung auf Ebene der 28 CH-Klassen (~392 Trainingszeilen statt 56 auf Oberkategorieebene). Nach der Prognose pro Klasse werden die Werte zur Oberkategorieebene aufsummiert. Trainingsperiode 2010–2023, Testjahr 2024.

| Modell | Methode | MAE 2024 | RMSE 2024 |
|---|---|---|---|
| **Naiv (Baseline)** | Vorhersage = Wert 2023 | **5.10 Mio.** | **7.04 Mio.** |
| LME-RI | Random Intercept pro Klasse, gemeinsamer Trend | 11.98 Mio. | 14.27 Mio. |
| LME-RS | Random Intercept + Random Slope pro Klasse | 10.11 Mio. | 11.13 Mio. |

**Fazit: gescheitert.** Beide Varianten schlagen die Naiv-Baseline nicht. Der lange strukturelle Rückgang 2010–2023 wird zu aggressiv in 2024 extrapoliert, obwohl sich die Kategorien 2024 stabilisiert haben. LME-RS verbessert LME-RI (MAE 10.11 vs. 11.98), reicht aber nicht an Naiv heran.

---

## Offene Fragen & nächste Schritte

- Hochrechnung auf TOTAL via Faktoren α, β, γ (Faktorwerte aus EDA bekannt, β und γ stabil)
- Projektlevel-Modellierung mit externen Features (Konjunktur, Energiepreise)
- Bayesianische Ansätze zur Unsicherheitsquantifizierung
