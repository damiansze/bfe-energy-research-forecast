# Modell-Überblick

**Ziel:** REP-Beiträge (~70% des Totals) pro Oberkategorie für das Folgejahr schätzen. OWN, OHC und CRD sind ausgeklammert. Als Baseline gilt die Naiv-Prognose (Vorjahreswert = Prognose).

**4 Oberkategorien:** Energieeffizienz · Erneuerbare Energien · Kernenergie · Querschnittsthemen

**Naiv-Baseline (alle Tests mit Testjahr 2024):** MAE 5.10 Mio. | RMSE 7.04 Mio. | MAPE 6.2%

------------------------------------------------------------------------

## 1. Lineare Regression

**Datei:** `model_linreg.qmd` / `model_linreg.html`

**Datenbasis (Code):** EFstat-RDA 2018–2024, REP gefiltert, Train 2018–2023, Testjahr 2024

OLS-Regression `REP ~ JAHR` pro Oberkategorie. Variante `LinReg+Bruch` fügt einen Niveau-Dummy ab 2022 ein, um den Strukturbruch zu berücksichtigen.

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---|---|---|
| **Naiv (Baseline)** | **5.10** | **7.04** |
| LinReg | 5.76 | 9.68 |
| LinReg+Bruch | 5.24 | 8.51 |

**Fazit: Gescheitert.** Beide Varianten schlagen die Naiv-Baseline nicht. Die Anomalien 2021/2022 drücken die OLS-Trendlinie nach unten, was bei Energieeffizienz zu einer Unterschätzung von ~–16.6% führt. Mit nur 6 Trainingspunkten pro Kategorie sind die Prognoseintervalle sehr breit.

------------------------------------------------------------------------

## 2. Klassische Zeitreihenmodelle

**Datei:** `model_timeseries.qmd` / `model_timeseries.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024, Train 2010–2023, Testjahr 2024; Alpha: `owncontribution-factors.csv`

ETS (Exponential Smoothing), ARIMA und Theta – je auf den 4 REP-Oberkategorien und auf Alpha-Zellebene. ETS gewichtet jüngere Werte stärker. ARIMA passt sich automatisch an Stationarität und Autokorrelationsstruktur an. Theta zerlegt die Zeitreihe in zwei geglättete Linien und kombiniert sie.

### REP-Prognose (4 Oberkategorien)

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---|---|---|---|
| **Naiv** | **5.10** | **7.04** | **6.2** |
| Theta | 5.50 | 8.91 | 7.6 |
| ETS | 7.90 | 12.31 | 9.9 |
| ARIMA | 13.46 | 18.45 | 14.7 |

### Alpha-Prognose (Zell-Ebene, ~595 Testbeobachtungen)

| Modell | MAE | RMSE |
|---|---|---|
| **Naiv (Vorjahr)** | **0.163** | **0.210** |
| Theta | 0.202 | 0.269 |
| ETS | 0.204 | 0.261 |
| ARIMA | 0.230 | 0.298 |

**Fazit: Gescheitert.** Kein Zeitreihenmodell schlägt die Naiv-Baseline. ARIMA reagiert empfindlich auf den 2014-Spike bei Kernenergie. Theta am robustesten, aber ebenfalls über Naiv.

------------------------------------------------------------------------

## 3. Mixed-Effects-Regression auf CH-Klassenebene

**Datei:** `model_mixedeffects.qmd` / `model_mixedeffects.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024, 28 CH-Klassen (~392 Trainingszeilen), Train 2010–2023, Testjahr 2024

Modellierung auf Ebene der 28 CH-Klassen; die Prognosen pro Klasse werden zur Oberkategorie aufsummiert. LME-RI = gemeinsamer Zeittrend mit klassenspezifischem Intercept. LME-RS = zusätzlich klassenspezifischer Trend.

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---|---|---|
| **Naiv (Baseline)** | **5.10** | **7.04** |
| LME-RI | 11.98 | 14.27 |
| LME-RS | 10.11 | 11.13 |

**Fazit: Gescheitert.** Der lange strukturelle Rückgang 2010–2023 wird zu aggressiv in 2024 extrapoliert, obwohl sich die Kategorien 2024 stabilisiert haben. LME-RS verbessert LME-RI, reicht aber nicht an Naiv heran.

------------------------------------------------------------------------

## 4. Alpha-Faktor-Analyse

**Datei:** `Alpha-Faktor-Analyse.qmd` / `Alpha-Faktor-Analyse.html`

**Datenbasis (Code):** `owncontribution-factors.csv` (BFE-Daten, Zell-Ebene: CH-Klasse × Forschungsstätte × Jahr, 2010–2024); Train 7 246 Beobachtungen, Test 622 Beobachtungen (Testjahr 2024)

