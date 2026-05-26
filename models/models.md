# Modell-Überblick

**Ziel:** REP-Beiträge (\~70% des Totals) pro Oberkategorie für das Folgejahr schätzen. OWN, OHC und CRD sind ausgeklammert. Als Baseline gilt die Naiv-Prognose (Vorjahreswert = Prognose).

**4 Oberkategorien:** Energieeffizienz · Erneuerbare Energien · Kernenergie · Querschnittsthemen

**Naiv-Baseline (alle Tests mit Testjahr 2024):** MAE 5.10 Mio. \| RMSE 7.04 Mio. \| MAPE 6.2%

------------------------------------------------------------------------

## 1. Lineare Regression

**Datei:** `model_linreg.qmd` / `model_linreg.html`

**Datenbasis (Code):** EFstat-RDA 2018–2024, REP gefiltert, Train 2018–2023, Testjahr 2024

OLS-Regression `REP ~ JAHR` pro Oberkategorie. Variante `LinReg+Bruch` fügt einen Niveau-Dummy ab 2022 ein, um den Strukturbruch zu berücksichtigen.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------------|-----------------|------------------|
| **Naiv (Baseline)** | **5.10**        | **7.04**         |
| LinReg              | 5.76            | 9.68             |
| LinReg+Bruch        | 5.24            | 8.51             |

**Fazit: Gescheitert.** Beide Varianten schlagen die Naiv-Baseline nicht. Die Anomalien 2021/2022 drücken die OLS-Trendlinie nach unten, was bei Energieeffizienz zu einer Unterschätzung von \~–16.6% führt. Mit nur 6 Trainingspunkten pro Kategorie sind die Prognoseintervalle sehr breit.

------------------------------------------------------------------------

## 2. Klassische Zeitreihenmodelle

**Datei:** `model_timeseries.qmd` / `model_timeseries.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024, Train 2010–2023, Testjahr 2024; Alpha: `owncontribution-factors.csv`

ETS (Exponential Smoothing), ARIMA und Theta – je auf den 4 REP-Oberkategorien und auf Alpha-Zellebene. ETS gewichtet jüngere Werte stärker. ARIMA passt sich automatisch an Stationarität und Autokorrelationsstruktur an. Theta zerlegt die Zeitreihe in zwei geglättete Linien und kombiniert sie.

### REP-Prognose (4 Oberkategorien)

| Modell   | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|----------|-----------------|------------------|---------------|
| **Naiv** | **5.10**        | **7.04**         | **6.2**       |
| Theta    | 5.50            | 8.91             | 7.6           |
| ETS      | 7.90            | 12.31            | 9.9           |
| ARIMA    | 13.46           | 18.45            | 14.7          |

### Alpha-Prognose (Zell-Ebene, \~595 Testbeobachtungen)

| Modell             | MAE       | RMSE      |
|--------------------|-----------|-----------|
| **Naiv (Vorjahr)** | **0.163** | **0.210** |
| Theta              | 0.202     | 0.269     |
| ETS                | 0.204     | 0.261     |
| ARIMA              | 0.230     | 0.298     |

**Fazit: Gescheitert.** Kein Zeitreihenmodell schlägt die Naiv-Baseline. ARIMA reagiert empfindlich auf den 2014-Spike bei Kernenergie. Theta am robustesten, aber ebenfalls über Naiv.

------------------------------------------------------------------------

## 3. Mixed-Effects-Regression auf CH-Klassenebene

**Datei:** `model_mixedeffects.qmd` / `model_mixedeffects.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024, 28 CH-Klassen (\~392 Trainingszeilen), Train 2010–2023, Testjahr 2024

Modellierung auf Ebene der 28 CH-Klassen; die Prognosen pro Klasse werden zur Oberkategorie aufsummiert. LME-RI = gemeinsamer Zeittrend mit klassenspezifischem Intercept. LME-RS = zusätzlich klassenspezifischer Trend.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---------------------|-----------------|------------------|
| **Naiv (Baseline)** | **5.10**        | **7.04**         |
| LME-RI              | 11.98           | 14.27            |
| LME-RS              | 10.11           | 11.13            |

