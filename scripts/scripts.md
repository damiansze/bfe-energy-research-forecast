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
- **KLASSE_IEA Bereinigung:** Tippfehler werden korrigiert, 3 veraltete Aggregatkategorien werden manuell gemappt (89→8, 72→73, 37→39), danach erfolgt ein Prefix-Mapping gegen `all_ref_iea` (2018-2024), ein erweitertes manuelles Mapping (nur wenn Zielcode in `all_ref_iea` existiert) und ein automatischer Fallback auf den nächsten verfügbaren Unallocated-Code in derselben Kategorie.
- **2 FINANZBEITRAG-NAs entfernt:** Zwei ETHZ-Projekte aus 2015 ohne Finanzbeitrag werden am Ende gefiltert.
- **FORSCHUNGSSTELLE:** In CSV-Quelle nicht vorhanden → `NA`.
- **PROGRAMM:** In CSV-Quelle nicht vorhanden → `NA`.