Exploratorische Analyse der Alpha-Faktoren (α = OWN / REP). Verteilungsanalyse (Boxplots, Violinplots, Quantile), Stabilitätsanalyse über Zeit, Identifikation von Ausreissern (α < 0 oder α > 5). Vergleich von vier Vorhersage-Ansätzen auf Zell-Ebene.

| Ansatz | MAE | RMSE |
|---|---|---|
| **1. Naive (Vorjahr)** | **0.1642** | **0.2101** |
| 2. Zell-Mittelwert | 0.2774 | 0.3311 |
| 3. Exp. Weighted | 0.2003 | 0.2475 |
| 4. Mixed-Effects | 0.2237 | 0.3091 |

**Fazit: Exploratorisch.** Naive (Vorjahr) ist der stärkste Ansatz, da α von Jahr zu Jahr wenig schwankt. α ist eine Lookup-Tabelle mit zell-spezifischen Werten, keine einfach additive Funktion. Extremwerte (α < 0, α > 5) verzerren komplexere Modelle. Empfehlung: Vorjahreswert pro Zelle als Standardprognose; für instabile Zellen XGBoost-Hybrid prüfenswert.

------------------------------------------------------------------------

## 5. XGBoost: REP- und Alpha-Faktor-Prognose

**Datei:** `model_xgboost.qmd` / `model_xgboost.html`

**Datenbasis (Code):**
- REP: EFstat-RDA 2018–2024; wegen Lag2-Requirement effektiv 2020–2023 nutzbar (16 Trainingszeilen), Testjahr 2024
- Alpha (α): `data/2024/Auswertung/owncontribution-factors.csv` (Zell-Ebene, ~7 000 Trainingsbeobachtungen, Testjahr 2024)

XGBoost mit Lag1/Lag2, Zusammensetzungsanteilen und einem Strukturbruch-Dummy (post_2021). Konservative Hyperparameter und Leave-One-Year-Out-CV. Separates Modell für Alpha auf Zell-Ebene mit 5-Fold-CV für Hyperparameter-Tuning.

### REP-Prognose (4 Oberkategorien)

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---|---|---|
| **Naiv (Baseline)** | **5.10** | **7.04** |
| XGBoost | 4.34 | 4.75 |

### Alpha-Prognose (Zell-Ebene)

| Modell | MAE | RMSE |
|---|---|---|
| **Naiv (Vorjahr)** | 0.163 | 0.210 |
| XGBoost | **0.083** | **0.113** |

**Fazit: Teilerfolg.** XGBoost schlägt die Naiv-Baseline im Testjahr 2024 für REP und Alpha. Bei REP ist das Ergebnis mit Vorsicht zu werten (nur 16 Trainingszeilen, 1 Testjahr). Für Alpha ist das Ergebnis stabiler (~7 000 Beobachtungen, Fehler halbiert). Empfehlung: Naiv als sicherer Basisansatz für REP; für Alpha ist ein XGBoost-Hybrid für instabile Zellen prüfenswert.

------------------------------------------------------------------------

## 6. XGBoost mit historischen Vorgängerdaten (CSV)

**Datei:** `model_xgboost_extended.qmd` / `model_xgboost_extended.html`

**Datenbasis (Code):** Netstyle-CSV 2010–2014 + EFstat-RDA 2018–2024 (REP), ~40 nutzbare Trainingszeilen, Testjahr 2024. **(!) DATENLÜCKE 2015–2017**

Erweiterung von Abschnitt 5. Durch Einbezug der historischen Netstyle-CSV-Daten (anderes Erfassungssystem als RDA) vergrössert sich die Datenmenge von 16 auf ~40 nutzbare Trainingszeilen. Gleiche Lag- und Kompositions-Features wie oben.

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---|---|---|
| **Naiv (Baseline)** | **5.10** | **7.04** |
| XGBoost (2010–2023) | 6.36 | 7.05 |
| LinReg | 7.95 | 10.05 |

**Fazit: Gescheitert.** Die grössere Datenmenge verbessert XGBoost nicht gegenüber Naiv. Mögliche Ursache: strukturelle Unterschiede zwischen Netstyle-CSV und RDA verringern die Konsistenz der Trainingsdaten.

------------------------------------------------------------------------

## 7. Baummodelle im Vergleich (Testjahr 2024)

**Datei:** `model_tree_models.qmd` / `model_tree_models.html`

**Datenbasis (Code):** Netstyle-CSV 2010–2014 + EFstat-RDA 2018–2024 (REP), Testjahr 2024. **(!) DATENLÜCKE 2015–2017**

