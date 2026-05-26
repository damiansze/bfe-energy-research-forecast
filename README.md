# Energieforschungsstatistik (pro4Da)

Projekt im Auftrag des **Bundesamts für Energie (BFE)**. Ziel ist es, die jährliche Energieforschungsstatistik der Schweiz zu analysieren und ein Modell zu entwickeln, das die Forschungskosten für das Folgejahr schätzen kann.

Ansprechperson BFE: Michael Moser ([michael.moser\@bfe.admin.ch](mailto:michael.moser@bfe.admin.ch){.email})

**Team FS26:** Alessandro Gregori, Damian Szedalik, Nabil Mikhael, Traver Dinten, Yanis Weber

------------------------------------------------------------------------

## Projekt-Setup

**Voraussetzungen:** R \>= 4.5, RStudio empfohlen, Git installiert

**1. Repository klonen**

``` bash
git clone <repository-url>
cd pro4da_weiterentwicklung_der_energieforschungsstatistik
```

**2. Abhängigkeiten installieren**

Das Projekt nutzt `renv` für reproduzierbare Paketversionen. Beim ersten Öffnen in RStudio einmalig ausführen:

``` r
install.packages("renv")
renv::restore()
```

**3. Daten aufbereiten**

Die Rohdaten sind nicht im Repository enthalten. Sie werden vom BFE zur Verfügung gestellt und müssen manuell in den Ordner `data/` kopiert werden. Für Details zu Bezug und Ablage siehe `data/data.md`.

Danach einmalig in dieser Reihenfolge ausführen (vom Projekt-Root, z.B. in RStudio):

``` r
source("scripts/prepare_data.r")       # Kontaktspalten entfernen (2018-2024)
source("scripts/build_efstat_bis2017.r") # Vorgängerdaten 2010-2017 aufbereiten
```

Details zu beiden Scripts in `scripts/scripts.md`.

------------------------------------------------------------------------

## Projektstruktur

```         
pro4Da_Abschlussbericht.docx           Abschlussbericht mit Methodik, Ergebnissen und Pendenzenliste

data/
  data.md                              Dokumentation der Datenquellen und Bezugswege

scripts/
  scripts.md                           Dokumentation der Scripts mit Aufbereitungsentscheiden
  prepare_data.r                       Kontaktspalten aus RDA-Files entfernen (einmalig)
  build_efstat_bis2017.r               Vorgängerdaten zusammenführen (einmalig)

eda/
  EDA.md                               Zusammenfassung der EDA-Erkenntnisse
  EFstat-Analyse.qmd                   Explorative Datenanalyse (2018-2024)
  Aufbereitung_bis2017.qmd             Aufbereitungsentscheidungen Vorgängerdaten (2010-2017)
  Finanzbeitrag_Einbruchanalyse.qmd    Tiefenanalyse Finanzeinbruch 2022
  Vertragslaufzeit-Analyse.qmd         Finanzbeiträge über Vertragslaufzeit verteilt
  OECD_IEA.qmd                         OECD RD&D Daten: Analyse und IEA-Abgleich

models/
  models.md                            Zusammenfassung aller Modell-Erkenntnisse
  model_*.qmd                          Modellexperimente (Details und Ergebnisse in models.md)
  Alpha-Faktor-Analyse.qmd             Analyse der Eigenleistungsfaktoren (α)
  model_rep_vergleich.qmd              Systematischer Vergleich von 15 Methoden
  XGBoost_2024_2025_eigenstaendig.qmd  XGBoost mit strikter Expanding-Window-CV (2024 + 2025)
  XGBoost_2025.qmd                     Finales Modell: REP + Alpha + 2025-Prognose
```

------------------------------------------------------------------------

## Rückfragen an das Vorgängerteam (FS26)

Der Report pro4Da_Abschlussbericht.docx/.pdf gibt einen Überblick über die gefundenen Sackgassen, Gedankengänge und Ergebnisse. Bei Fragen zum Projekt darf sich das Folgeteam trotzdem jederzeit an uns wenden. Die nachfolgende Tabelle zeigt, wer für welche Themen am besten ansprechbar ist.

| Thema | Ansprechperson |
|------------------------------------|------------------------------------|
| EDA, Alpha-Faktor-Analyse, Zeitreihenmodelle | Alessandro Gregori |
| EDA, Vertragslaufzeit-Analyse | Yanis Weber |
| Datenaufbereitung, Skripte, LinReg, Anomalie-Analyse 2021/2022 | Damian Szedalik |
| Baummodelle, XGBoost (REP + Alpha + Hyperparameter-Tuning), 2025-Prognose | Traver Dinten, Yanis Weber |
| Externe Indikatoren, OECD/IEA-Abgleich | Nabil Mikhael |

------------------------------------------------------------------------

## Projektstand

Die REP-Prognose (gemeldete Projektwerte, \~70 % des Totals) konnte nicht zuverlässig verbessert werden. Die Naive-Prognose (Vorjahreswert) bleibt für REP der stabilste/stärkste Ansatz. Für die α-Faktoren liefert XGBoost hingegen eine erste Verbesserung.

**Offene Richtungen für ein Folgeteam:**

-   **Plausibilisierung 2025:** 2025-Prognose mit dem BFE abgleichen, sobald der tatsächliche Betrag vorliegt
-   **Laufende Prognose (Ziel 2):** Auf Basis der Vertragslaufzeit-Analyse ein Modell entwickeln, das bereits gebundene Mittel und Frühindikatoren während des Jahres kombiniert
-   **Projekt-Ebene statt Aggregat:** Auf Einzel-Projekt-/Institutebene arbeiten
-   **Deep Learning + externe Daten:** Deep-Learning-Modelle (z.B. mit Zeitgewichtungskomponente) in Kombination mit externen Indikatoren (Ölpreis, BIP, F&E-Budgets) testen
-   **Agentenbasierte Modellierung:** Institute als individuelle Agenten modellieren, um Portfolioeffekte und institutionelles Verhalten abzubilden
-   **Externe Einflussfaktoren vertiefen:** Mehr Fokus auf die Frage legen, welche externen Faktoren die Institute direkt beeinflussen (z.B. politische Förderperioden, internationale Konjunktur)
-   **Bayesianische Ansätze:** Für Unsicherheitsquantifizierung prüfen
-   **Vertragslaufzeit:** Vertragslaufzeit als alternative Modellierungsbasis versuchen
