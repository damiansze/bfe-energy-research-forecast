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

---

## Daten beschaffen und vorbereiten

Die Rohdaten sind **nicht im Repository** enthalten (gitignoriert). Sie werden vom BFE zur Verfügung gestellt und müssen manuell in den Ordner `data/` kopiert werden. Das Format der Files ist `YYYY-EFstat-Daten.rda`. Im FS26 stehen Daten 2018-2024 zur Verfügung.

Danach einmalig das Bereinigungsscript ausführen, das datenschutzrelevante Kontaktspalten aus den Files entfernt:

```r
# Von Projekt-Root aus ausführen (RStudio-Standard)
source("scripts/prepare_data.r")
```

Wenn die Daten bereits bereinigt sind, gibt das Script für jedes File "Keine Kontaktspalten gefunden" aus und macht keine Änderungen.

---

## Projektstruktur

```
data/              Rohdaten (gitignoriert, vom BFE beziehen)
scripts/
  prepare_data.r   Datenbereinigungs-Script (einmalig ausführen)
eda/
  EFstat-Analyse.qmd              Explorative Datenanalyse
  Finanzbeitrag_Einbruchanalyse.qmd  Tiefenanalyse Einbruch 2022
  EDA.md                          Zusammenfassung EDA-Erkenntnisse
models/
  model_linreg.qmd   Baseline-Prognosemodell (Naiv: 2023 = 2024) + LinReg
  models.md          Zusammenfassung Modell-Erkenntnisse
```

---

## Projektstand & nächste Schritte

