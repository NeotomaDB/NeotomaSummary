# Keep the repository R is already set up with: the rocker images used in CI point at
# one with prebuilt Linux packages. Only set a mirror when none is configured.
if (identical(unname(getOption("repos")["CRAN"]), "@CRAN@")) {
    options(repos = c(CRAN = "https://cloud.r-project.org"))
}

if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")

packages <- c("forcats", "rmarkdown", "dotenv", "svglite", "tidyr", "stringr",
    "leaflet.providers", "purrr", "RPostgres", "DT", "ggplot2", "ggthemes", "httr",
    "jsonlite", "dplyr", "leaflet", "geojsonsf", "sf", "lubridate", "snakecase", "scales")
pacman::p_load(char = packages)

# p_load only warns when an install fails, so stop here rather than during the render.
missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) stop("Packages not installed: ", paste(missing, collapse = ", "))
