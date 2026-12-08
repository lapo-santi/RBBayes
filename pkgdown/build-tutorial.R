# Stage the Quarto presentation downloads before building the pkgdown site.
presentation <- "pkgdown/presentation"
assets <- "pkgdown/assets/tutorial"
source_files <- file.path(presentation, c("BTSBM-presentation.qmd", "styles.css"))
html <- file.path(presentation, "BTSBM-presentation.html")

stopifnot(all(file.exists(c(source_files, html))))
dir.create(assets, recursive = TRUE, showWarnings = FALSE)

archive <- file.path(assets, "RBBayes-presentation-source.zip")
if (file.exists(archive)) unlink(archive)
stopifnot(utils::zip(archive, source_files, flags = "-jXq") == 0L)
stopifnot(file.copy(html, assets, overwrite = TRUE))
