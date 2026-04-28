library(tidyverse)

MDB_EXPORT <- "/opt/homebrew/bin/mdb-export"

# ── Hilfsfunktionen ──────────────────────────────────────────────────────────

read_mdb_table <- function(db_path, table_name) {
  out <- system2(MDB_EXPORT, args = c(db_path, table_name), stdout = TRUE, stderr = NULL)
  suppressMessages(read_csv(paste(out, collapse = "\n"), show_col_types = FALSE))
}

col_val <- function(df, ...) {
  for (nm in c(...)) {
    if (nm %in% names(df)) return(df[[nm]])
  }
  rep(NA, nrow(df))
}

parse_mdb_date <- function(x) {
  as.Date(as.character(x), format = "%m/%d/%y %H:%M:%S")
}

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

read_accdb_data <- function(accdb_path) {
  df <- as.data.frame(read_mdb_table(accdb_path, "tblImportData"))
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

make_fin_rows <- function(base_df, src_df, col1_names, col2_names, year1, year2,
                          finq_fixed = NULL, finq_col_names = NULL) {
  result_list <- list()
  for (i in 1:2) {
    col_names <- if (i == 1) col1_names else col2_names
    yr        <- if (i == 1) year1 else year2
    col_nm    <- col_names[col_names %in% names(src_df)][1]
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
      finq_col <- finq_col_names[finq_col_names %in% names(src_df)][1]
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
      ifelse(as.integer(col_val(df, "ANGEWANDTEFORSCHUNG", "ANGEWANDT")) == 1,
             "angewandte Forschung", NA_character_)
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
    list(c("BFE1"),              c("BFE2"),              "BFE",     NULL),
    list(c("SRETH1"),            c("SRETH2"),            "ETH-Rat", NULL),
    list(c("NF1"),               c("NF2"),               "SNF",     NULL),
    list(c("KTI1"),              c("KTI2"),              "KTI",     NULL),
    list(c("BBW1"),              c("BBW2"),              "BBW",     NULL),
    list(c("EU1"),               c("EU2"),               "EU",      NULL),
    list(c("KANTON1", "KANT1"),  c("KANTON2", "KANT2"), NULL, c("KANTONFINANZQUELLE", "KANTFINQ")),
    list(c("BUND1"),             c("BUND2"),             NULL, c("BUNDFINANZQUELLE",  "BUNDFINQ")),
    list(c("WEITERE1", "DIV1"),  c("WEITERE2", "DIV2"), NULL, c("WEITEREFINANZQUELLE", "WEITEREFINQ"))
  )
  rows_list <- lapply(fin_specs, function(spec) {
    make_fin_rows(base, df, spec[[1]], spec[[2]], year1, year2,
                  finq_fixed = spec[[3]], finq_col_names = spec[[4]])
  })
  result <- do.call(rbind, Filter(Negate(is.null), rows_list))
  if (is.null(result) || nrow(result) == 0) return(NULL)
  align_cols(result)
}

make_component <- function(base_df, factor_df, join_keys, factor_col, type_label, deact_col = NULL) {
  rows <- base_df
  if (!is.null(deact_col))
    rows <- rows[!is.na(rows[[deact_col]]) & !rows[[deact_col]], , drop = FALSE]
  fdf <- factor_df[, c(join_keys, factor_col), drop = FALSE]
  names(fdf)[names(fdf) == factor_col] <- ".f"
  merged <- merge(rows, fdf, by = join_keys, all = FALSE)
  merged <- merged[!is.na(merged$.f) & merged$.f > 0, , drop = FALSE]
  if (nrow(merged) == 0) return(NULL)
  merged$FINANZBEITRAG <- merged$FINANZBEITRAG * merged$.f
  merged$TYPE <- type_label
  merged$.f <- NULL
  merged[, names(base_df), drop = FALSE]
}

compute_components <- function(accdb_path, rep_df) {
  rep_df$TYPE <- "REP"
  ohc_f <- as.data.frame(read_mdb_table(accdb_path, "tblOverheadCompensationFactors"))
  own_f <- as.data.frame(read_mdb_table(accdb_path, "tblOwnContributionFactors"))
  crd_f <- as.data.frame(read_mdb_table(accdb_path, "tblCoordinationCostFactors"))
  ohc_f$OVERHEAD    <- as.numeric(ohc_f$OVERHEAD);    ohc_f$JAHR <- as.integer(ohc_f$JAHR)
  own_f$EIGENMITTEL <- as.numeric(own_f$EIGENMITTEL); own_f$JAHR <- as.integer(own_f$JAHR)
  crd_f$OVERHEAD    <- as.numeric(crd_f$OVERHEAD);    crd_f$JAHR <- as.integer(crd_f$JAHR)
  ohc_rows <- make_component(rep_df, ohc_f, c("FINANZQUELLE", "JAHR"),
                             "OVERHEAD", "OHC", "OVERHEAD_DEAKTIVIERT")
  own_rows <- make_component(rep_df, own_f, c("FORSCHUNGSSTAETTE", "KLASSE_CH", "JAHR"),
                             "EIGENMITTEL", "OWN", "EIGENLEISTUNG_DEAKTIVIERT")
  crd_rows <- make_component(rep_df, crd_f, c("FORSCHUNGSSTELLE", "FINANZQUELLE", "JAHR"),
                             "OVERHEAD", "CRD")
  do.call(rbind, Filter(Negate(is.null), list(rep_df, ohc_rows, own_rows, crd_rows)))
}

find_iea_fallback <- function(code_num, ref) {
  cat2     <- substr(code_num, 1, 2)
  cat1     <- substr(code_num, 1, 1)
  prefixes <- str_extract(ref, "^[0-9]+")
  opts <- ref[grepl(paste0("^", cat2), prefixes) & grepl("unalloc", tolower(ref))]
  if (length(opts) > 0) return(opts[1])
  opts <- ref[grepl(paste0("^", cat2), prefixes)]
  if (length(opts) > 0) return(opts[length(opts)])
  opts <- ref[grepl(paste0("^", cat1), prefixes) & grepl("unalloc", tolower(ref))]
  if (length(opts) > 0) return(opts[1])
  NA_character_
}

# ── Rohdaten einlesen ─────────────────────────────────────────────────────────

accdb_2015 <- compute_components("data/Energieforschungsstatistik_2015_v2.2.1.accdb",
                                  read_accdb_data("data/Energieforschungsstatistik_2015_v2.2.1.accdb"))
accdb_2016 <- compute_components("data/Energieforschungsstatistik_2016_v1.1.accdb",
                                  read_accdb_data("data/Energieforschungsstatistik_2016_v1.1.accdb"))
accdb_2017 <- compute_components("data/Energieforschungsstatistik_2017_v1.1.accdb",
                                  read_accdb_data("data/Energieforschungsstatistik_2017_v1.1.accdb"))

csv_raw <- read.csv2(
  "data/Netstyle-bfe-final-export_2010-2014.CSV",
  fileEncoding = "latin1",
  stringsAsFactors = FALSE,
  na.strings = c("", "n/a", "NA")
)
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
  OVERHEAD_DEAKTIVIERT      = TRUE,
  EIGENLEISTUNG_DEAKTIVIERT = csv_raw$Eigenmittel == "Nein",
  VERTRAG_DEAKTIVIERT       = FALSE,
  PROJEKTID                 = as.character(csv_raw$Projektbogen),
  VERTRAGSID                = NA_character_,
  PROGRAMM                  = NA_character_,
  TYPE                      = "REP",
  stringsAsFactors          = FALSE
)
csv_projects <- csv_projects[!is.na(csv_projects$FINANZBEITRAG) & csv_projects$FINANZBEITRAG != 0, ]

