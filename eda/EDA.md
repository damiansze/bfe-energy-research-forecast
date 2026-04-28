# EDA: Key Findings

Vollständige Analyse in `EFstat-Analyse.qmd`. Hier die wichtigsten Erkenntnisse für den schnellen Einstieg.

---

## Datenstruktur

Jedes `.rda`-File enthält Projekte mit vier Finanzkomponenten pro Zeile:

| Typ | Bedeutung | Anteil am Total |
|---|---|---|
| REP | Gemeldeter Projektwert | ~70% |
| OWN | Eigenleistung (Faktor α) | ~22% |
| OHC | Overhead (Faktor β) | ~1% |
| CRD | Koordinationskosten (Faktor γ) | ~3% |

`TOTAL = REP + OWN + OHC + CRD`

Wichtige weitere Spalten:

| Spalte | Beschreibung |
|---|---|
| `JAHR` | Berichtsjahr |
| `FINANZBEITRAG` | Betrag in CHF |
| `TYPE` | Komponente: REP, OWN, OHC, CRD |
| `KLASSE_CH` | Schweizer Klassifikation (28 Klassen) |
| `KLASSE_IEA` | Internationale Klassifikation (116 Klassen) |
| `PROJEKTTYP` | Programmtyp (z.B. SWEET, Aramis, ...) |

**Daten 2010–2017:** Das ältere Erfassungssystem hat nur den direkten Finanzbeitrag gespeichert (= REP). `build_efstat_bis2017.r` rekonstruiert die Komponenten soweit möglich: Für **2015–2017** (ACCDB) werden OHC, OWN und CRD vollständig aus den enthaltenen Faktortabellen berechnet. Für **2010–2014** (CSV) wird OWN teilweise via `owncontribution-factors.csv` berechnet; OHC und CRD sind mangels Faktordaten nicht verfügbar. `EIGENLEISTUNG_DEAKTIVIERT` ist für 2010–2014 aus der CSV-Spalte `Eigenmittel` ableitbar; `OVERHEAD_DEAKTIVIERT` ist `TRUE` für alle CSV-Zeilen (kein OHC berechenbar).

---

## Klassifikationssystem

Die Projekte werden auf zwei Systemen klassifiziert:

- **28 CH-Klassen** (`KLASSE_CH`): Schweizer Klassifikation, hierarchisch nummeriert (z.B. 1.1, 2.1.1)
- **116 IEA-Klassen** (`KLASSE_IEA`): Internationale Entsprechung

Diese werden für Modellierungszwecke im ersten Schritt auf **4 Oberkategorien** aggregiert (erste Ziffer von `KLASSE_CH`):

| Ziffer | Oberkategorie |
|---|---|
| 1 | Energieeffizienz |
| 2 | Erneuerbare Energien |
| 3 | Kernenergie |
| 4 | Querschnittsthemen |

---

## Faktorenanalyse

- **α (OWN/REP)** ist volatil: variiert stark je nach Oberkategorie und Forschungsinstitution
- **β (OHC/REP)** ist stabil: hängt fast ausschliesslich von der Finanzquelle ab (SNF > 0, andere nahe 0)
- **γ (CRD/REP)** ist stabil: ebenfalls finanzquellenabhängig

Für REP-Prognosen können β und γ als weitgehend konstant behandelt werden. α erfordert mehr Aufmerksamkeit.

---

## Bekannte Anomalien

**2021:** Starker Rückgang durch das Auslaufen der SCCER-Programme (Swiss Competence Centers for Energy Research). Betrifft alle Kategorien.

**2022:** Weiterer Rückgang, jedoch aus anderem Grund: Die durchschnittlichen Finanzbeiträge pro Projekt sanken, ohne dass ein einzelner Auslöser identifizierbar ist (kummulierter Effekt über viele Projekte). Details in `Finanzbeitrag_Einbruchanalyse.qmd`.

**2023:** Erholung sichtbar. 2024 setzt diese fort.

---

## Relevanz für Modellierung

Die Anomalien 2021/2022 ziehen OLS-Trendlinien systematisch nach unten. Wer auf Basis der vollen Zeitreihe 2018–2023 extrapoliert, unterschätzt tendenziell den Wert für 2024. Mehr dazu im `models/models.md`.