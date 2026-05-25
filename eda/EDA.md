# EDA: Key Findings

Die EDA verteilt sich auf fünf Notebooks: `EFstat-Analyse.qmd` (Hauptanalyse 2018-2024), `Aufbereitung_bis2017.qmd` (Vorgängerdaten), `Finanzbeitrag_Einbruchanalyse.qmd` (Analyse 2022), `Vertragslaufzeit-Analyse.qmd` (alternative Datenperspektive) und `OECD_IEA.qmd` (externe Daten).

------------------------------------------------------------------------

## Datenstruktur

Jedes `.rda`-File enthält Projekte mit vier Finanzkomponenten pro Zeile:

| Typ | Bedeutung                      | Anteil am Total (2018-2024) |
|-----|--------------------------------|-----------------------------|
| REP | Gemeldeter Projektwert         | 69-74%                      |
| OWN | Eigenleistung (Faktor α)       | 23-29%                      |
| OHC | Overhead (Faktor β)            | 0.6-0.8%                    |
| CRD | Koordinationskosten (Faktor γ) | 2.0-2.4%                    |

`TOTAL = REP + OWN + OHC + CRD`

Wichtige weitere Spalten:

| Spalte          | Beschreibung                                |
|-----------------|---------------------------------------------|
| `JAHR`          | Berichtsjahr                                |
| `FINANZBEITRAG` | Betrag in CHF                               |
| `TYPE`          | Komponente: REP, OWN, OHC, CRD              |
| `KLASSE_CH`     | Schweizer Klassifikation (28 Klassen)       |
| `KLASSE_IEA`    | Internationale Klassifikation (116 Klassen) |

------------------------------------------------------------------------

## Klassifikationssystem

Die Projekte werden auf zwei Systemen klassifiziert:

-   **28 CH-Klassen** (`KLASSE_CH`): Schweizer Klassifikation, hierarchisch nummeriert (z.B. 1.1, 2.1.1)
-   **116 IEA-Klassen** (`KLASSE_IEA`): Internationale Entsprechung

Für die Analyse werden die CH-Klassen auf **4 Oberkategorien** aggregiert (erste Ziffer von `KLASSE_CH`):

| Ziffer | Oberkategorie        |
|--------|----------------------|
| 1      | Energieeffizienz     |
| 2      | Erneuerbare Energien |
| 3      | Kernenergie          |
| 4      | Querschnittsthemen   |

------------------------------------------------------------------------

## REP-Zeitreihe (2018-2024)

REP liegt pro Jahr zwischen 261 und 313 Mio. CHF. 2021 und 2022 brechen die Werte ein, 2023 folgt eine Erholung, die sich 2024 fortsetzt.

------------------------------------------------------------------------

## Anomalien 2021 und 2022

**2021:** Starker Rückgang durch das Auslaufen der SCCER-Programme (Swiss Competence Centers for Energy Research). Betrifft alle Kategorien.

**2022:** Weiterer Rückgang aus einem anderen Grund. Die durchschnittlichen Finanzbeiträge pro Projekt sanken, ohne dass ein einzelner Auslöser identifizierbar ist. Es sind nicht deutlich weniger neue Projekte gestartet worden und es fällt kein einzelner grosser Programmtyp weg. Der Rückgang ist ein kumulierter Effekt über viele Projekte. Details in `Finanzbeitrag_Einbruchanalyse.qmd`.

**2023 und 2024:** Erholung sichtbar.

------------------------------------------------------------------------

## Faktorenanalyse α, β, γ

Die drei Faktoren beschreiben das Verhältnis der Finanzkomponenten zu REP:

| Faktor | Formel    | Bereich (2018-2024) | Stabilität |
|--------|-----------|---------------------|------------|
| α      | OWN / REP | 0.31-0.42           | volatil    |
| β      | OHC / REP | 0.008-0.011         | stabil     |
| γ      | CRD / REP | 0.029-0.033         | stabil     |

α variiert stark je nach Oberkategorie und Forschungsinstitution. β hängt fast ausschliesslich von der Finanzquelle ab (SNF hat OHC \> 0, andere nahe 0). γ ist ebenfalls finanzquellenabhängig. Für REP-Prognosen können β und γ als weitgehend konstant behandelt werden. Detaillierte Analyse in `Alpha-Faktor-Analyse.qmd`.

------------------------------------------------------------------------

## Vorgängerdaten (2010-2017)

Das ältere Erfassungssystem hat nur den direkten Finanzbeitrag gespeichert (= REP). `build_efstat_bis2017.r` rekonstruiert die Komponenten soweit möglich. Für 2015-2017 (ACCDB) sind OHC, OWN und CRD vollständig verfügbar. Für 2010-2014 (CSV) ist nur OWN teilweise berechenbar; OHC und CRD fehlen. Die Daten vor 2010 wurden zudem ausgeschlossen, da diese alte IEA Klassifikationen nutzen. Alle Aufbereitungsentscheidungen sind in `Aufbereitung_bis2017.qmd` dokumentiert. \

------------------------------------------------------------------------

## Externe Daten

In `OECD_IEA.qmd` wurden öffentliche Energieforschungsbudgets aus der OECD-Datenbank gesichtet und auf Korrelation mit den Schweizer Daten geprüft. Verglichene Länder: Schweden, Finnland, Frankreich, Österreich, Italien, Deutschland, Norwegen. Die Analyse ist noch nicht abgeschlossen und die externen Daten wurden noch nicht in Modelle integriert.

------------------------------------------------------------------------

## Alternativer Ansatz: Vertragslaufzeit

**File:** `Vertragslaufzeit-Analyse.qmd` \| **Datenbasis:** 2018-2024 (RDA)

Die Jahresdateien enthalten dieselben Verträge mehrfach, da laufende Projekte in jedem Berichtsjahr neu erfasst werden. Dadurch verzerren Snapshots die zeitliche Verteilung der gebundenen Mittel. Dieser Ansatz dedupliziert die Verträge und verteilt den Finanzbeitrag proportional auf die tatsächliche Vertragslaufzeit.

Das Resultat zeigt pro Kalenderjahr und Oberkategorie, wie viel Geld effektiv an laufende Verträge gebunden war. Zusätzlich werden bereits gebundene Mittel für zukünftige Jahre sichtbar (abgeschlossene Verträge, die noch laufen), was für Prognosen direkt nutzbar ist.

Die Aufbereitung ist abgeschlossen. Der nächste Schritt wäre, auf Basis dieser laufzeitkorrigierten Jahreswerte ein Prognosemodell aufzubauen.