# OWN für CSV 2010-2014 via owncontribution-factors.csv (deckt 2010-2024 ab)
own_f_csv <- read.csv("EFstat/2024/Auswertung/owncontribution-factors.csv",
                       fileEncoding = "UTF-8", stringsAsFactors = FALSE)
own_f_csv$EIGENMITTEL <- as.numeric(own_f_csv$EIGENMITTEL)
own_f_csv$JAHR        <- as.integer(own_f_csv$JAHR)

# CSV nutzt Vollnamen (z.B. "ETH Zürich"), Faktordatei Kürzel ("ETHZ")
csv_forst_map <- c(
  "ETH Zürich" = "ETHZ", "EPF Lausanne" = "EPFL",
  "Berner Fachhochschule" = "BFH",
  "Fachhochschule Nordwestschweiz" = "FHNW",
  "Fachhochschule Ostschweiz" = "FHO",
  "Haute Ecole Spécialisée de Suisse occidentale" = "HES-SO",
  "Hochschule Luzern" = "HSLU",
  "Scuola universitaria professionale della Svizzera italiana" = "SUPSI",
  "Università della Svizzera italiana" = "USI",
  "Universität Basel" = "UniBS", "Universität Bern" = "UniBE",
  "Universität Freiburg / Université de Fribourg" = "UniFR",
  "Universität Luzern" = "UniLU", "Universität St. Gallen" = "UniSG",
  "Universität Zürich" = "UniZH", "Université de Genève" = "UniGE",
  "Université de Lausanne" = "UniLS", "Université de Neuchâtel" = "UniNE"
)
csv_for_own <- csv_projects
csv_for_own$FORSCHUNGSSTAETTE <- ifelse(
  csv_for_own$FORSCHUNGSSTAETTE %in% names(csv_forst_map),
  csv_forst_map[csv_for_own$FORSCHUNGSSTAETTE],
  csv_for_own$FORSCHUNGSSTAETTE
)
csv_own <- make_component(csv_for_own, own_f_csv,
                           c("FORSCHUNGSSTAETTE", "KLASSE_CH", "JAHR"),
                           "EIGENMITTEL", "OWN", "EIGENLEISTUNG_DEAKTIVIERT")
