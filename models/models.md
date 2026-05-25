# Modell-Erkenntnisse

Ziel ist es, REP-Beiträge pro Oberkategorie für das Folgejahr zu schätzen. Als Baseline gilt die naive Schätzung (Vorjahreswert = Prognose, hier: 2023 = 2024). Ein Modell gilt als Fortschritt, wenn es diese Baseline schlägt.

Modelliert wird **REP** (\~70% des Totals) pro Oberkategorie und Jahr. OWN, OHC und CRD werden vorerst ausgeklammert.

------------------------------------------------------------------------

## Experiment 1: Lineare Regression

**File:** `model_linreg.qmd`

**Datenbasis:** 2018-2023 (RDA), Test 2024

OLS-Regression `REP ~ JAHR` pro Oberkategorie. Variante LinReg+Bruch fügt einen Niveau-Dummy ab 2022 hinzu, um den Strukturbruch zu berücksichtigen.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------------|-----------------|------------------|
| **Naiv (Baseline)** | **5.10**        | **7.04**         |
| LinReg              | 5.76            | 9.68             |
| LinReg+Bruch        | 5.24            | 8.51             |

**Fazit: gescheitert.** Beide Varianten schlagen die Naiv-Baseline nicht. Die Anomalien 2021/2022 drücken die OLS-Trendlinie nach unten, was bei Energieeffizienz zu einer Unterschätzung von -16.6% führt. Mit nur 6 Trainingspunkten pro Kategorie sind die Prognoseintervalle sehr breit (Beispiel Energieeffizienz: 57 bis 135 Mio. CHF).

------------------------------------------------------------------------

## Experiment 2: XGBoost

**File:** `model_xgboost.qmd`

**Datenbasis:** 2018-2023 (RDA), Test 2024; für REP effektiv 2020-2023 (lag2 benötigt 2 Vorjahre, ergibt 16 Trainingszeilen)

### REP-Prognose (4 Oberkategorien)

XGBoost mit Lag-Features (lag1, lag2), Zusammensetzungsmassen und einem Strukturbruch-Dummy. Konservative Hyperparameter und Leave-One-Year-Out CV.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------------|-----------------|------------------|
| **Naiv (Baseline)** | **5.10**        | **7.04**         |
| XGBoost             | 4.34            | 4.75             |

### α-Faktor-Prognose (Zell-Ebene)

XGBoost mit Lag-Features, Zell-Identifikatoren und globalen Statistiken. 5-Fold CV für Hyperparameter-Tuning. \~7'000 Trainingsbeobachtungen (alle Zellen 2018-2023).

| Modell             | MAE   | RMSE  |
|--------------------|-------|-------|
| **Naiv (Vorjahr)** | 0.163 | 0.210 |
| XGBoost            | 0.083 | 0.113 |