Unabhängiger Vergleich von XGBoost, Random Forest, ExtraTrees, Decision Tree und LinReg auf identischen Daten. Modellwahl basiert auf Rolling-Year-Validation (nicht direkt auf 2024).

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] |
|---|---|---|
| XGBoost | **3.75** | **5.05** |
| **Naiv** | **5.10** | **7.04** |
| ExtraTrees | 6.94 | 8.55 |
| Random Forest | 7.51 | 9.73 |
| LinReg | 7.95 | 10.05 |
| Decision Tree | 12.67 | 14.65 |

**Fazit:** XGBoost schlägt die Naiv-Baseline im Testjahr 2024. Die Resultate sind als explorative Analyse zu verstehen: Mit kleiner Datenbasis und einem einzigen Testjahr ist Overfitting nicht auszuschliessen.

------------------------------------------------------------------------

## 8. Systematischer Modellvergleich – 15 Methoden

**Datei:** `model_rep_vergleich.qmd` / `model_rep_vergleich.html`

**Datenbasis (Code):** Netstyle-CSV 2010–2014 + EFstat-RDA 2018–2024 (REP), Testjahr 2024. **(!) DATENLÜCKE 2015–2017**

15 Methoden systematisch auf denselben Daten verglichen: Naive, LinReg_recent, Drift, Ensemble_simple, Theta, EWM, Holt (gedämpft), Mean3, Ensemble_weighted, Ridge, XGBoost, Mean5, QuadReg, ETS, ARIMA.

| Rang | Modell | MAE [Mio.] | RMSE [Mio.] | MAPE [%] |
|---|---|---|---|---|
| 1 | **Naiv** | **5.10** | **7.04** | **6.2** |
| 2 | LinReg_recent | 5.76 | 9.68 | 5.7 |
| 3 | Drift | 5.76 | 6.92 | 8.3 |
| 4 | Ensemble_simple | 6.14 | 7.91 | 8.3 |
| 5 | Theta | 6.33 | 8.15 | 8.2 |
| 6 | EWM | 6.49 | 7.99 | 10.7 |
| 7 | Holt_damped | 6.79 | 8.50 | 8.9 |
| 8 | Mean3 | 6.82 | 7.01 | 10.4 |
| 9 | Ensemble_weighted | 6.99 | 9.35 | 8.5 |
| 10 | Ridge | 7.05 | 10.08 | 11.4 |
| 11 | XGBoost | 7.60 | 11.13 | 11.4 |
| 12 | Mean5 | 9.16 | 10.39 | 15.1 |
| 13 | QuadReg | 9.41 | 13.14 | 11.7 |
| 14 | ETS | 13.60 | 18.80 | 14.6 |
| 15 | ARIMA | 13.61 | 18.80 | 14.6 |

**Fazit: Gescheitert.** 0 von 15 Methoden schlagen die Naiv-Baseline. Naiv bleibt die beste verfügbare Methode für diesen Datensatz und Testzeitraum.

------------------------------------------------------------------------

## 9. Baummodelle inkl. Testjahr 2025

**Datei:** `model_tree_models_with_2025.qmd` / `model_tree_models_with_2025.html`

**Datenbasis (Code):** EFstat-RDA 2010–2025 (REP), Testjahre 2024 und 2025

Gleiche Baummodelle wie Abschnitt 7 (XGBoost, Random Forest, ExtraTrees, Decision Tree, LinReg), erweitert mit 2025-Ist-Daten als zweitem Testjahr. Expanding-Window-CV; Modellwahl basiert auf historischer Rolling-Year-Validation.

### Testjahr 2024

| Modell | MAE 2024 [Mio.] |
|---|---|
| **Naiv** | **5.103** |
| Random Forest | 6.782 |
| XGBoost | 6.833 |
| ExtraTrees | 7.478 |
| LinReg | 8.860 |
| Decision Tree | 13.183 |

### Testjahr 2025

| Modell | MAE 2025 [Mio.] |
|---|---|
| LinReg | **21.897** |
| XGBoost | 22.107 |
| Naiv | 22.996 |
| Random Forest | 25.923 |
| ExtraTrees | 26.549 |
| Decision Tree | 36.974 |

**Fazit:** 2024: Naiv gewinnt, alle Modelle schlechter. 2025: LinReg und XGBoost leicht besser als Naiv, aber alle Modelle versagen wegen des massiven Kernenergie-Einbruchs (historisch nicht vorhersehbar).

------------------------------------------------------------------------

## 10. XGBoost eigenständig: Testjahr 2024 und 2025 (strikte Methodik)

**Datei:** `XGBoost_2024_2025_eigenstaendig.qmd` / `XGBoost_2024_2025_eigenstaendig.html`

