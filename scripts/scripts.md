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

Liest die historischen Rohdaten (MDB bis 2009, CSV 2010-2014, ACCDB 2015-2017) ein, vereinheitlicht die Spaltenstruktur
und schreibt das fertige `data/bis2017-EFstat-Daten.rda`. Einmalig ausführen, sofern das Output-File noch nicht existiert.

**Voraussetzungen:**
- Mac/Linux: `mdbtools` (`brew install mdbtools` / `apt install mdbtools`)
- Windows: Paket `RODBC` + Microsoft Access Database Engine Redistributable

**Bekannte Einschränkungen der historischen Daten bis 2017:**
- `FORSCHUNGSSTELLE`: in MDB- und CSV-Quellen nicht vorhanden -> `NA`
- `PROJEKTTYP`: in MDB aus binären Flags abgeleitet; Koordinationsprojekte werden nicht erfasst