**Fazit:** XGBoost schlägt die Naiv-Baseline im Testjahr 2024 sowohl für REP als auch für α. Bei REP ist das Ergebnis mit Vorsicht zu werten, da nur 16 Trainingszeilen vorlagen und ein einzelnes Testjahr keine robuste Aussage zur Generalisierbarkeit erlaubt. Für α-Faktor ist das Ergebnis stabiler (\~7'000 Zeilen). Empfehlung: Naiv als sicherer Basisansatz für REP; für α-Faktor ist ein XGBoost-Hybrid für instabile Zellen prüfenswert.

------------------------------------------------------------------------

## Experiment 3: Zeitreihenmodelle

**File:** `model_timeseries.qmd`

**Datenbasis:** 2018-2023 (RDA), Test 2024

### REP-Prognose (4 Oberkategorien)

Klassische Zeitreihenmodelle auf den 4 Oberkategorien. ETS (Exponential Smoothing) gewichtet jüngere Werte stärker. ARIMA passt sich automatisch an Stationarität und Autokorrelationsstruktur an. Theta zerlegt die Reihe in zwei geglättete Linien und kombiniert sie wieder.

| Modell   | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|----------|-----------------|------------------|---------------|
| **Naiv** | **5.10**        | **7.04**         | **6.2**       |
| Theta    | 5.50            | 8.91             | 7.6           |
| ETS      | 7.90            | 12.31            | 9.9           |
| ARIMA    | 13.46           | 18.45            | 14.7          |

### α-Faktor-Prognose (Zell-Ebene)

Dieselben vier Modelle auf Zellebene (\~595 Beobachtungen für 2023-Testjahr).

| Modell             | MAE       | RMSE      |
|--------------------|-----------|-----------|
| **Naiv (Vorjahr)** | **0.163** | **0.210** |
| Theta              | 0.202     | 0.269     |
| ETS                | 0.204     | 0.261     |
| ARIMA              | 0.230     | 0.298     |

**Fazit: gescheitert.** Kein Zeitreihenmodell schlägt die Naive Baseline. ARIMA reagiert empfindlich auf den 2014-Spike bei Energieeffizienz und überschätzt dort stark. Theta ist am robustesten, liegt aber ebenfalls über Naiv.

------------------------------------------------------------------------

## Experiment 4: Mixed-Effects-Modell

**File:** `model_mixedeffects.qmd`

**Datenbasis:** 2010-2023 (Vorgängerdaten + RDA), Test 2024

Modellierung auf Ebene der 28 CH-Klassen (\~392 Trainingszeilen statt 56 auf Oberkategorieebene). Die Prognosen pro Klasse werden aufsummiert. LME-RI verwendet einen gemeinsamen Zeittrend mit klassenspezifischem Intercept. LME-RS erlaubt zusätzlich einen klassenspezifischen Trend.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------------|-----------------|------------------|
| **Naiv (Baseline)** | **5.10**        | **7.04**         |
| LME-RI              | 11.98           | 14.27            |
| LME-RS              | 10.11           | 11.13            |

**Fazit: gescheitert.** Der lange strukturelle Rückgang 2010-2023 wird zu aggressiv in 2024 extrapoliert, obwohl sich die Kategorien 2024 stabilisiert haben. LME-RS verbessert LME-RI, reicht aber nicht an Naiv heran.

------------------------------------------------------------------------

## Experiment 5: XGBoost mit Vorgängerdaten

**File:** `model_xgboost_extended.qmd`

**Datenbasis:** 2010-2023 (CSV 2010-2014 + RDA 2018-2023), Test 2024

Erweiterung von Experiment 2. Durch Einbezug der CSV-Daten vergrössert sich die Datenmenge von 16 auf \~40 nutzbare Trainingszeilen für REP. Dieselben Lag- und Kompositions-Features wie in Experiment 2.

**Einschränkung:** Die CSV-Daten (Netstyle 2010-2014) stammen aus einem anderen Erfassungssystem als die RDA-Daten. Strukturelle Unterschiede können die Aggregation beeinflussen.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------------|-----------------|------------------|
| **Naiv (Baseline)** | **5.10**        | **7.04**         |
| XGBoost (2010-2023) | 6.36            | 7.05             |
| LinReg              | 7.95            | 10.05            |

**Fazit: gescheitert.** Die grössere Datenmenge verbessert XGBoost nicht gegenüber Naiv. Mögliche Ursache: die strukturellen Unterschiede zwischen CSV- und RDA-Daten verringern die Konsistenz der Trainingsdaten.

------------------------------------------------------------------------

## Experiment 6: Baummodelle im Vergleich

**File:** `model_tree_models.qmd`

**Datenbasis:** 2010-2023 (CSV 2010-2014 + RDA 2018-2023), Test 2024

Unabhängige Studie, die XGBoost, Random Forest, ExtraTrees und Decision Tree auf denselben Daten vergleicht. Modellwahl basiert auf Rolling-Year-Validation, nicht direkt auf 2024.

| Modell        | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------|-----------------|------------------|
| XGBoost       | 3.75            | 5.05             |
| **Naiv**      | **5.10**        | **7.04**         |
| ExtraTrees    | 6.94            | 8.55             |
| Random Forest | 7.51            | 9.73             |
| LinReg        | 7.95            | 10.05            |
| Decision Tree | 12.67           | 14.65            |

**Fazit:** XGBoost schlägt die Naiv-Baseline im Testjahr 2024. Die Resultate sind jedoch als explorative Analyse zu verstehen. Mit der kleinen Datenbasis und einem einzelnen Testjahr ist Overfitting nicht auszuschliessen, und die Ergebnisse erlauben keine robuste Aussage über die allgemeine Prognoseleistung.

------------------------------------------------------------------------

## Finales Modell: XGBoost eigenständig

**File:** `XGBoost_2024_2025_eigenstaendig.qmd`

**Datenbasis:** 2010-2024, Test eigenständig für 2024 und 2025

Weiterentwicklung der vorherigen XGBoost-Experimente mit strikter Trennung zwischen Training, Tuning und Test. Für jedes Prognosejahr werden Hyperparameter ausschliesslich auf Daten vor dem Prognosejahr optimiert (Expanding-Window-CV), und das Modell wird für 2024 und 2025 separat trainiert. Features: lag1/lag2/lag3, 2- und 3-Jahres-Rolling-Mean, Trends, Projektanzahl und -durchschnitt aus Vorjahr, Strukturbruch-Dummy ab 2022, Kategorienummer, JAHR. Drei Varianten verglichen: Full (alle Features), weniger Features (ohne Differenz-/Ratio-Features), ohne JAHR.

**Prognose 2024:**

| Modell                       | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE [%] |
|------------------------------|-----------------|------------------|----------|
| **Naive Baseline (Vorjahr)** | **5.10**        | **7.04**         | **6.2**  |
| XGBoost weniger Features     | 8.22            | 9.43             | 13.5     |
| XGBoost ohne JAHR            | 9.28            | 9.68             | 14.0     |
| XGBoost full                 | 9.69            | 10.20            | 14.3     |

**Prognose 2025:**

| Modell                       | MAE 2025 [Mio.] | RMSE 2025 [Mio.] | MAPE [%]  |
|------------------------------|-----------------|------------------|-----------|
| XGBoost weniger Features     | 21.35           | 25.39            | 132.3     |
| XGBoost ohne JAHR            | 21.58           | 25.51            | 132.2     |
| XGBoost full                 | 22.15           | 25.95            | 133.5     |
| 3-Jahres-Mittel              | 22.44           | 27.03            | 133.3     |
| **Naive Baseline (Vorjahr)** | **23.00**       | **28.80**        | **137.9** |

**Fazit:** Für 2024 schlägt kein XGBoost-Modell die Naive Baseline, obwohl dasselbe Modell in früheren Experimenten besser abschnitt. Der Unterschied erklärt sich durch die striktere Methodik: hier werden Hyperparameter und Training vollständig auf Daten vor dem Testjahr beschränkt. Für 2025 ist XGBoost leicht besser als alle Baselines, aber alle Modelle versagen wegen des massiven Einbruchs bei Kernenergie (56.9 Mio. 2024 auf 9.6 Mio. 2025, -83%), der nicht aus vergangenen Daten vorhersehbar war. Die hohen MAPE-Werte 2025 sind fast ausschliesslich auf diese Kategorie zurückzuführen.

------------------------------------------------------------------------

## Modellvergleich: Zeit- und Regressionsansätze

**File:** `model_rep_vergleich.qmd`

Systematischer Vergleich von 9 Methoden auf denselben Daten: Naive, ETS, Holt (gedämpft), ARIMA, Theta, LinReg, Ridge, XGBoost und ein gewichtetes Ensemble. Mixed-Effects, Random Forest und ExtraTrees sind nicht enthalten.

------------------------------------------------------------------------

## Offene Fragen und nächste Schritte

-   Hochrechnung auf TOTAL via Faktoren α, β, γ (β und γ stabil, α erfordert mehr Aufmerksamkeit)
-   Projektlevel-Modellierung mit externen Features (Konjunktur, Energiepreise)
-   Bayesianische Ansätze zur Unsicherheitsquantifizierung
-   Vertragslaufzeit-Ansatz als alternative Datenbasis weiterführen (siehe `Vertragslaufzeit-Analyse.qmd`)