**Fazit: Gescheitert.** Der lange strukturelle Rückgang 2010–2023 wird zu aggressiv in 2024 extrapoliert, obwohl sich die Kategorien 2024 stabilisiert haben. LME-RS verbessert LME-RI, reicht aber nicht an Naiv heran.

------------------------------------------------------------------------

## 4. Alpha-Faktor-Analyse

**Datei:** `Alpha-Faktor-Analyse.qmd` / `Alpha-Faktor-Analyse.html`

**Datenbasis (Code):** `owncontribution-factors.csv` (BFE-Daten, Zell-Ebene: CH-Klasse × Forschungsstätte × Jahr, 2010–2024); Train 7 246 Beobachtungen, Test 622 Beobachtungen (Testjahr 2024)

Exploratorische Analyse der Alpha-Faktoren (α = OWN / REP). Verteilungsanalyse (Boxplots, Violinplots, Quantile), Stabilitätsanalyse über Zeit, Identifikation von Ausreissern (α \< 0 oder α \> 5). Vergleich von vier Vorhersage-Ansätzen auf Zell-Ebene.

| Ansatz                 | MAE        | RMSE       |
|------------------------|------------|------------|
| **1. Naive (Vorjahr)** | **0.1642** | **0.2101** |
| 2\. Zell-Mittelwert    | 0.2774     | 0.3311     |
| 3\. Exp. Weighted      | 0.2003     | 0.2475     |
| 4\. Mixed-Effects      | 0.2237     | 0.3091     |

**Fazit: Exploratorisch.** Naive (Vorjahr) ist der stärkste Ansatz, da α von Jahr zu Jahr wenig schwankt. α ist eine Lookup-Tabelle mit zell-spezifischen Werten, keine einfach additive Funktion. Extremwerte (α \< 0, α \> 5) verzerren komplexere Modelle. Empfehlung: Vorjahreswert pro Zelle als Standardprognose; für instabile Zellen XGBoost-Hybrid prüfenswert.

------------------------------------------------------------------------

## 5. XGBoost: REP- und Alpha-Faktor-Prognose

**Datei:** `model_xgboost.qmd` / `model_xgboost.html`

**Datenbasis (Code):** - REP: EFstat-RDA 2018–2024; wegen Lag2-Requirement effektiv 2020–2023 nutzbar (16 Trainingszeilen), Testjahr 2024 - Alpha (α): `data/2024/Auswertung/owncontribution-factors.csv` (Zell-Ebene, \~7 000 Trainingsbeobachtungen, Testjahr 2024)

XGBoost mit Lag1/Lag2, Zusammensetzungsanteilen und einem Strukturbruch-Dummy (post_2021). Konservative Hyperparameter und Leave-One-Year-Out-CV. Separates Modell für Alpha auf Zell-Ebene mit 5-Fold-CV für Hyperparameter-Tuning.

### REP-Prognose (4 Oberkategorien)

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---------------------|-----------------|------------------|---------------|
| **Naiv (Baseline)** | **5.103**       | **7.037**        | **6.239**     |
| LinReg              | 5.758           | 9.682            | 5.683         |
| XGBoost             | 10.084          | 13.832           | 14.557        |

### Alpha-Prognose (Zell-Ebene)

| Modell             | MAE        | RMSE       | R²         |
|--------------------|------------|------------|------------|
| **Naiv (Vorjahr)** | 0.1626     | 0.2105     | 0.9346     |
| EWM (λ=0.7)        | 0.2003     | 0.2495     | 0.9081     |
| Zell-Mittelwert    | 0.2732     | 0.3327     | 0.8365     |
| **XGBoost**        | **0.0790** | **0.1173** | **0.9797** |

