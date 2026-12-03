# Run once in the RStudio Console before the workshop.
install.packages(c("remotes", "BayesMallows"))
remotes::install_github("lapo-santi/RBBayes", upgrade = "never")

# Optional packages for diagnostics and partition search.
install.packages(c("coda", "bayesplot", "salso"))