if (!is.null(csv_own)) {
  cat("OWN-Zeilen aus CSV (2010-2014):", nrow(csv_own), "\n")
  csv_projects <- rbind(csv_projects, csv_own)
}

mdb_path  <- "data/BFE_bis_2009.mdb"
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
mdb_parts <- lapply(li_tables, function(tbl) {
  df <- tryCatch(as.data.frame(read_mdb_table(mdb_path, tbl$table)), error = function(e) NULL)
  if (is.null(df) || nrow(df) == 0) return(NULL)
  tryCatch(process_li_table(df, tbl$year1, tbl$year2), error = function(e) NULL)
})
mdb_data <- do.call(rbind, Filter(Negate(is.null), mdb_parts))

projects_raw <- rbind(mdb_data, csv_projects, accdb_2015, accdb_2016, accdb_2017)
projects_raw$VERTRAG_BEGINN            <- as.Date(projects_raw$VERTRAG_BEGINN)
projects_raw$VERTRAG_ENDE              <- as.Date(projects_raw$VERTRAG_ENDE)
projects_raw$FINANZBEITRAG             <- as.numeric(projects_raw$FINANZBEITRAG)
projects_raw$JAHR                      <- as.integer(projects_raw$JAHR)
projects_raw$OVERHEAD_DEAKTIVIERT      <- as.logical(projects_raw$OVERHEAD_DEAKTIVIERT)
projects_raw$EIGENLEISTUNG_DEAKTIVIERT <- as.logical(projects_raw$EIGENLEISTUNG_DEAKTIVIERT)
projects_raw$VERTRAG_DEAKTIVIERT       <- as.logical(projects_raw$VERTRAG_DEAKTIVIERT)

# ── Filter: MDB ausschliessen, Zeitraum 2010-2017 ────────────────────────────
# MDB (BFE_Datenbank) wird ausgeschlossen: IEA-Klassifikation vollständig
# inkompatibel (alte Punkt-Notation, kein automatisches Mapping möglich) und
# 2004/2005 ohne Daten.
projects <- projects_raw %>%
  filter(DATENHERKUNFT != "BFE_Datenbank", JAHR >= 2010, JAHR <= 2017)

cat("Zeilen nach Filter:", nrow(projects), "\n")

# ── Referenzsystem laden (2018-2024) ─────────────────────────────────────────