**Fazit: Teilerfolg.** XGBoost schlägt die Naiv-Baseline für Alpha klar (MAE halbiert, R² 0.98). Für REP scheitert XGBoost deutlich (MAE 10.084 vs. 5.103) — nach Entfernung aller Leakage-Features zeigt sich, dass frühere REP-Resultate auf Data Leakage zurückzuführen waren. Empfehlung: Naiv als Basisansatz für REP; XGBoost für Alpha auf Zell-Ebene weiterhin prüfenswert.

------------------------------------------------------------------------

## 6. XGBoost mit historischen Vorgängerdaten

**Datei:** `model_xgboost_extended.qmd` / `model_xgboost_extended.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024 (REP), Testjahr 2024

Erweiterung von Abschnitt 5. Durch Einbezug der vollständigen historischen RDA-Daten (2010–2024) vergrössert sich die nutzbare Datenmenge von 16 auf \~48 Trainingszeilen. Gleiche Lag- und Kompositions-Features wie oben.

| Modell              | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---------------------|-----------------|------------------|---------------|
| **Naiv (Baseline)** | **5.103**       | **7.037**        | **6.239**     |
| XGBoost (2010–2023) | 7.203           | 9.611            | 9.636         |
| LinReg              | 8.860           | 11.251           | 14.121        |

**Fazit: Gescheitert.** XGBoost (MAE 7.203) schlägt die Naiv-Baseline (5.103) klar nicht. Die Ausweitung auf die vollständige EFstat-RDA 2010–2024 bringt keinen Vorteil — nach Leakage-Bereinigung zeigt sich, dass auch mit mehr Daten kein echter Mehrwert gegenüber Naiv entsteht.

------------------------------------------------------------------------

## 7. Baummodelle im Vergleich (Testjahr 2024)

**Datei:** `model_tree_models.qmd` / `model_tree_models.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024 (REP), Testjahr 2024

Unabhängiger Vergleich von XGBoost, Random Forest, ExtraTrees, Decision Tree und LinReg auf identischen Daten. Modellwahl basiert auf Rolling-Year-Validation (nicht direkt auf 2024).

| Modell        | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---------------|-----------------|------------------|---------------|
| **Naiv**      | **5.103**       | **7.037**        | **6.239**     |
| ExtraTrees    | 8.333           | 11.641           | 13.361        |
| LinReg        | 8.860           | 11.251           | 14.121        |
| Random Forest | 9.739           | 14.409           | 13.311        |
| XGBoost       | 9.917           | 15.464           | 13.821        |
| Decision Tree | 13.096          | 14.781           | 19.303        |

**Fazit: Gescheitert.** Nach Leakage-Bereinigung schlägt kein Modell die Naiv-Baseline. XGBoost ist hier sogar das zweitschlechteste Modell (MAE 9.917). Die früheren positiven Resultate waren auf Data Leakage zurückzuführen.

------------------------------------------------------------------------

## 8. Systematischer Modellvergleich – 15 Methoden

