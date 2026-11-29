# Tutorial

Follow the RBBayes practicals for Bradley–Terry comparisons,
shared-strength BT–SBM models and Plackett–Luce rankings. Start with the
setup below, then run the examples in order alongside the presentation.

[Download course
files](https://lapo-santi.github.io/RBBayes/tutorial/RBBayes-tutorial.zip)
[Read the worked
tutorial](https://lapo-santi.github.io/RBBayes/tutorial/RBBayes-tutorial.md)

The ZIP contains an RStudio Project, the editable tutorial, a plain R
script and a setup script. No real data need downloading: the package
supplies the datasets used in the practicals.

| File | Use it for |
|:---|:---|
| [R Markdown tutorial](https://lapo-santi.github.io/RBBayes/tutorial/RBBayes-tutorial.Rmd) | Read explanations and run the labelled chunks in RStudio. |
| [Plain R script](https://lapo-santi.github.io/RBBayes/tutorial/RBBayes-tutorial.R) | Run the same analysis without R Markdown. |
| [Worked HTML](https://lapo-santi.github.io/RBBayes/tutorial/RBBayes-tutorial.md) | Read all the code, figures and output in a browser. |
| [Setup script](https://lapo-santi.github.io/RBBayes/tutorial/install-packages.R) | Install the packages before class. |

## 1. Install R and RStudio

Install [R from CRAN](https://cloud.r-project.org/) first; RBBayes
requires R 4.3 or later. Then install [RStudio
Desktop](https://docs.posit.co/ide/user/download.html). R runs the
analysis; RStudio provides the editor, Console, plots and project tools.

If both are already installed, open RStudio and check the R version in
its **Console**:

``` r

R.version.string
```

## 2. Open a project and check the working directory

1.  Download the **course files ZIP** above and extract it. Move the
    extracted `RBBayes-tutorial` folder somewhere convenient, such as
    Documents.
2.  Open `RBBayes-tutorial.Rproj` from that folder in RStudio.
3.  In the RStudio Console, run:

``` r

getwd()
list.files()
```

[`getwd()`](https://rdrr.io/r/base/getwd.html) should end in
`RBBayes-tutorial`. The file list should include `RBBayes-tutorial.Rmd`,
`RBBayes-tutorial.R` and `install-packages.R`. An [RStudio Project sets
the working directory to its own
folder](https://docs.posit.co/ide/user/ide/guide/code/projects.html), so
paths in the examples refer to this project rather than the Downloads
folder.

### If you downloaded individual files

Put them together in one folder. In RStudio select **File → New Project
→ Existing Directory**, browse to that folder and choose **Create
Project**. Open the resulting `.Rproj` file when you return to the
practicals.

### If you are working without an RStudio Project

Set the working directory explicitly to the folder containing your
downloaded files. For example, this creates a tutorial folder under your
home directory:

``` r

tutorial_dir <- file.path(path.expand("~"), "RBBayes-tutorial")
dir.create(tutorial_dir, recursive = TRUE, showWarnings = FALSE)
setwd(tutorial_dir)
getwd()
```

Move the downloaded `.Rmd` and `.R` files into the folder printed by
[`getwd()`](https://rdrr.io/r/base/getwd.html). Alternatively, use
`setwd("/the/actual/path/to/your/tutorial-folder")`, replacing the
example path with your own. On Windows, forward slashes work in R paths,
for example `"C:/Users/your-name/Documents/RBBayes-tutorial"`.

## 3. Install the R packages

Once RBBayes is released on CRAN, run this once in the **RStudio
Console**. The same commands are in `install-packages.R`. On macOS and
Windows, binaries include the compiled C++ code. On Linux, install the
C/C++ tools and R headers listed under [Developer
setup](#developer-build-from-source) before building from source.

``` r

package_type <- if (.Platform$pkgType == "source") "source" else "binary"
install.packages(c("RBBayes", "knitr", "rmarkdown"), type = package_type)
```

`knitr` and `rmarkdown` let you knit the editable tutorial. Restart R
after updating a package that is already loaded. If the CRAN release or
a compatible binary is unavailable, see the [source
installation](#developer-build-from-source).

For the diagnostic and partition-search sections used in class, also
run:

``` r

# Optional packages for diagnostics and partition search.
install.packages(c("coda", "bayesplot", "salso"), type = package_type)
```

`coda` provides MCMC diagnostics, `bayesplot` provides posterior plots,
and `salso` supplies the partition search. They are optional: the
tutorial skips unavailable diagnostic sections and uses a built-in
partition search when `salso` is absent. Match the packages used in
class for matching results.

Check that the installed package has the teaching interface:

``` r

library(RBBayes)
packageVersion("RBBayes")
stopifnot(all(c("simulate_data", "summarise") %in%
              getNamespaceExports("RBBayes")))
```

## Developer setup

Use this route before the CRAN release or to work on the C++ code.
Install the build tools for your operating system first.

- **macOS.** Run `xcode-select --install` in Terminal. Apple’s
  standalone [Command Line
  Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/)
  provide the compiler and SDK.
- **Windows.** Install the [Rtools version for your R
  release](https://cran.r-project.org/bin/windows/Rtools/), then restart
  RStudio.
- **Linux.** Install the C/C++ build tools and R development headers. On
  Debian and Ubuntu these are available through `build-essential` and
  `r-base-dev`.

Run the GitHub installation in the RStudio Console.

``` r

install.packages(c("remotes", "knitr", "rmarkdown"))
remotes::install_github("lapo-santi/RBBayes", upgrade = "never")
```

To edit the C++ code, clone the repository, edit `src/`, and rebuild
from the repository root with
`remotes::install_local(".", upgrade = "never")`.
