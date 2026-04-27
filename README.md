# Energieforschungsstatistik (pro4Da)

Projekt im Auftrag des **Bundesamts für Energie (BFE)**. Ziel ist es, die jährliche Energieforschungsstatistik der Schweiz zu analysieren und ein Modell zu entwickeln, das die Forschungskosten für das Folgejahr schätzen kann.

Ansprechperson BFE: Michael Moser (michael.moser@bfe.admin.ch)

**Team FS26:** Alessandro Gregori, Damian Szedalik, Nabil Mikhael, Traver Dinten, Yanis Weber

---

## Projekt-Setup

**Voraussetzungen:** R >= 4.5, RStudio empfohlen, Git installiert

**1. Repository klonen**

```bash
git clone <repository-url>
cd pro4da_weiterentwicklung_der_energieforschungsstatistik
```

**2. Abhängigkeiten installieren**

Das Projekt nutzt `renv` für reproduzierbare Paketversionen. Beim ersten Öffnen in RStudio einmalig ausführen:

```r
install.packages("renv")
renv::restore()
```

**3. Daten aufbereiten**

Die Rohdaten sind nicht im Repository enthalten. Sie werden vom BFE zur Verfügung gestellt und müssen manuell in den Ordner `data/` kopiert werden. Für Details zu Bezug und Ablage siehe `data/data.md`.

Danach einmalig in dieser Reihenfolge ausführen (vom Projekt-Root, z.B. in RStudio):

```r
source("scripts/prepare_data.r")       # Kontaktspalten entfernen (2018-2024)
source("scripts/build_efstat_bis2017.r") # Historische Daten 2010-2017 aufbereiten
```

Details zu beiden Scripts in `scripts/scripts.md`.

---

## Projektstruktur

```
data/
  data.md                            Dokumentation der Datenquellen
scripts/
  prepare_data.r                     Kontaktspalten aus RDA-Files entfernen (einmalig)
  build_efstat_bis2017.r             Historische Daten zusammenführen (einmalig)
  scripts.md                         Dokumentation der Scripts
eda/
  EFstat-Analyse.qmd                 Explorative Datenanalyse (2018-2024)
  Finanzbeitrag_Einbruchanalyse.qmd  Tiefenanalyse Einbruch 2022
  Aufbereitung_bis2017.qmd           Aufbereitungsentscheidungen historische Daten (2010-2017)
  OECD_IEA.qmd                       OECD RD&D Daten: Analyse und IEA-Abgleich
  EDA.md                             Zusammenfassung EDA-Erkenntnisse
models/
  model_linreg.qmd                   Baseline-Prognosemodell + lineare Regression
  model_xgboost.qmd                  XGBoost-Modell
  Alpha-Faktor-Analyse.qmd           Analyse der Eigenleistungsfaktoren
  models.md                          Zusammenfassung Modell-Erkenntnisse
```

---

## Projektstand & nächste Schritte