**Datei:** `model_rep_vergleich.qmd` / `model_rep_vergleich.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024 (REP), Testjahr 2024

15 Methoden systematisch auf denselben Daten verglichen: Naive, LinReg_recent, Drift, Ensemble_simple, Theta, EWM, Holt (gedämpft), Mean3, Ensemble_weighted, Ridge, XGBoost, Mean5, QuadReg, ETS, ARIMA.

| Rang | Modell            | MAE [Mio.] | RMSE [Mio.] | MAPE [%] |
|------|-------------------|------------|-------------|----------|
| 1    | **Naiv**          | **5.10**   | **7.04**    | **6.2**  |
| 2    | Theta             | 5.50       | 8.91        | 7.6      |
| 3    | Drift             | 5.61       | 6.91        | 7.8      |
| 4    | LinReg_recent     | 5.76       | 9.68        | 5.7      |
| 5    | Ensemble_simple   | 6.42       | 8.84        | 8.9      |
| 6    | EWM               | 6.72       | 8.14        | 11.1     |
| 7    | Mean3             | 6.82       | 7.01        | 10.4     |
| 8    | XGBoost           | 6.98       | 9.62        | 10.1     |
| 9    | Ridge             | 7.16       | 10.61       | 11.4     |
| 10   | Ensemble_weighted | 7.44       | 10.62       | 9.2      |
| 11   | Holt_damped       | 8.47       | 12.81       | 11.1     |
| 12   | Mean5             | 9.16       | 10.39       | 15.1     |
| 13   | QuadReg           | 9.41       | 13.14       | 11.7     |
| 14   | ETS               | 13.44      | 18.43       | 14.7     |
| 15   | ARIMA             | 13.46      | 18.45       | 14.7     |

**Fazit: Gescheitert.** 0 von 15 Methoden schlagen die Naiv-Baseline. Naiv bleibt die beste verfügbare Methode für diesen Datensatz und Testzeitraum.

------------------------------------------------------------------------

## 9. Baummodelle inkl. Testjahr 2025

**Datei:** `model_tree_models_with_2025.qmd` / `model_tree_models_with_2025.html`

**Datenbasis (Code):** EFstat-RDA 2010–2025 (REP), Testjahre 2024 und 2025

Gleiche Baummodelle wie Abschnitt 7 (XGBoost, Random Forest, ExtraTrees, Decision Tree, LinReg), erweitert mit 2025-Ist-Daten als zweitem Testjahr. Expanding-Window-CV; Modellwahl basiert auf historischer Rolling-Year-Validation.

### Testjahr 2024

| Modell        | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---------------|-----------------|------------------|---------------|
| **Naiv**      | **5.103**       | **7.037**        | **6.239**     |
| ExtraTrees    | 5.557           | 7.034            | 7.459         |
| XGBoost       | 5.709           | 7.311            | 9.033         |
| Random Forest | 5.938           | 6.403            | 8.204         |
| LinReg        | 11.809          | 13.998           | 16.843        |
| Decision Tree | 14.051          | 16.194           | 18.079        |

### Testjahr 2025

| Modell        | MAE 2025 [Mio.] | RMSE 2025 [Mio.] | MAPE 2025 [%] |
|---------------|-----------------|------------------|---------------|
| **LinReg**    | **14.317**      | **17.296**       | **81.618**    |
| XGBoost       | 21.143          | 28.068           | 134.384       |
| Decision Tree | 21.279          | 26.317           | 128.085       |
| Naiv          | 22.996          | 28.803           | 137.902       |
| Random Forest | 23.707          | 28.353           | 139.485       |
| ExtraTrees    | 24.736          | 29.684           | 140.501       |

**Fazit:** 2024: Naiv gewinnt knapp, ExtraTrees/XGBoost/RF liegen aber nahe dran (MAE-Unterschied < 1 Mio.). 2025: LinReg überraschend bestes Modell (MAE 14.317 vs. Naiv 22.996), alle anderen versagen wegen des Kernenergie-Einbruchs. MAPE > 100% bei Baummodellen fast ausschliesslich durch diesen Ausreisser getrieben.

------------------------------------------------------------------------

## 10. XGBoost eigenständig: Testjahr 2024 und 2025 (strikte Methodik)

**Datei:** `XGBoost_2024_2025_eigenstaendig.qmd` / `XGBoost_2024_2025_eigenstaendig.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024 (REP), separate Training-/Tuning-/Testphasen für 2024 und 2025.

Weiterentwicklung der XGBoost-Experimente mit strikter Expanding-Window-CV: Hyperparameter ausschliesslich auf Daten vor dem Prognosejahr optimiert. Features: lag1/lag2/lag3, 2- und 3-Jahres-Rolling-Mean, Trends, Projektanzahl/-durchschnitt, Strukturbruch-Dummy ab 2022, Kategorienummer, JAHR. Drei Varianten: Full, weniger Features (ohne Differenz-/Ratio-Features), ohne JAHR.

