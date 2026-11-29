# Run once in the RStudio Console after the CRAN release.
package_type <- if (.Platform$pkgType == "source") "source" else "binary"
install.packages(c("RBBayes", "knitr", "rmarkdown"), type = package_type)

# Optional packages for diagnostics and partition search.
install.packages(c("coda", "bayesplot", "salso"), type = package_type)
