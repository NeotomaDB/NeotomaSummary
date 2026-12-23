# Remove passwords from the downloaded log data before the report reads it.
# This cleans the local files only; the events stored in CloudWatch are not changed.
#
# Files are parsed as JSON, so the output is always valid JSON. Inside a text value,
# everything after a password key is dropped: passwords can contain any character,
# so there is no reliable place to stop.
suppressMessages(library(jsonlite))

key <- "(pwd|password)"

redact <- function(x) {
  if (is.list(x)) {
    if (length(x) == 0) return(x)
    # Logs Insights rows look like {"field": "pwd", "value": "..."}
    if (is.character(x$field) && grepl(key, x$field, ignore.case = TRUE)) {
      x$value <- "<redacted>"
      return(x)
    }
    for (i in seq_along(x)) {
      name <- names(x)[i]
      if (!is.null(name) && grepl(paste0(key, "$"), name, ignore.case = TRUE)) {
        x[[i]] <- "<redacted>"
      } else if (!is.null(x[[i]])) {
        x[[i]] <- redact(x[[i]])
      }
    }
    return(x)
  }
  if (is.character(x)) {
    return(sub(paste0("(?is)(", key, "[\\\\\"']*\\s*(?:=|:|%3D)).*"), "\\1<redacted>", x, perl = TRUE))
  }
  x
}

files <- commandArgs(trailingOnly = TRUE)
if (length(files) == 0) files <- Sys.glob("log_run*.json")

for (f in files) {
  data <- fromJSON(f, simplifyVector = FALSE)
  clean <- redact(data)
  if (!identical(data, clean)) {
    write_json(clean, f, auto_unbox = TRUE, pretty = TRUE, null = "null", digits = NA)
    message("Redacted password values in ", f)
  }
}
