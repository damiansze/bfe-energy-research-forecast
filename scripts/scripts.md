---
title: "Scripts"
output: html_document
---

# Scripts

Alle Scripts werden vom Projekt-Root aus ausgeführt (RStudio-Standard).

## prepare_data.r

Entfernt datenschutzrelevante Kontaktspalten (Name, Adresse, E-Mail) aus den jährlichen `YYYY-EFstat-Daten.rda`-Files.
Einmalig nach Erhalt der Rohdaten ausführen. Bereits bereinigte Files werden unverändert gelassen.

## build_efstat_bis2017.r

Liest die historischen Rohdaten (MDB bis 2009, CSV 2010-2014, ACCDB 2015-2017) ein, bereinigt KLASSE_CH und KLASSE_IEA und schreibt `data/bis2017-EFstat-Daten.rda`. Die Entscheidungsgrundlage für jeden Aufbereitungsschritt ist in `eda/Aufbereitung_bis2017.html` dokumentiert.

**Voraussetzungen:**
- Mac/Linux: `mdbtools` (`brew install mdbtools` / `apt install mdbtools`)
- Windows: Paket `RODBC` + Microsoft Access Database Engine Redistributable

**Wichtige Entscheidungen und Einschränkungen:**

- **MDB (bis 2009) ausgeschlossen:** Das IEA-Klassifikationssystem der MDB verwendet eine alte Punkt-Notation (z.B. `4.2`, `3.1.2`), die nicht auf das aktuelle System gemappt werden kann. Zudem fehlen die Jahre 2004 und 2005 vollständig. Der finale Datensatz deckt daher nur 2010-2017 ab.
- **KLASSE_CH Bereinigung:** Whitespace wird normalisiert, `2.8 Stauanlagen` wird auf die entsprechende Wasserkraft-Kategorie gemappt, und verbleibende Codes werden per vollständigem Punkt-Notation-Präfix auf aktuelle Labels abgeglichen (nur eindeutige Treffer).
- **KLASSE_IEA Bereinigung:** Tippfehler werden korrigiert, 3 veraltete Aggregatkategorien werden manuell gemappt (89 zu 8, 72 zu 73, 37 zu 39), danach erfolgt ein Prefix-Mapping gegen `all_ref_iea` (2018-2024), ein erweitertes manuelles Mapping und ein automatischer Fallback auf den nächsten verfügbaren Unallocated-Code in derselben Kategorie.
- **OHC/OWN/CRD für 2015–2017 berechnet:** Die ACCDB-Dateien enthalten drei Faktortabellen (`tblOverheadCompensationFactors`, `tblOwnContributionFactors`, `tblCoordinationCostFactors`). Aus diesen werden OHC/OWN/CRD analog zu 2018–2024 als separate Zeilen berechnet (Formeln: `OHC = REP × OVERHEAD`, `OWN = REP × EIGENMITTEL`, `CRD = REP × OVERHEAD`).
- **OWN für 2010–2014 teilweise berechnet:** Das Netstyle-CSV enthält eine Spalte `Eigenmittel` (Ja/Nein) -> `EIGENLEISTUNG_DEAKTIVIERT`. OWN-Zeilen werden via `EFstat/2024/Auswertung/owncontribution-factors.csv` berechnet (Faktoren für 2010–2024), sofern ein passender Eintrag existiert. OHC und CRD sind für 2010–2014 nicht berechenbar (keine SNF-Projekte im CSV bzw. keine CRD-Faktordatei).
- **OVERHEAD_DEAKTIVIERT / EIGENLEISTUNG_DEAKTIVIERT:** In ACCDB (2015–2017) direkt aus den Faktortabellen. Im Netstyle-CSV (2010–2014): `EIGENLEISTUNG_DEAKTIVIERT` aus der Spalte `Eigenmittel` (Ja -> `TRUE`), `OVERHEAD_DEAKTIVIERT = TRUE` für alle CSV-Zeilen (kein OHC berechenbar, de facto deaktiviert).
- **2 FINANZBEITRAG-NAs entfernt:** Zwei ETHZ-Projekte aus 2015 ohne Finanzbeitrag werden am Ende gefiltert.
- **FORSCHUNGSSTELLE:** In CSV-Quelle nicht vorhanden -> `NA`.
- **PROGRAMM:** In CSV-Quelle nicht vorhanden -> `NA`.
