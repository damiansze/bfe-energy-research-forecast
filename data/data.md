# Daten

## Überblick

Die Rohdaten sind nicht im Repository enthalten (gitignoriert) und werden vom BFE bereitgestellt. Falls Zugriff gegeben wird, sind die aufbereiteten Daten im Teams-Channel (P-pro4d_Weiterentwicklung_Energieforschungsstatistik-M365) unter Shared -\> Kundenkontakt -\> Data_Preprocessed mit unten gelisteten Änderungen verfügbar. Alternativ sind die nicht Preprozessierten Daten in Shared -\> Kundenkontakt -\> EFstat.zip (2018-2024) und files.zip (2010-2017) zu finden.

------------------------------------------------------------------------

## Ursprüngliche Daten (2018-2024)

Zu Projektbeginn wurden folgende Dateien vom BFE erhalten:

```         
2018-EFstat-Daten.rda
2019-EFstat-Daten.rda
2020-EFstat-Daten.rda
2021-EFstat-Daten.rda
2022-EFstat-Daten.rda
2023-EFstat-Daten.rda
2024-EFstat-Daten.rda
```

Jede Datei enthält einen `projects`-Dataframe mit 23 Spalten.

------------------------------------------------------------------------

## Vorgänger-Rohdaten (bis 2017)

Im Projektverlauf wurden zusätzliche Vorgängerdaten erhalten:

| Datei | Zeitraum | Format |
|------------------------|------------------------|------------------------|
| `BFE_bis_2009.mdb` | \~1990-2009 | Microsoft Access MDB |
| `Netstyle-bfe-final-export_2010-2014.CSV` | 2010-2014 | CSV (Semikolon, Latin1) |
| `Energieforschungsstatistik_2015_v2.2.1.accdb` | 2015 | Microsoft Access ACCDB |
| `Energieforschungsstatistik_2016_v1.1.accdb` | 2016 | Microsoft Access ACCDB |
| `Energieforschungsstatistik_2017_v1.1.accdb` | 2017 | Microsoft Access ACCDB |

Diese Quellen haben unterschiedliche Strukturen und Spaltennamen.

### Zusammenführung

Das Script `scripts/build_efstat_bis2017.r` liest alle fünf Quellen ein, normalisiert die Spalten auf das Format der bestehenden RDA-Dateien und speichert es als `bis2017-EFstat-Daten.rda`. Das Skript imputiert wo möglich KLASSE_CH und KLASSE_IEA, sodass diese einheitlich mit den Folgejahren verglichen werden können. Die .rda-Datei beinhaltete ausserdem schlussendlich nur Daten von 2010-2017. Ausführungshinweise in `scripts/scripts.md`.

In `eda/Aufbereitung_bis2017.html` ist die Analyse der Kompatibilität dieser Daten ersichtlich.

------------------------------------------------------------------------

## Datenschutz-Bereinigung

Das Script `scripts/prepare_data.r` entfernt datenschutzrelevante Kontaktspalten (`KONTAKT_NAME`, `KONTAKT_EMAIL` etc.) aus allen RDA-Dateien. Einmalig nach Erhalt der Rohdaten ausführen.

> **Hinweis:** `2010-2017-EFstat-Daten.rda` enthält diese Spalten nicht (werden bereits im Build-Script entfernt).
