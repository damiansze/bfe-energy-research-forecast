kontakt_cols <- c(
  "KONTAKT_ABTEILUNG", "KONTAKT_NAME", "KONTAKT_VORNAME",
  "KONTAKT_STRASSE", "KONTAKT_PLZ", "KONTAKT_ORT",
  "KONTAKT_LAND", "KONTAKT_EMAIL"
)

files <- list.files("data", pattern = "^20[12][0-9]-EFstat-Daten\\.rda$", full.names = TRUE)

for (f in files) {
  env <- new.env()
  load(f, envir = env)

  projects <- env$projects
  cols_to_remove <- intersect(names(projects), kontakt_cols)

  if (length(cols_to_remove) > 0) {
    projects <- projects[, !names(projects) %in% cols_to_remove]
    env$projects <- projects
    save(list = ls(env), file = f, envir = env)
    cat("Bereinigt:", f, "- entfernte Spalten:", paste(cols_to_remove, collapse = ", "), "\n")
  } else {
    cat("Keine Kontaktspalten gefunden:", f, "\n")
  }
}