neu_list <- map(2018:2024, function(y) {
  e <- new.env()
  load(paste0("data/", y, "-EFstat-Daten.rda"), envir = e)
  get(ls(e)[1], envir = e)
})
neu_df      <- bind_rows(neu_list)
all_ref_ch  <- unique(na.omit(neu_df$KLASSE_CH))
all_ref_iea <- unique(na.omit(neu_df$KLASSE_IEA))

# ── KLASSE_CH bereinigen ──────────────────────────────────────────────────────

# CH-1: Whitespace
projects <- projects %>%
  mutate(
    ch_sq     = str_squish(KLASSE_CH),
    KLASSE_CH = if_else(
      !is.na(KLASSE_CH) & !KLASSE_CH %in% all_ref_ch & ch_sq %in% all_ref_ch,
      ch_sq, KLASSE_CH
    )
  ) %>%
  select(-ch_sq)

# CH-2: Stauanlagen -> Wasserkraft-Kategorie
wasserkraft_cat <- all_ref_ch[
  str_detect(all_ref_ch, "^2\\.") & str_detect(str_to_lower(all_ref_ch), "wasser")
][1]
projects <- projects %>%
  mutate(KLASSE_CH = if_else(KLASSE_CH == "2.8 Stauanlagen", wasserkraft_cat, KLASSE_CH))

# CH-3: Prefix-Mapping (voller Punkt-Notation-Präfix, nur eindeutige Treffer)
ch_ref_df <- tibble(KLASSE_CH = all_ref_ch) %>%
  mutate(prefix = str_extract(KLASSE_CH, "^[0-9]+(?:\\.[0-9]+)*")) %>%
  filter(!is.na(prefix)) %>%
  group_by(prefix) %>%
  filter(n() == 1) %>%
  ungroup() %>%
  rename(neu = KLASSE_CH)

ch_prefix_map <- projects %>%
  filter(!is.na(KLASSE_CH), !KLASSE_CH %in% all_ref_ch) %>%
  distinct(KLASSE_CH) %>%
  mutate(prefix = str_extract(KLASSE_CH, "^[0-9]+(?:\\.[0-9]+)*")) %>%
  left_join(ch_ref_df, by = "prefix") %>%
  filter(!is.na(neu)) %>%
  select(alt = KLASSE_CH, neu)

projects <- projects %>%
  left_join(ch_prefix_map, by = c("KLASSE_CH" = "alt")) %>%
  mutate(KLASSE_CH = if_else(!is.na(neu), neu, KLASSE_CH)) %>%
  select(-neu)

cat("KLASSE_CH inkompatibel nach allen CH-Schritten:",
    sum(!is.na(projects$KLASSE_CH) & !projects$KLASSE_CH %in% all_ref_ch), "\n")

# ── KLASSE_IEA bereinigen ─────────────────────────────────────────────────────

# IEA-1: Tippfehler
projects <- projects %>%
  mutate(KLASSE_IEA = str_replace(KLASSE_IEA, "Unallocaated", "Unallocated"))

# IEA-2: Direkte manuelle Mappings (valide alte Aggregatkategorien)
iea_manual_map <- c(
  "89 Unallocated"                                                           = "8 UNALLOCATED",
  "72 Basic energy research that cannot be allocated to a specific category" = "73 Other",
  "37 Other renewable energy sources"                                        = "39 Unallocated renewable energy sources"
)
projects <- projects %>%
  mutate(KLASSE_IEA = recode(KLASSE_IEA, !!!iea_manual_map))

# IEA-3: Prefix-Mapping (eindeutige Treffer in all_ref_iea)
iea_ref_unique <- tibble(KLASSE_IEA = all_ref_iea) %>%
  mutate(code = str_extract(KLASSE_IEA, "^[0-9]+")) %>%
  filter(!is.na(code)) %>%
  group_by(code) %>%
  filter(n() == 1) %>%
  ungroup() %>%
  rename(neu = KLASSE_IEA)

