library(readr)

# Externe Abhängigkeit für Zugriff auf .mdb/.accdb unter Unix
MDB_EXPORT <- "/opt/homebrew/bin/mdb-export"

read_mdb_table <- function(db_path, table_name) {
  out <- system2(MDB_EXPORT, args = c(db_path, table_name), stdout = TRUE, stderr = NULL)
  suppressMessages(read_csv(paste(out, collapse = "\n"), show_col_types = FALSE))
}

# Löst Inkonsistenzen bei Feldnamen über verschiedene Datenbank-Generationen
col_val <- function(df, ...) {
  for (nm in c(...)) {
    if (nm %in% names(df)) return(df[[nm]])
  }
  rep(NA, nrow(df))
}

parse_mdb_date <- function(x) {
  as.Date(as.character(x), format = "%m/%d/%y %H:%M:%S")
}

# Schemavorgabe für Merging mit aktuellen Daten (ab 2018)
target_cols <- c(
  "VERTRAG_TITEL", "VERTRAG_NUMMER", "FORSCHUNGSSTELLE", "INSTITUTION",
  "VERTRAG_BEGINN", "VERTRAG_ENDE", "PROJEKTTYP", "FORSCHUNGSSTAETTE",
  "KLASSE_CH", "KLASSE_IEA", "VERTRAG_ACRONYM", "FINANZBEITRAG",
  "FINANZQUELLE", "JAHR", "DATENHERKUNFT", "URL",
  "OVERHEAD_DEAKTIVIERT", "EIGENLEISTUNG_DEAKTIVIERT", "VERTRAG_DEAKTIVIERT",
  "PROJEKTID", "VERTRAGSID", "PROGRAMM", "TYPE"
)

align_cols <- function(df) {
  for (col in target_cols) {
    if (!col %in% names(df)) df[[col]] <- NA
  }
  df[, target_cols, drop = FALSE]
}

## Import ACCDB (2015–2017)
read_accdb_data <- function(accdb_path) {
  df <- as.data.frame(read_mdb_table(accdb_path, "tblImportData"))
  
  # Datenschutz: Kontaktfelder entfernen
  drop_cols <- c("ID", grep("^KONTAKT_", names(df), value = TRUE))
  df <- df[, setdiff(names(df), drop_cols), drop = FALSE]
  
  df$VERTRAG_BEGINN            <- parse_mdb_date(df$VERTRAG_BEGINN)
  df$VERTRAG_ENDE              <- parse_mdb_date(df$VERTRAG_ENDE)
  df$OVERHEAD_DEAKTIVIERT      <- as.logical(as.integer(df$OVERHEAD_DEAKTIVIERT))
  df$EIGENLEISTUNG_DEAKTIVIERT <- as.logical(as.integer(df$EIGENLEISTUNG_DEAKTIVIERT))
  df$VERTRAG_DEAKTIVIERT       <- as.logical(as.integer(df$VERTRAG_DEAKTIVIERT))
  df$FINANZBEITRAG             <- as.numeric(df$FINANZBEITRAG)
  df$JAHR                      <- as.integer(df$JAHR)
  
  align_cols(df)
}

accdb_2015 <- read_accdb_data("data/Energieforschungsstatistik_2015_v2.2.1.accdb")
accdb_2016 <- read_accdb_data("data/Energieforschungsstatistik_2016_v1.1.accdb")
accdb_2017 <- read_accdb_data("data/Energieforschungsstatistik_2017_v1.1.accdb")

## Import CSV (2010–2014)
csv_raw <- read.csv2(
  "data/Netstyle-bfe-final-export_2010-2014.CSV",
  fileEncoding = "latin1",
  stringsAsFactors = FALSE,
  na.strings = c("", "n/a", "NA")
)

# Robustheit gegen Encoding-Varianten bei Umlauten
forst_col <- grep("Forschungsst", names(csv_raw), value = TRUE)[1]