### Testjahr 2024

| Modell                   | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|-----------------------|-----------------|-----------------|-----------------|
| **Naiv (Baseline)**      | **5.10**        | **7.04**         | **6.2**       |
| XGBoost weniger Features | 8.22            | 9.43             | 13.5          |
| XGBoost ohne JAHR        | 9.28            | 9.68             | 14.0          |
| XGBoost full             | 9.69            | 10.20            | 14.3          |

### Testjahr 2025

| Modell                   | MAE 2025 [Mio.] | RMSE 2025 [Mio.] | MAPE 2025 [%] |
|-----------------------|-----------------|-----------------|-----------------|
| XGBoost weniger Features | 21.35           | 25.39            | 132.3         |
| XGBoost ohne JAHR        | 21.58           | 25.51            | 132.2         |
| XGBoost full             | 22.15           | 25.95            | 133.5         |
| 3-Jahres-Mittel          | 22.44           | 27.03            | 133.3         |
| **Naiv (Baseline)**      | **23.00**       | **28.80**        | **137.9**     |

**Fazit:** 2024: Gescheitert – strikte Methodik (kein Datenleck zwischen Tuning und Test) führt zu deutlich schlechteren Ergebnissen als in früheren Experimenten. 2025: XGBoost leicht besser als Naiv, aber alle Modelle versagen wegen des Kernenergie-Einbruchs (56.9 → 9.6 Mio. CHF, –83%); die hohen MAPE-Werte sind fast ausschliesslich auf diese Kategorie zurückzuführen.

------------------------------------------------------------------------

## 11. XGBoost mit Hyperparameter-Tuning (REP + Alpha + Gesamtbudget)

**Datei:** `XGBoost_2025.qmd` / `XGBoost_2025.html`

**Datenbasis (Code):**

-   REP (Teil A): EFstat-RDA 2010–2024, Testjahr 2024, Prognose 2025.
-   Alpha (Teil B): `data/2024/Auswertung/owncontribution-factors.csv` (Zell-Ebene; Train 5 975, Test 595 Beobachtungen, Testjahr 2024)

Dreiteiliges Notebook: - **Teil A (REP):** XGBoost mit Expanding-Window-LOOCV und Grid-Search (\~1 500 Parameterkombinationen). Feature-Varianten: full, weniger Features, ohne JAHR. Testjahr 2024; Prognose 2025 mit synthetischen Features. - **Teil B (Alpha):** Separates XGBoost-Modell auf Zell-Ebene mit festen Hyperparametern; Testjahr = letztes verfügbares Jahr (2024). - **Teil C (Gesamtbudget):** Kombination REP × (1 + α) = Total (REP + OWN) für 2024 und 2025.

### REP-Prognose – Testjahr 2024

| Modell                   | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|-----------------------|-----------------|-----------------|-----------------|
| **Naiv (Baseline)**      | **5.103**       | —                | —             |
| XGBoost tuned            | 5.944           | 7.028            | 8.1           |
| XGBoost weniger Features | 6.788           | 7.711            | 9.2           |

### Alpha-Prognose – Testjahr 2024 (Zell-Ebene)

| Modell         | MAE        | RMSE       | R²        |
|----------------|------------|------------|-----------|
| Naiv (Vorjahr) | 0.1626     | 0.2105     | 0.935     |
| **XGBoost**    | **0.0554** | **0.0773** | **0.991** |

### REP-Prognose 2025

Reine Vorhersage – keine Ist-Werte verfügbar, noch nicht verifizierbar.

**Fazit:** REP Testjahr 2024: Gescheitert – Naiv bleibt besser. Alpha Testjahr 2024: XGBoost klar besser als Naiv (MAE halbiert, R² 0.99). Die 2025-Prognose liefert eine Budgetschätzung (REP + OWN pro Oberkategorie), kann aber noch nicht verifiziert werden.