**Datenbasis (Code):** EFstat-RDA 2010–2024 (REP), separate Training-/Tuning-/Testphasen für 2024 und 2025. **(!) TEXT/CODE** – Die bisherige Beschreibung «CSV 2010–2014 + RDA 2018–2023» trifft nicht zu; der Code lädt alle `.rda`-Dateien rekursiv.

Weiterentwicklung der XGBoost-Experimente mit strikter Expanding-Window-CV: Hyperparameter ausschliesslich auf Daten vor dem Prognosejahr optimiert. Features: lag1/lag2/lag3, 2- und 3-Jahres-Rolling-Mean, Trends, Projektanzahl/-durchschnitt, Strukturbruch-Dummy ab 2022, Kategorienummer, JAHR. Drei Varianten: Full, weniger Features (ohne Differenz-/Ratio-Features), ohne JAHR.

### Testjahr 2024

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---|---|---|---|
| **Naiv (Baseline)** | **5.10** | **7.04** | **6.2** |
| XGBoost weniger Features | 8.22 | 9.43 | 13.5 |
| XGBoost ohne JAHR | 9.28 | 9.68 | 14.0 |
| XGBoost full | 9.69 | 10.20 | 14.3 |

### Testjahr 2025

| Modell | MAE 2025 [Mio.] | RMSE 2025 [Mio.] | MAPE 2025 [%] |
|---|---|---|---|
| XGBoost weniger Features | 21.35 | 25.39 | 132.3 |
| XGBoost ohne JAHR | 21.58 | 25.51 | 132.2 |
| XGBoost full | 22.15 | 25.95 | 133.5 |
| 3-Jahres-Mittel | 22.44 | 27.03 | 133.3 |
| **Naiv (Baseline)** | **23.00** | **28.80** | **137.9** |

**Fazit:** 2024: Gescheitert – strikte Methodik (kein Datenleck zwischen Tuning und Test) führt zu deutlich schlechteren Ergebnissen als in früheren Experimenten. 2025: XGBoost leicht besser als Naiv, aber alle Modelle versagen wegen des Kernenergie-Einbruchs (56.9 → 9.6 Mio. CHF, –83%); die hohen MAPE-Werte sind fast ausschliesslich auf diese Kategorie zurückzuführen.

------------------------------------------------------------------------

## 11. XGBoost mit Hyperparameter-Tuning (REP + Alpha + Gesamtbudget)

**Datei:** `XGBoost_2025.qmd` / `XGBoost_2025.html`

**Datenbasis (Code):**
- REP (Teil A): EFstat-RDA 2010–2024, Testjahr 2024, Prognose 2025. **(!) TEXT/CODE** – Einleitungstext nennt «CSV 2010–2014 + RDA 2018–2024», Code lädt jedoch nur `.rda`-Dateien.
- Alpha (Teil B): `data/2024/Auswertung/owncontribution-factors.csv` (Zell-Ebene; Train 5 975, Test 595 Beobachtungen, Testjahr 2024)

Dreiteiliges Notebook:
- **Teil A (REP):** XGBoost mit Expanding-Window-LOOCV und Grid-Search (~1 500 Parameterkombinationen). Feature-Varianten: full, weniger Features, ohne JAHR. Testjahr 2024; Prognose 2025 mit synthetischen Features.
- **Teil B (Alpha):** Separates XGBoost-Modell auf Zell-Ebene mit festen Hyperparametern; Testjahr = letztes verfügbares Jahr (2024).
- **Teil C (Gesamtbudget):** Kombination REP × (1 + α) = Total (REP + OWN) für 2024 und 2025.

### REP-Prognose – Testjahr 2024

| Modell | MAE 2024 [Mio.] | RMSE 2024 [Mio.] | MAPE 2024 [%] |
|---|---|---|---|
| **Naiv (Baseline)** | **5.103** | — | — |
| XGBoost tuned | 5.944 | 7.028 | 8.1 |
| XGBoost weniger Features | 6.788 | 7.711 | 9.2 |

### Alpha-Prognose – Testjahr 2024 (Zell-Ebene)

| Modell | MAE | RMSE | R² |
|---|---|---|---|
| Naiv (Vorjahr) | 0.1626 | 0.2105 | 0.935 |
| **XGBoost** | **0.0554** | **0.0773** | **0.991** |

### REP-Prognose 2025

Reine Vorhersage – keine Ist-Werte verfügbar, noch nicht verifizierbar.

**Fazit:** REP Testjahr 2024: Gescheitert – Naiv bleibt besser. Alpha Testjahr 2024: XGBoost klar besser als Naiv (MAE halbiert, R² 0.99). Die 2025-Prognose liefert eine Budgetschätzung (REP + OWN pro Oberkategorie), kann aber noch nicht verifiziert werden.