csv_projects <- data.frame(
  VERTRAG_TITEL             = csv_raw$Projektname,
  VERTRAG_NUMMER            = csv_raw$Vertrags.Nr.,
  FORSCHUNGSSTELLE          = NA_character_,
  INSTITUTION               = csv_raw$Institution.Firma,
  VERTRAG_BEGINN            = as.Date(csv_raw$Startdatum, format = "%d.%m.%Y"),
  VERTRAG_ENDE              = as.Date(csv_raw$Enddatum,   format = "%d.%m.%Y"),
  PROJEKTTYP                = csv_raw$Projekttyp,
  FORSCHUNGSSTAETTE         = csv_raw[[forst_col]],
  KLASSE_CH                 = csv_raw$Klassifizierung.I..CH,
  KLASSE_IEA                = csv_raw$Klassifizierung.I..IEA,
  VERTRAG_ACRONYM           = NA_character_,
  FINANZBEITRAG             = as.numeric(gsub(",", ".", csv_raw$Betrag)),
  FINANZQUELLE              = csv_raw$Finanzquelle,
  JAHR                      = as.integer(csv_raw$Jahr),
  DATENHERKUNFT             = "Netstyle",
  URL                       = csv_raw$Website,
  OVERHEAD_DEAKTIVIERT      = FALSE,
  EIGENLEISTUNG_DEAKTIVIERT = FALSE,
  VERTRAG_DEAKTIVIERT       = FALSE,
  PROJEKTID                 = as.character(csv_raw$Projektbogen),
  VERTRAGSID                = NA_character_,
  PROGRAMM                  = NA_character_,
  TYPE                      = NA_character_,
  stringsAsFactors          = FALSE
)

# Ausschluss von Null-Einträgen zur Bereinigung der Statistik
csv_projects <- csv_projects[!is.na(csv_projects$FINANZBEITRAG) & csv_projects$FINANZBEITRAG != 0, ]

## Import Legacy MDB (bis 2009)
mdb_path <- "data/BFE_bis_2009.mdb"

li_tables <- list(
  list(table = "Li_08_09",       year1 = 2008, year2 = 2009),
  list(table = "Li_06_07",       year1 = 2006, year2 = 2007),
  list(table = "old Li_04_05",   year1 = 2004, year2 = 2005),
  list(table = "old_Li_02_03",   year1 = 2002, year2 = 2003),
  list(table = "old Li 00 / 01", year1 = 2000, year2 = 2001),
  list(table = "old Li 98 / 99", year1 = 1998, year2 = 1999),
  list(table = "old Li 96 / 97", year1 = 1996, year2 = 1997),
  list(table = "old Li 94 / 95", year1 = 1994, year2 = 1995),
  list(table = "old Li 92 / 93", year1 = 1992, year2 = 1993),
  list(table = "old Li 90 / 91", year1 = 1990, year2 = 1991)
)

# Wide-to-Long Transformation (alte Tabellen führen 2 Jahre pro Zeile)
make_fin_rows <- function(base_df, src_df, col1_names, col2_names, year1, year2,
                          finq_fixed = NULL, finq_col_names = NULL) {
  result_list <- list()
  
  for (i in 1:2) {
    col_names <- if (i == 1) col1_names else col2_names
    yr        <- if (i == 1) year1 else year2
    
    col_nm <- col_names[col_names %in% names(src_df)][1]  # <-- src_df statt base_df
    if (is.na(col_nm)) next
    
    amt <- suppressWarnings(as.numeric(src_df[[col_nm]]))
    idx <- !is.na(amt) & amt != 0
    if (!any(idx)) next
    
    r <- base_df[idx, , drop = FALSE]
    r$FINANZBEITRAG <- amt[idx]
    r$JAHR <- yr
    
    if (!is.null(finq_fixed)) {
      r$FINANZQUELLE <- finq_fixed
    } else {
      finq_col <- finq_col_names[finq_col_names %in% names(src_df)][1]  # <-- src_df
      r$FINANZQUELLE <- if (!is.na(finq_col)) src_df[[finq_col]][idx] else NA_character_
    }
    
    result_list[[length(result_list) + 1]] <- r
  }
  
  if (length(result_list) == 0) return(NULL)
  do.call(rbind, result_list)
}