iea_prefix_map <- projects %>%
  filter(!is.na(KLASSE_IEA), !KLASSE_IEA %in% all_ref_iea) %>%
  distinct(KLASSE_IEA) %>%
  mutate(code = str_extract(KLASSE_IEA, "^[0-9]+")) %>%
  left_join(iea_ref_unique, by = "code") %>%
  filter(!is.na(neu)) %>%
  select(alt = KLASSE_IEA, neu)

projects <- projects %>%
  left_join(iea_prefix_map, by = c("KLASSE_IEA" = "alt")) %>%
  mutate(KLASSE_IEA = if_else(!is.na(neu), neu, KLASSE_IEA)) %>%
  select(-neu)

# IEA-4: Erweitertes manuelles Mapping (nur wenn Quelle inkompatibel UND Ziel in all_ref_iea)
iea_extended_map_raw <- c(
  "113 Other industry"                               = "119 Unallocated industry",
  "143 Agriculture and forestry"                     = "149 Other end-use sectors",
  "322 Offshore wind technologies"                   = "329 Unallocated wind energy",
  "342 Production of solid biofuels"                 = "349 Unallocated biofuels",
  "3413 Algal biofuels"                              = "3419 Unallocated liquid fuel substitutes",
  "416 Other nuclear fission"                        = "419 Unallocated nuclear fission",
  "4131 Fissile material recycling"                  = "419 Unallocated nuclear fission",
  "4149 Unallocated nuclear supporting technologies" = "419 Unallocated nuclear fission",
  "49 Unallocated nuclear fission and fusion"        = "419 Unallocated nuclear fission",
  "423 Other nuclear fusion"                         = "429 Unallocated nuclear fusion",
  "514 Other infrastructure"                         = "519 Unallocated other cross-cutting technologies",
  "523 Other applications"                           = "529 Unallocated other end-use sectors",
  "619 Unallocated electric power generation"        = "619 Unallocated fossil fuel power generation",
  "6220 Unallocated grid"                            = "629 Unallocated electricity grid",
  "6314 Other storage"                               = "639 Unallocated energy storage"
)

incompat_now      <- unique(projects$KLASSE_IEA[!is.na(projects$KLASSE_IEA) & !projects$KLASSE_IEA %in% all_ref_iea])
iea_extended_map  <- iea_extended_map_raw[
  names(iea_extended_map_raw) %in% incompat_now &
  iea_extended_map_raw %in% all_ref_iea
]

if (length(iea_extended_map) > 0) {
  projects <- projects %>%
    mutate(KLASSE_IEA = recode(KLASSE_IEA, !!!iea_extended_map))
}

# IEA-5: Fallback-Mapping für verbleibende inkompatible Codes
iea_fallback <- projects %>%
  filter(!is.na(KLASSE_IEA), !KLASSE_IEA %in% all_ref_iea) %>%
  distinct(KLASSE_IEA) %>%
  mutate(
    code     = str_extract(KLASSE_IEA, "^[0-9]+"),
    fallback = map_chr(code, find_iea_fallback, ref = all_ref_iea)
  ) %>%
  filter(!is.na(fallback)) %>%
  select(alt = KLASSE_IEA, neu = fallback)

projects <- projects %>%
  left_join(iea_fallback, by = c("KLASSE_IEA" = "alt")) %>%
  mutate(KLASSE_IEA = if_else(!is.na(neu), neu, KLASSE_IEA)) %>%
  select(-neu)

cat("KLASSE_IEA inkompatibel nach allen IEA-Schritten:",
    sum(!is.na(projects$KLASSE_IEA) & !projects$KLASSE_IEA %in% all_ref_iea), "\n")

# ── NA-Bereinigung FINANZBEITRAG ──────────────────────────────────────────────
# 2 Einträge (ETHZ-Projekte, 2015) ohne Finanzbeitrag werden entfernt.
projects <- projects %>%
  filter(!is.na(FINANZBEITRAG))

cat("Finale Zeilenzahl:", nrow(projects), "\n")
cat("Zeitraum:", min(projects$JAHR), "-", max(projects$JAHR), "\n")

save(projects, file = "data/2010-2017-EFstat-Daten.rda")
cat("Gespeichert: data/2010-2017-EFstat-Daten.rda\n")