process_li_table <- function(df, year1, year2) {
  base <- data.frame(
    VERTRAG_TITEL     = col_val(df, "PROJEKTNAME"),
    VERTRAG_NUMMER    = col_val(df, "BFENR"),
    FORSCHUNGSSTELLE  = NA_character_,
    INSTITUTION       = col_val(df, "FIRMA"),
    VERTRAG_BEGINN    = parse_mdb_date(col_val(df, "STARTDATUM", "PSTART")),
    VERTRAG_ENDE      = parse_mdb_date(col_val(df, "ENDDATUM",   "PENDE")),
    PROJEKTTYP        = ifelse(
      as.integer(col_val(df, "GRUNDLAGENFORSCHUNG", "GRUNDLAGEN")) == 1,
      "Grundlagenforschung",
      ifelse(
        as.integer(col_val(df, "ANGEWANDTEFORSCHUNG", "ANGEWANDT")) == 1,
        "angewandte Forschung",
        NA_character_
      )
    ),
    FORSCHUNGSSTAETTE = col_val(df, "FORSCHUNGSSTAETTE"),
    KLASSE_CH         = col_val(df, "CHNEUFein"),
    KLASSE_IEA        = col_val(df, "IEANEU", "IEA"),
    VERTRAG_ACRONYM   = NA_character_,
    FINANZBEITRAG     = NA_real_,
    FINANZQUELLE      = NA_character_,
    JAHR              = NA_integer_,
    DATENHERKUNFT     = "BFE_Datenbank",
    URL               = NA_character_,
    OVERHEAD_DEAKTIVIERT      = FALSE,
    EIGENLEISTUNG_DEAKTIVIERT = FALSE,
    VERTRAG_DEAKTIVIERT       = FALSE,
    PROJEKTID         = as.character(col_val(df, "BFEPROJEKTNR")),
    VERTRAGSID        = NA_character_,
    PROGRAMM          = col_val(df, "BFEPROGRAMMNAME", "PROGNAME"),
    TYPE              = NA_character_,
    stringsAsFactors  = FALSE
  )
  
  fin_specs <- list(
    list(c("BFE1"),              c("BFE2"),    "BFE",    NULL),
    list(c("SRETH1"),            c("SRETH2"),  "ETH-Rat", NULL),
    list(c("NF1"),               c("NF2"),     "SNF",     NULL),
    list(c("KTI1"),              c("KTI2"),    "KTI",     NULL),
    list(c("BBW1"),              c("BBW2"),    "BBW",     NULL),
    list(c("EU1"),               c("EU2"),     "EU",      NULL),
    list(c("KANTON1", "KANT1"),  c("KANTON2", "KANT2"), NULL, c("KANTONFINANZQUELLE", "KANTFINQ")),
    list(c("BUND1"),             c("BUND2"),   NULL, c("BUNDFINANZQUELLE", "BUNDFINQ")),
    list(c("WEITERE1", "DIV1"),  c("WEITERE2", "DIV2"), NULL, c("WEITEREFINANZQUELLE", "WEITEREFINQ"))
  )
  
  rows_list <- lapply(fin_specs, function(spec) {
    make_fin_rows(base, df, spec[[1]], spec[[2]], year1, year2,  # df neu hinzugefügt
                  finq_fixed = spec[[3]], finq_col_names = spec[[4]])
  })
  
  result <- do.call(rbind, Filter(Negate(is.null), rows_list))
  if (is.null(result) || nrow(result) == 0) return(NULL)
  align_cols(result)
}

mdb_parts <- lapply(li_tables, function(tbl) {
  cat("Lese MDB-Tabelle:", tbl$table, "...\n")
  df <- tryCatch(
    as.data.frame(read_mdb_table(mdb_path, tbl$table)),
    error = function(e) { message("Zugriff gescheitert: ", e$message); NULL }
  )
  if (is.null(df) || nrow(df) == 0) return(NULL)
  
  tryCatch(
    process_li_table(df, tbl$year1, tbl$year2),
    error = function(e) { message("Fehler in ", tbl$table, ": ", e$message); NULL }
  )
})

mdb_data <- do.call(rbind, Filter(Negate(is.null), mdb_parts))

## Zusammenführung & Export
projects <- rbind(mdb_data, csv_projects, accdb_2015, accdb_2016, accdb_2017)

projects$VERTRAG_BEGINN            <- as.Date(projects$VERTRAG_BEGINN)
projects$VERTRAG_ENDE              <- as.Date(projects$VERTRAG_ENDE)
projects$FINANZBEITRAG             <- as.numeric(projects$FINANZBEITRAG)
projects$JAHR                      <- as.integer(projects$JAHR)
projects$OVERHEAD_DEAKTIVIERT      <- as.logical(projects$OVERHEAD_DEAKTIVIERT)
projects$EIGENLEISTUNG_DEAKTIVIERT <- as.logical(projects$EIGENLEISTUNG_DEAKTIVIERT)
projects$VERTRAG_DEAKTIVIERT       <- as.logical(projects$VERTRAG_DEAKTIVIERT)


# KLASSE_CH Imputation für MDB-Daten (Zahlencode → voller Label)

# Referenz-Mapping aus dem neuesten verfügbaren RDA laden
ref_env <- new.env()
load("data/2018-EFstat-Daten.rda", envir = ref_env)

klasse_ch_map <- ref_env$projects %>%
  dplyr::filter(!is.na(KLASSE_CH)) %>%
  dplyr::distinct(KLASSE_CH) %>%
  dplyr::mutate(code = stringr::str_extract(KLASSE_CH, "^[0-9]+\\.[0-9]+(\\.[0-9]+)?")) %>%
  dplyr::filter(!is.na(code)) %>%
  dplyr::rename(KLASSE_CH_VOLL = KLASSE_CH)

# Vor Imputation: wie viele MDB-Zeilen haben einen Zahlencode?
n_vor <- sum(projects$DATENHERKUNFT == "BFE_Datenbank" &
               !is.na(projects$KLASSE_CH), na.rm = TRUE)

projects <- projects %>%
  dplyr::left_join(klasse_ch_map, by = c("KLASSE_CH" = "code")) %>%
  dplyr::mutate(KLASSE_CH = dplyr::if_else(
    DATENHERKUNFT == "BFE_Datenbank" & !is.na(KLASSE_CH_VOLL),
    KLASSE_CH_VOLL,
    KLASSE_CH
  )) %>%
  dplyr::select(-KLASSE_CH_VOLL)

# Nach Imputation: wie viele konnten gematchet werden?
n_nach <- sum(projects$DATENHERKUNFT == "BFE_Datenbank" &
                projects$KLASSE_CH %in% klasse_ch_map$KLASSE_CH_VOLL, na.rm = TRUE)

cat("KLASSE_CH Imputation MDB: ", n_nach, "von", n_vor, "Codes gematchet\n")

# KLASSE_CH + KLASSE_IEA: Inkompatible Labels auf neue Labels mappen
ch_map_ref <- tibble::tibble(KLASSE_CH = unique(na.omit(ref_env$projects$KLASSE_CH))) %>%
  dplyr::mutate(code = stringr::str_extract(KLASSE_CH, "^[0-9]+\\.[0-9]+(\\.[0-9]+)?")) %>%
  dplyr::filter(!is.na(code)) %>%
  dplyr::rename(neu_label = KLASSE_CH)

iea_map_ref <- tibble::tibble(KLASSE_IEA = unique(na.omit(ref_env$projects$KLASSE_IEA))) %>%
  dplyr::mutate(code = stringr::str_extract(KLASSE_IEA, "^[0-9]+")) %>%
  dplyr::filter(!is.na(code)) %>%
  dplyr::rename(neu_label = KLASSE_IEA)

ch_inkomp_map <- projects %>%
  dplyr::filter(!is.na(KLASSE_CH), !KLASSE_CH %in% ch_map_ref$neu_label) %>%
  dplyr::distinct(KLASSE_CH) %>%
  dplyr::mutate(code = stringr::str_extract(KLASSE_CH, "^[0-9]+\\.[0-9]+(\\.[0-9]+)?")) %>%
  dplyr::left_join(ch_map_ref, by = "code") %>%
  dplyr::filter(!is.na(neu_label)) %>%
  dplyr::select(alt = KLASSE_CH, neu = neu_label)

iea_inkomp_map <- projects %>%
  dplyr::filter(!is.na(KLASSE_IEA), !KLASSE_IEA %in% iea_map_ref$neu_label) %>%
  dplyr::distinct(KLASSE_IEA) %>%
  dplyr::mutate(code = stringr::str_extract(KLASSE_IEA, "^[0-9]+")) %>%
  dplyr::left_join(iea_map_ref, by = "code") %>%
  dplyr::filter(!is.na(neu_label)) %>%
  dplyr::select(alt = KLASSE_IEA, neu = neu_label)

projects <- projects %>%
  dplyr::left_join(ch_inkomp_map, by = c("KLASSE_CH" = "alt")) %>%
  dplyr::mutate(KLASSE_CH = dplyr::if_else(!is.na(neu), neu, KLASSE_CH)) %>%
  dplyr::select(-neu) %>%
  dplyr::left_join(iea_inkomp_map, by = c("KLASSE_IEA" = "alt")) %>%
  dplyr::mutate(KLASSE_IEA = dplyr::if_else(!is.na(neu), neu, KLASSE_IEA)) %>%
  dplyr::select(-neu)

cat("KLASSE_CH Label-Imputation:", nrow(ch_inkomp_map), "Labels ersetzt\n")
cat("KLASSE_IEA Label-Imputation:", nrow(iea_inkomp_map), "Labels ersetzt\n")

projects <- projects %>%
  filter(JAHR >= 2006, JAHR <= 2017)

projects <- projects %>%
  filter(!is.na(FINANZBEITRAG))

cat("Nach NA-Entfernung FINANZBEITRAG:", nrow(projects), "Zeilen\n")

save(projects, file = "data/bis2017-EFstat-Daten.rda")