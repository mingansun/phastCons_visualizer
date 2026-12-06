#!/usr/bin/env Rscript
## phastCons_plot.R
##
## Visualize phastCons profiles extracted by phastCons_extract.pl.
## authors: Ming-an Sun (mingansun@yzu.edu.cn)

VERSION <- "1.1.0"

## -------------------------------------------------------------------------
## Command line specification
## -------------------------------------------------------------------------
spec <- list(
  ## Input
  list(name = "input",
       short = "-i", long = "--input", type = "character",
       default = NULL, metavar = "FILE[,FILE...]", multiple = TRUE,
       help = paste0(
           "Input file(s): *.cns matrix or *.ave profile. ",
           "Repeat -i or use a comma-separated list; ",
           "multiple files are compared as overlaid average curves."
         )
       ),
  list(name = "input_type",
       short = "-t", long = "--input-type", type = "character",
       default = "auto", metavar = "auto|matrix|ave",
       help = "Input format. 'auto' detects by column count/type."
       ),
  list(name = "delimiter",
       long = "--delimiter", type = "character",
       default = "auto", metavar = "auto|tab|space|comma|CHAR",
       help = "Field delimiter of the input file."
       ),
  list(name = "meta_cols",
       long = "--meta-cols", type = "integer",
       default = NULL, metavar = "INT",
       help = "Number of leading metadata columns in matrix input. Auto-detected by default."
       ),
  list(name = "flank",
       long = "--flank", type = "integer",
       default = 5000L, metavar = "INT",
       help = "Flanking length on each side (bp); used as a hint for column validation."
       ),
  list(name = "bin_size",
       long = "--bin-size", type = "integer",
       default = 1L, metavar = "INT",
       help = "bp per score column."
       ),
  list(name = "region", long = "--region", type = "character",
       default = NULL, metavar = "chr:start-end",
       help = "Keep regions overlapping this genomic interval."
       ),
  list(name = "max_regions",
       long = "--max-regions", type = "integer",
       default = NULL, metavar = "INT",
       help = "Randomly subsample at most this many regions."
       ),
  list(name = "seed",
       long = "--seed", type = "integer",
       default = 12345L, metavar = "INT",
       help = "Random seed for subsampling/individual lines."
       ),

  ## Plotting
  list(name = "plot",
       short = "-p", long = "--plot", type = "character",
       default = "profile", metavar = "heatmap|profile|curve|both",
       help = "Plot type; 'both' creates one integrated figure with the profile above the heatmap."
       ),
  list(name = "profile_stat",
       long = "--profile-stat", type = "character",
       default = "mean", metavar = "mean|median",
       help = "Statistic used for the average profile."
       ),
  list(name = "error",
       long = "--error", type = "character",
       default = "none", metavar = "none|sd|sem",
       help = "Error band around the average profile."
       ),
  list(name = "smooth_window",
       long = "--smooth-window", type = "integer",
       default = NULL, metavar = "INT",
       help = "Moving-average window in bp for profile smoothing."
       ),
  list(name = "smooth_spar",
       long = "--smooth-spar", type = "numeric",
       default = NULL, metavar = "NUM",
       help = "smooth.spline spar value (e.g. 0.5). Takes priority over --smooth-window."
       ),
  list(name = "sort_regions",
       long = "--sort-regions", type = "character",
       default = "none", metavar = "none|mean|center|hclust",
       help = "Row order in the heatmap."
       ),
  list(name = "scale_regions",
       long = "--scale-regions", type = "character",
       default = "none", metavar = "none|row|col",
       help = "Scale matrix rows/columns before heatmap plotting."
       ),
  list(name = "quantile",
       long = "--quantile", type = "numeric",
       default = 0, metavar = "NUM",
       help = "Symmetric quantile clipping for heatmap colors, e.g. 0.02."
       ),
  list(name = "min",
       long = "--min", type = "numeric",
       default = NULL, metavar = "NUM",
       help = "Lower limit for heatmap color scale."
       ),
  list(name = "max",
       long = "--max", type = "numeric",
       default = NULL, metavar = "NUM",
       help = "Upper limit for heatmap color scale."
       ),
  list(name = "profile_height",
       long = "--profile-height", type = "numeric",
       default = 1, metavar = "NUM",
       help = "Relative height of the profile panel in --plot both; the heatmap panel is fixed at 2. Smaller values make the upper curve shorter."
       ),
  list(name = "y_min",
       long = "--y-min", type = "numeric",
       default = NULL, metavar = "NUM",
       help = "Lower y-axis limit for profile plot."
       ),
  list(name = "y_max",
       long = "--y-max", type = "numeric",
       default = NULL, metavar = "NUM",
       help = "Upper y-axis limit for profile plot."
       ),
  list(name = "individual_lines",
       long = "--individual-lines", type = "flag",
       default = FALSE,
       help = "Overlay individual region profiles in the profile plot."
       ),
  list(name = "max_individual",
       long = "--max-individual", type = "integer",
       default = 100L, metavar = "INT",
       help = "Maximum number of individual profiles to draw."
       ),
  list(name = "individual_alpha",
       long = "--individual-alpha", type = "numeric",
       default = 0.15, metavar = "NUM",
       help = "Transparency of individual profiles (0-1)."
       ),
  list(name = "individual_color",
       long = "--individual-color", type = "character",
       default = "steelblue", metavar = "COLOR",
       help = "Color of individual profiles."
       ),

  ## Colors and style
  list(name = "palette",
       long = "--palette", type = "character",
       default = "viridis", metavar = "NAME|#hex,#hex,...",
       help = "Heatmap color palette. Supports hcl.colors names, built-in R palettes, RColorBrewer names, or custom colors."
       ),
  list(name = "reverse_color",
       long = "--reverse-color", type = "flag",
       default = FALSE,
       help = "Reverse the heatmap color palette."
       ),
  list(name = "samples_label",
       long = "--samples-label", type = "character",
       default = NULL, metavar = "TEXT[,TEXT...]",
       help = "Legend labels for multiple input files; defaults to file basenames."
       ),
  list(name = "samples_color",
       long = "--samples-color", type = "character",
       default = NULL, metavar = "COLOR[,COLOR...]",
       help = "Line colors for multiple input files; defaults to --line-color plus a preset set."
       ),
  list(name = "legend",
       long = "--legend", type = "character",
       default = "topright",
       metavar = "none|topright|topleft|bottomright|bottomleft|top|bottom|right|left",
       help = "Legend position for multi-file profile comparison; 'none' hides it."
       ),
  list(name = "line_color",
       long = "--line-color", type = "character",
       default = "#2C7FB8", metavar = "COLOR",
       help = "Color of the average profile line (also the first color for multiple files)."
       ),
  list(name = "fill_color",
       long = "--fill-color", type = "character",
       default = NULL, metavar = "COLOR",
       help = "Fill color of the error band; defaults to --line-color."
       ),
  list(name = "center_line",
       long = "--center-line", type = "flag",
       default = TRUE,
       help = "Draw a vertical line at the region center."
       ),
  list(name = "no_center_line", target = "center_line",
       long = "--no-center-line", type = "flag_false",
       default = FALSE,
       help = "Do not draw the vertical center line."
       ),
  list(name = "center_line_color",
       long = "--center-line-color", type = "character",
       default = "grey50", metavar = "COLOR",
       help = "Color of the center line."
       ),

  ## Output
  list(name = "output", short = "-o",
       long = "--output", type = "character",
       default = NULL, metavar = "FILE|PREFIX",
       help = "Output file path. For --plot both this is used as a prefix."
       ),
  list(name = "output_type",
       long = "--output-type", type = "character",
       default = "auto", metavar = "png|pdf|svg|tiff|jpeg|eps",
       help = "Image format. 'auto' infers from --output extension."
       ),
  list(name = "width",
       long = "--width", type = "numeric",
       default = 8, metavar = "NUM",
       help = "Image width in inches."
       ),
  list(name = "height",
       long = "--height", type = "numeric",
       default = 5, metavar = "NUM",
       help = "Image height in inches."
       ),
  list(name = "dpi",
       long = "--dpi", type = "integer",
       default = 300L, metavar = "INT",
       help = "Resolution in dots per inch for raster output."
       ),
  list(name = "font_size",
       long = "--font-size", type = "numeric",
       default = 12, metavar = "NUM",
       help = "Base font size."
       ),
  list(name = "line_width",
       long = "--line-width", type = "numeric",
       default = 1.5, metavar = "NUM",
       help = "Line width for profile and center line."
       ),
  list(name = "background",
       long = "--background", type = "character",
       default = "white", metavar = "COLOR",
       help = "Plot background color."
       ),
  list(name = "x_label",
       long = "--x-label", type = "character",
       default = NULL, metavar = "TEXT",
       help = "Custom x-axis label."
       ),
  list(name = "y_label",
       long = "--y-label", type = "character",
       default = "PhastCons score", metavar = "TEXT",
       help = "Custom y-axis label for the profile panel."
       ),
  list(name = "heatmap_y_label",
       long = "--heatmap-y-label", type = "character",
       default = "Genomic regions", metavar = "TEXT",
       help = "Y-axis label for the heatmap (region axis). Use '' to hide it."
       ),
  list(name = "heatmap_label_line",
       long = "--heatmap-label-line", type = "numeric",
       default = 1, metavar = "NUM",
       help = "Distance of the heatmap y label from the plot edge, in text lines (default 1)."
       ),
  list(name = "title",
       long = "--title", type = "character",
       default = NULL, metavar = "TEXT",
       help = "Plot title."
       ),
  list(name = "x_unit",
       long = "--x-unit", type = "character",
       default = "kb", metavar = "bp|kb",
       help = "Unit of the x-axis."
       ),
  list(name = "verbose",
       long = "--verbose", type = "flag",
       default = FALSE,
       help = "Print detailed progress messages."
       )
)

## -------------------------------------------------------------------------
## Lightweight command-line parser (base R only)
## -------------------------------------------------------------------------
## split_list_arg: Split a comma-separated option value into a character vector.
split_list_arg <- function(x) {
  if (is.null(x)) {
    return(character(0L))
  }
  v <- unlist(
    lapply(as.character(x), function(z) {
      strsplit(z, ",", fixed = TRUE)[[1L]]
    }),
    use.names = FALSE
  )
  v <- trimws(v)
  v[nzchar(v)]
}

## fmt_default: Format an option default value for the help text.
fmt_default <- function(x) {
  if (is.null(x)) {
    return("none")
  }
  if (is.logical(x)) {
    return(if (x) "TRUE" else "FALSE")
  }
  as.character(x)
}

## print_help: Print command-line usage, options, and examples.
print_help <- function(s) {
  cat(sprintf("phastCons_plot.R v%s\n\n", VERSION))
  cat("Usage: Rscript phastCons_plot.R [options]\n\n")
  cat("Options:\n")
  for (opt_spec in s) {
    lead <- if (!is.null(opt_spec$short)) paste0(opt_spec$short, ", ") else "    "
    lhs <- paste0(lead, opt_spec$long)
    if (!is.null(opt_spec$metavar)) {
      lhs <- paste(lhs, opt_spec$metavar)
    }
    cat(
      sprintf(
        "  %-38s %s [default: %s]\n",
        lhs, opt_spec$help, fmt_default(opt_spec$default)
      )
    )
  }
  cat("\nExamples:\n")
  cat("  Rscript phastCons_plot.R -i hsa.promoter.cns -p profile -o promoter.png\n")
  cat("  Rscript phastCons_plot.R -i hsa.promoter.cns -p heatmap -o heatmap.png --palette YlGnBu\n")
  cat("  Rscript phastCons_plot.R -i hsa.promoter.cns -p both -o promoter --output-type png\n")
  cat("  Rscript phastCons_plot.R -i hsa.promoter.cns -p both -o combined.png --profile-height 0.6\n")
  cat("  Rscript phastCons_plot.R -i promoter.cns -i enhancer.cns -p profile -o comparison.png \\\n")
  cat("      --samples-label Promoter,Enhancer --samples-color '#2C7FB8,#E6550D'\n")
  cat("\n")
}

## convert_value: Convert a command-line string to the requested option type.
convert_value <- function(x, type, name) {
  if (identical(type, "character")) {
    return(x)
  }
  if (identical(type, "integer")) {
    v <- suppressWarnings(as.integer(x))
    if (length(v) != 1L || is.na(v)) {
      stop(sprintf("Option %s expects an integer, got: %s", name, x), call. = FALSE)
    }
    return(v)
  }
  if (identical(type, "numeric")) {
    v <- suppressWarnings(as.numeric(x))
    if (length(v) != 1L || is.na(v)) {
      stop(sprintf("Option %s expects a number, got: %s", name, x), call. = FALSE)
    }
    return(v)
  }
  if (identical(type, "logical")) {
    xl <- tolower(x)
    if (xl %in% c("true", "t", "yes", "y", "1")) {
      return(TRUE)
    }
    if (xl %in% c("false", "f", "no", "n", "0")) {
      return(FALSE)
    }
    stop(sprintf("Option %s expects TRUE/FALSE, got: %s", name, x), call. = FALSE)
  }
  stop(sprintf("Unsupported option type: %s", type), call. = FALSE)
}

## parse_cli: Parse command-line arguments into an options list.
parse_cli <- function(s, args) {
  out <- setNames(
    lapply(s, function(x) x$default),
    vapply(s, function(x) x$name, character(1L))
  )
  lookup <- new.env(parent = emptyenv())
  for (x in s) {
    lookup[[x$long]] <- x
    if (!is.null(x$short)) {
      lookup[[x$short]] <- x
    }
  }

  if (length(args) == 0L || "--help" %in% args || "-h" %in% args) {
    print_help(s)
    quit(save = "no", status = 0L)
  }
  if ("--version" %in% args) {
    cat(sprintf("phastCons_plot.R v%s\n", VERSION))
    quit(save = "no", status = 0L)
  }

  i <- 1L
  while (i <= length(args)) {
    token <- args[i]
    inline <- NULL
    if (grepl("^--[^=]+=", token)) {
      inline <- sub("^[^=]+=", "", token)
      token <- sub("=.*$", "", token)
    }
    if (!exists(token, envir = lookup, inherits = FALSE)) {
      stop(sprintf("Unknown option: %s\nUse --help for usage.", token), call. = FALSE)
    }
    x <- get(token, envir = lookup, inherits = FALSE)
    if (identical(x$type, "flag")) {
      out[[x$name]] <- TRUE
      i <- i + 1L
    } else if (identical(x$type, "flag_false")) {
      target <- if (!is.null(x$target)) x$target else x$name
      out[[target]] <- FALSE
      i <- i + 1L
    } else {
      if (!is.null(inline)) {
        value <- inline
        i <- i + 1L
      } else {
        if (i >= length(args)) {
          stop(sprintf("Option %s needs a value", token), call. = FALSE)
        }
        value <- args[i + 1L]
        i <- i + 2L
      }
      if (isTRUE(x$multiple)) {
        old <- if (is.null(out[[x$name]])) character(0L) else as.character(out[[x$name]])
        out[[x$name]] <- c(old, split_list_arg(value))
      } else {
        out[[x$name]] <- convert_value(value, x$type, token)
      }
    }
  }
  out
}

opt <- parse_cli(spec, commandArgs(trailingOnly = TRUE))

## -------------------------------------------------------------------------
## Utility functions
## -------------------------------------------------------------------------
## msg: Print progress messages when verbose mode is enabled.
msg <- function(...) {
  if (isTRUE(opt$verbose)) {
    cat(..., "\n", sep = "")
  }
}

## file_ext: Return the file extension of a path.
file_ext <- function(x) {
  m <- regexpr("\\.[^.\\/]+$", x)
  if (m < 0L) {
    return("")
  }
  substr(x, m + 1L, nchar(x))
}

## strip_ext: Remove the file extension from a path.
strip_ext <- function(x) {
  sub("\\.[^.\\/]+$", "", x)
}

## resolve_sep: Determine the input field separator from user input or the first line.
resolve_sep <- function(x, first_line) {
  x <- tolower(x)
  if (x %in% c("auto", "")) {
    if (grepl("\t", first_line, fixed = TRUE)) {
      return("\t")
    }
    return("")
  }
  if (x %in% c("tab", "\\t")) {
    return("\t")
  }
  if (x %in% c("space", "white", "blank", " ")) {
    return("")
  }
  if (x %in% c("comma", ",")) {
    return(",")
  }
  x
}

## read_sample: Read the first few rows of a text file for format detection.
read_sample <- function(file, sep, nrows = 5L) {
  read.table(
    file, header = FALSE, sep = sep, quote = "", comment.char = "",
    fill = TRUE, nrows = nrows, stringsAsFactors = FALSE,
    na.strings = c("", "NA", "nan", "NaN")
  )
}

## detect_score_start: Find the first column of the numeric phastCons score block.
detect_score_start <- function(sample, flank, meta_cols) {
  n_total <- ncol(sample)
  if (n_total < 4L) {
    stop("Input does not look like a detailed phastCons matrix.", call. = FALSE)
  }

  if (!is.null(meta_cols)) {
    start <- as.integer(meta_cols) + 1L
    if (start < 2L || start > n_total) {
      stop("--meta-cols is out of range", call. = FALSE)
    }
    return(start)
  }

  is_num  <- vapply(sample, is.numeric, logical(1L))
  runs    <- list()
  current <- NULL
  for (j in seq_len(n_total)) {
    if (is_num[j] && j >= 2L) {
      if (is.null(current)) current <- c(j, j) else current[2L] <- j
    } else {
      if (!is.null(current)) {
        runs[[length(runs) + 1L]] <- current
        current <- NULL
      }
    }
  }
  if (!is.null(current)) {
    runs[[length(runs) + 1L]] <- current
  }
  if (!length(runs)) {
    stop("Cannot detect numeric phastCons columns.", call. = FALSE)
  }

  if (!is.null(flank)) {
    expected <- 2L * as.integer(flank) + 1L
    exact <- which(vapply(runs, function(r) (r[2L] - r[1L] + 1L) == expected, logical(1L)))
    if (length(exact)) {
      return(runs[[exact[length(exact)]]][1L])
    }
  }

  lengths <- vapply(runs, function(r) r[2L] - r[1L] + 1L, integer(1L))
  run <- runs[[which.max(lengths)]]
  run[1L]
}

## read_matrix_file: Load a detailed phastCons matrix and its coordinate metadata.
read_matrix_file <- function(file, sep, score_start, n_total) {
  if (score_start <= 3L) {
    stop("Score columns must start after the first 3 coordinate columns.", call. = FALSE)
  }
  classes <- rep("NULL", n_total)
  classes[1L:3L] <- "character"
  classes[score_start:n_total] <- "numeric"

  d <- read.table(
    file, header = FALSE, sep = sep, quote = "", comment.char = "",
    fill = TRUE, colClasses = classes, stringsAsFactors = FALSE,
    na.strings = c("", "NA", "nan", "NaN"), check.names = FALSE
  )
  if (nrow(d) == 0L) {
    stop("No data rows found in input.", call. = FALSE)
  }
  list(
    mat  = as.matrix(d[, -c(1L:3L), drop = FALSE]),
    meta = d[, c(1L:3L), drop = FALSE]
  )
}

## detect_input_type: Detect whether the input is a detailed matrix or an averaged profile.
detect_input_type <- function(file, sep) {
  first  <- readLines(file, n = 1L, warn = FALSE)
  fields <- strsplit(first, if (identical(sep, "\t")) "\t" else "\\s+",
                     fixed = identical(sep, "\t"))[[1L]]
  if (length(fields) <= 6L) {
    sample <- read_sample(file, sep, nrows = 6L)
    if (nrow(sample) > 0L && all(vapply(sample, is.numeric, logical(1L)))) {
      return("ave")
    }
    if (nrow(sample) > 1L && !is.numeric(sample[[1L]])) {
      header_sample <- read.table(
        file, header = TRUE, sep = sep, quote = "", comment.char = "",
        fill = TRUE, nrows = 3L, stringsAsFactors = FALSE,
        na.strings = c("", "NA", "nan", "NaN")
      )
      if (nrow(header_sample) > 0L && all(vapply(header_sample, is.numeric, logical(1L)))) {
        return("ave")
      }
    }
  }
  "matrix"
}

## read_ave_file: Load an averaged phastCons profile file.
read_ave_file <- function(file, sep) {
  sample <- read_sample(file, sep, nrows = 3L)
  has_header <- nrow(sample) > 0L && !is.numeric(sample[[1L]])
  d <- read.table(
    file, header = has_header, sep = sep, quote = "", comment.char = "",
    fill = TRUE, stringsAsFactors = FALSE,
    na.strings = c("", "NA", "nan", "NaN"), check.names = FALSE
  )
  if (ncol(d) < 2L || nrow(d) == 0L) {
    stop("Invalid averaged profile file.", call. = FALSE)
  }

  coord <- suppressWarnings(as.numeric(d[[1L]]))
  if (anyNA(coord)) {
    stop("Could not parse coordinates in averaged profile.", call. = FALSE)
  }
  score_col <- if (ncol(d) >= 4L) 4L else ncol(d)
  y <- suppressWarnings(as.numeric(d[[score_col]]))
  if (all(is.na(y))) {
    stop("Could not parse scores in averaged profile.", call. = FALSE)
  }
  list(coord = coord, y = y)
}

## prepare_regions: Filter, subsample, and sort genomic regions and their score matrix.
prepare_regions <- function(mat, meta, o) {
  if (!is.null(o$region) && nzchar(o$region)) {
    parts <- strsplit(o$region, ":", fixed = TRUE)[[1L]]
    if (length(parts) == 2L && grepl("-", parts[2L], fixed = TRUE)) {
      chrom <- parts[1L]
      pos   <- strsplit(parts[2L], "-", fixed = TRUE)[[1L]]
      if (length(pos) < 2L) {
        stop("Invalid --region format.", call. = FALSE)
      }
      start <- suppressWarnings(as.numeric(pos[1L]))
      end   <- suppressWarnings(as.numeric(pos[2L]))
      if (anyNA(c(start, end))) {
        stop("Invalid --region coordinates.", call. = FALSE)
      }
      keep <- meta[[1L]] == chrom &
        suppressWarnings(as.numeric(meta[[2L]])) < end &
        suppressWarnings(as.numeric(meta[[3L]])) > start
    } else {
      chrom <- o$region
      keep  <- meta[[1L]] == chrom
    }
    keep[is.na(keep)] <- FALSE
    if (!any(keep)) {
      stop("No regions match --region.", call. = FALSE)
    }
    mat  <- mat[keep, , drop = FALSE]
    meta <- meta[keep, , drop = FALSE]
    msg("Regions after --region: ", nrow(mat))
  }

  if (!is.null(o$max_regions) && o$max_regions > 0L && nrow(mat) > o$max_regions) {
    set.seed(o$seed)
    idx  <- sample.int(nrow(mat), o$max_regions)
    mat  <- mat[idx, , drop = FALSE]
    meta <- meta[idx, , drop = FALSE]
    msg("Subsampled to ", nrow(mat), " regions")
  }

  if (o$sort_regions != "none" && nrow(mat) > 1L) {
    if (identical(o$sort_regions, "mean")) {
      ord <- order(rowMeans(mat, na.rm = TRUE), na.last = TRUE)
    } else if (identical(o$sort_regions, "center")) {
      mid <- ceiling(ncol(mat) / 2L)
      ord <- order(mat[, mid], na.last = TRUE)
    } else if (identical(o$sort_regions, "hclust")) {
      keep <- complete.cases(mat)
      m <- mat[keep, , drop = FALSE]
      if (nrow(m) < 3L) {
        stop("--sort-regions hclust needs at least 3 complete rows.", call. = FALSE)
      }
      hc  <- hclust(dist(m), method = "complete")
      ord <- which(keep)[order.dendrogram(as.dendrogram(hc))]
    } else {
      stop("Unknown --sort-regions value: ", o$sort_regions, call. = FALSE)
    }
    mat  <- mat[ord, , drop = FALSE]
    meta <- meta[ord, , drop = FALSE]
    msg("Sorted regions by ", o$sort_regions)
  }
  list(mat = mat, meta = meta)
}

## scale_matrix: Scale heatmap rows or columns before plotting.
scale_matrix <- function(mat, how) {
  if (identical(how, "none")) {
    return(mat)
  }
  if (identical(how, "row")) {
    center <- rowMeans(mat, na.rm = TRUE)
    scaled <- sweep(mat, 1L, center, "-")
    s2 <- rowSums(scaled^2, na.rm = TRUE) / (ncol(mat) - 1L)
    s2[!is.finite(s2) | s2 == 0] <- 1
    return(sweep(scaled, 1L, sqrt(s2), "/"))
  }
  if (identical(how, "col")) {
    center <- colMeans(mat, na.rm = TRUE)
    scaled <- sweep(mat, 2L, center, "-")
    s2 <- colSums(scaled^2, na.rm = TRUE) / (nrow(mat) - 1L)
    s2[!is.finite(s2) | s2 == 0] <- 1
    return(sweep(scaled, 2L, sqrt(s2), "/"))
  }
  stop("Unknown --scale-regions value: ", how, call. = FALSE)
}

## smooth_values: Smooth a numeric vector using a spline or moving average.
smooth_values <- function(x, y, spar, window) {
  if (!is.null(spar) && spar > 0) {
    ok <- is.finite(y)
    if (sum(ok) >= 3L) {
      fit <- stats::smooth.spline(x[ok], y[ok], spar = spar)
      return(as.numeric(stats::predict(fit, x)$y))
    }
  }
  if (!is.null(window) && window > 1L) {
    dx <- if (length(x) > 1L) abs(x[2L] - x[1L]) else 1
    if (!is.finite(dx) || dx == 0) {
      dx <- 1
    }
    k <- max(1L, as.integer(round(window / dx / 2)))
    return(
      vapply(seq_along(y), function(i) {
        idx <- seq.int(max(1L, i - k), min(length(y), i + k))
        mean(y[idx], na.rm = TRUE)
     },
     numeric(1L))
    )
  }
  y
}

## compute_profile: Compute the average profile and optional error band from the score matrix.
compute_profile <- function(mat, coord, o) {
  if (identical(o$profile_stat, "median")) {
    y <- apply(mat, 2L, stats::median, na.rm = TRUE)
  } else if (identical(o$profile_stat, "mean")) {
    y <- colMeans(mat, na.rm = TRUE)
  } else {
    stop("Unknown --profile-stat value: ", o$profile_stat, call. = FALSE)
  }

  err <- NULL
  if (o$error %in% c("sd", "sem")) {
    err <- apply(mat, 2L, stats::sd, na.rm = TRUE)
    if (identical(o$error, "sem")) {
      n   <- colSums(!is.na(mat))
      err <- err / sqrt(pmax(n, 1L))
    }
  }

  lower <- upper <- NULL
  if (!is.null(err)) {
    lower <- smooth_values(coord, y - err, o$smooth_spar, o$smooth_window)
    upper <- smooth_values(coord, y + err, o$smooth_spar, o$smooth_window)
  }
  y <- smooth_values(coord, y, o$smooth_spar, o$smooth_window)

  list(x = coord, y = y, lower = lower, upper = upper)
}

## resolve_limits: Determine heatmap color limits from user input or the data distribution.
resolve_limits <- function(lo, hi, values, q) {
  values <- values[is.finite(values)]
  if (!length(values)) {
    stop("Cannot determine color limits: no finite values.", call. = FALSE)
  }
  if (!is.null(lo) && !is.na(lo) && !is.null(hi) && !is.na(hi) && hi > lo) {
    return(c(lo, hi))
  }
  if (!is.null(q) && q > 0 && q < 0.5) {
    base <- as.numeric(stats::quantile(values, c(q, 1 - q), na.rm = TRUE))
  } else {
    base <- range(values)
  }
  if (!is.null(lo) && !is.na(lo)) {
    base[1L] <- lo
  }
  if (!is.null(hi) && !is.na(hi)) {
    base[2L] <- hi
  }
  if (!is.finite(base[1L]) || !is.finite(base[2L]) || base[1L] >= base[2L]) {
    base <- range(values)
  }
  base
}

## resolve_ylim: Determine y-axis limits for the profile plot.
resolve_ylim <- function(lo, hi, prof) {
  values <- c(prof$y, prof$lower, prof$upper)
  values <- values[is.finite(values)]
  if (!length(values)) {
    stop("Cannot determine y-axis limits: no finite values.", call. = FALSE)
  }
  r <- range(values)
  if (!is.null(lo) && !is.na(lo)) {
    r[1L] <- lo
  }
  if (!is.null(hi) && !is.na(hi)) {
    r[2L] <- hi
  }
  if (!is.finite(r[1L]) || !is.finite(r[2L]) || r[1L] >= r[2L]) {
    stop("Invalid y-axis limits.", call. = FALSE)
  }
  r
}

## make_palette: Build a 256-color palette from a named palette or custom colors.
make_palette <- function(pal, reverse) {
  n <- 256L
  g <- asNamespace("grDevices")
  pal_key <- tolower(pal)

  if (grepl(",", pal, fixed = TRUE)) {
    cols <- trimws(strsplit(pal, ",", fixed = TRUE)[[1L]])
    if (length(cols) < 2L) {
      stop("Custom --palette needs at least two colors.", call. = FALSE)
    }
    cols <- grDevices::colorRampPalette(cols)(n)
    if (reverse) {
      cols <- rev(cols)
    }
    return(cols)
  }

  if (exists("hcl.pals", envir = g, inherits = FALSE)) {
    hcl_pals  <- get("hcl.pals", envir = g)
    available <- hcl_pals()
    hit <- match(pal_key, tolower(available))
    if (!is.na(hit)) {
      hcl_colors <- get("hcl.colors", envir = g)
      return(hcl_colors(n, palette = available[hit], rev = reverse))
    }
  }

  fallback_palettes <- list(
    viridis = c(
      "#440154", "#482878", "#3E4A89", "#31688E", "#26828E",
      "#1F9E89", "#35B779", "#6DCD59", "#B4DE2C", "#FDE725"
    ),
    magma   = c(
      "#000004", "#1C1044", "#4B1278", "#7A1C8C", "#A8227B",
      "#D33E6D", "#ED695F", "#FA9E5B", "#FDE725"
    ),
    plasma  = c(
      "#0D0887", "#46039F", "#7201A8", "#9C179E", "#BD3786",
      "#D8576B", "#ED7953", "#FDB42F", "#F0F921"
    ),
    inferno = c(
      "#000004", "#1B0C41", "#4A0C6B", "#781C6D", "#A52C60",
      "#CF4446", "#ED6925", "#FB9A06", "#F7D13D", "#FCFFA4"
    ),
    cividis = c(
      "#00224E", "#123570", "#3B496C", "#575D6D", "#707173",
      "#8A8678", "#A59C74", "#C3B369", "#E1CC47", "#FDE725"
    )
  )
  if (pal_key %in% names(fallback_palettes)) {
    cols <- grDevices::colorRampPalette(fallback_palettes[[pal_key]])(n)
    if (reverse) cols <- rev(cols)
    return(cols)
  }

  builtin <- c(
    "heat.colors", "terrain.colors", "topo.colors",
    "cm.colors", "rainbow", "gray.colors"
    )
  hit <- match(pal_key, tolower(builtin))
  if (!is.na(hit)) {
    cols <- get(builtin[hit], envir = g)(n)
    if (reverse) {
      cols <- rev(cols)
    }
    return(cols)
  }

  if (requireNamespace("RColorBrewer", quietly = TRUE)) {
    info <- RColorBrewer::brewer.pal.info
    brewer_names <- rownames(info)
    hit <- match(pal_key, tolower(brewer_names))
    if (!is.na(hit)) {
      pal_name <- brewer_names[hit]
      k <- max(3L, min(n, as.integer(info[pal_name, "maxcolors"])))
      cols <- grDevices::colorRampPalette(RColorBrewer::brewer.pal(k, pal_name))(n)
      if (reverse) {
        cols <- rev(cols)
      }
      return(cols)
    }
  }

  stop(
    sprintf(
      "Unknown palette '%s'. Use an hcl.colors name, a built-in R palette name, or comma-separated colors.",
      pal
      ), call. = FALSE
    )
}

## infer_output_type: Infer the image file type from the output name or user setting.
infer_output_type <- function(output, declared) {
  declared <- tolower(declared)
  if (declared != "auto") {
    return(declared)
  }
  ext <- tolower(file_ext(output))
  map <- c(
    png = "png", pdf = "pdf", svg = "svg", tif = "tiff",
    tiff = "tiff", jpg = "jpeg", jpeg = "jpeg",
    eps = "eps", ps = "eps"
  )
  if (ext %in% names(map)) {
    return(unname(map[ext]))
  }
  "png"
}

## prepare_outputs: Build the single output file path for the requested plot type.
prepare_outputs <- function(o) {
  type <- infer_output_type(if (is.null(o$output)) "" else o$output, o$output_type)
  if (!type %in% c("png", "pdf", "svg", "tiff", "jpeg", "eps")) {
    stop("Unsupported --output-type: ", type, call. = FALSE)
  }

  if (is.null(o$output)) {
    first_input <- if (length(o$input) > 1L) o$input[1L] else o$input
    base <- strip_ext(basename(first_input))
    dir  <- dirname(first_input)
    suffix <- if (identical(o$plot, "both")) "both" else o$plot
    f <- file.path(dir, paste0(base, "_", suffix, ".", type))
  } else {
    f <- o$output
    if (!identical(o$output_type, "auto")) {
      f <- paste0(strip_ext(f), ".", type)
    }
    if (!nzchar(file_ext(f))) {
      f <- paste0(f, ".", type)
    }
  }
  list(type = type, files = list(plot = f))
}

## open_device: Open the selected graphics device for an output file.
open_device <- function(file, type, width, height, dpi, bg) {
  if (!is.character(file) || length(file) != 1L || is.na(file)) {
    stop("Output file must be a single non-missing character string.", call. = FALSE)
  }
  dir <- dirname(file)
  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  switch(
    type,
    png = png(file, width = width, height = height, units = "in", res = dpi, bg = bg),
    pdf = pdf(file, width = width, height = height, bg = bg),
    svg = svg(file, width = width, height = height, bg = bg),
    tiff = tiff(
      file, width = width, height = height, units = "in",
      res = dpi, compression = "lzw", bg = bg
    ),
    jpeg = jpeg(
      file, width = width, height = height, units = "in",
      res = dpi, quality = 90, bg = bg
    ),
    eps = grDevices::postscript(
      file, width = width, height = height,
      horizontal = FALSE, onefile = FALSE,
      paper = "special", bg = bg
    ),
    stop("Unsupported image type: ", type, call. = FALSE)
  )
  invisible(NULL)
}

## x_axis_label: Return the x-axis label, using a default when none is supplied.
x_axis_label <- function(o) {
  if (!is.null(o$x_label) && nzchar(o$x_label)) {
    return(o$x_label)
  }
  paste0("Distance to center (", o$x_unit, ")")
}

## draw_colorbar_panel: Draw the heatmap color key in the current panel.
draw_colorbar_panel <- function(colors, zlim, o) {
  grad <- matrix(seq(zlim[1L], zlim[2L], length.out = 100L), nrow = 1L)
  image(
    x = 1L, y = seq(zlim[1L], zlim[2L], length.out = 100L),
    z = grad, col = colors, zlim = zlim,
    axes = FALSE, xlab = "", ylab = ""
  )
  axis(4L, cex.axis = o$font_size / 12)
  box()
  invisible(NULL)
}

## draw_heatmap_panel: Draw the score matrix in the current heatmap panel.
draw_heatmap_panel <- function(mat, coord, o, colors, zlim, dev_type,
                               draw_x_axis = TRUE, draw_colorbar = TRUE,
                               main = o$title) {
  z <- t(mat)
  z <- z[nrow(z):1L, , drop = FALSE]
  use_raster <- !dev_type %in% c("pdf", "svg", "eps")
  if (!use_raster && nrow(mat) > 2000L) {
    message(
      "Warning: vector heatmap with many regions can be very large; consider --max-regions or a raster format."
      )
  }

  image(
    x = coord, y = seq_len(nrow(mat)), z = z,
    col = colors, zlim = zlim, axes = FALSE,
    xlab = if (draw_x_axis) x_axis_label(o) else "",
    ylab = "", main = main, useRaster = use_raster
  )
  if (draw_x_axis) {
    axis(1L)
  }
  ## Region index ticks on the left are intentionally omitted. Draw the y label
  ## manually so its distance from the heatmap can be tuned independently of
  ## the default axis-title position (mgp[1] = 3 text lines).
  if (!is.null(o$heatmap_y_label) && nzchar(o$heatmap_y_label)) {
    mtext(
      o$heatmap_y_label, side = 2L,
      line = if (is.null(o$heatmap_label_line)) 1 else o$heatmap_label_line,
      cex = o$font_size / 12
    )
  }
  if (o$center_line) {
    abline(v = 0, col = o$center_line_color, lwd = o$line_width)
  }
  box()

  if (draw_colorbar) {
    draw_colorbar_panel(colors, zlim, o)
  }
  invisible(NULL)
}

## draw_profile_panel: Draw the average profile in the current profile panel.
draw_profile_panel <- function(prof, mat, coord, o, ylim,
                               draw_x_axis = TRUE, main = o$title) {
  x <- if (identical(o$x_unit, "kb")) coord / 1000 else coord
  line_col <- o$line_color
  fill_col <- if (is.null(o$fill_color)) line_col else o$fill_color

  plot(
    x, prof$y, type = "n", axes = FALSE,
    xlim = range(x, na.rm = TRUE), ylim = ylim,
    xlab = if (draw_x_axis) x_axis_label(o) else "",
    ylab = o$y_label, main = main
  )

  if (!is.null(prof$lower) && !is.null(prof$upper)) {
    polygon(
      c(x, rev(x)), c(prof$upper, rev(prof$lower)),
      col = grDevices::adjustcolor(fill_col, alpha.f = 0.20),
      border = NA
    )
  }

  if (o$individual_lines && !is.null(mat)) {
    idx <- seq_len(nrow(mat))
    if (length(idx) > o$max_individual) {
      set.seed(o$seed)
      idx <- sample(idx, o$max_individual)
    }
    ind_col <- grDevices::adjustcolor(
      o$individual_color,
      alpha.f = min(1, max(0, o$individual_alpha))
    )
    for (i in idx) {
      lines(x, mat[i, ], col = ind_col, lwd = 0.4)
    }
  }

  lines(x, prof$y, col = line_col, lwd = o$line_width)
  if (o$center_line) {
    abline(v = 0, col = o$center_line_color, lwd = o$line_width)
  }
  if (draw_x_axis) {
    axis(1L)
  }
  axis(2L)
  box()
  invisible(NULL)
}

## plot_heatmap: Draw the phastCons heatmap with a color key.
plot_heatmap <- function(mat, coord, o, colors, zlim, out_file, dev_type) {
  msg("Writing heatmap: ", out_file)
  open_device(out_file, dev_type, o$width, o$height, o$dpi, o$background)
  old_par <- par(no.readonly = TRUE)
  on.exit({
    par(old_par)
    try(dev.off(), silent = TRUE)
  }, add = TRUE)

  layout(matrix(c(1L, 2L), nrow = 1L), widths = c(6, 1.3))
  par(
    mar = c(5, 5, 2, 1),
    cex.axis = o$font_size / 12,
    cex.lab = o$font_size / 12,
    cex.main = o$font_size / 12
  )
  draw_heatmap_panel(
    mat, coord, o, colors, zlim, dev_type,
    draw_x_axis = TRUE, draw_colorbar = FALSE, main = o$title
  )

  ## The color key sits in a narrow panel and needs its own small margins;
  ## reusing the heatmap margins here causes "figure margins too large".
  par(mar = c(5, 0, 2, 4))
  draw_colorbar_panel(colors, zlim, o)
  invisible(NULL)
}

## plot_profile: Draw the average phastCons profile with optional error and individual lines.
plot_profile <- function(prof, mat, coord, o, ylim, out_file, dev_type) {
  msg("Writing profile: ", out_file)
  open_device(out_file, dev_type, o$width, o$height, o$dpi, o$background)
  old_par <- par(no.readonly = TRUE)
  on.exit({
    par(old_par)
    try(dev.off(), silent = TRUE)
  }, add = TRUE)

  par(
    mar = c(5, 5, 2, 2),
    cex.axis = o$font_size / 12,
    cex.lab = o$font_size / 12,
    cex.main = o$font_size / 12
  )
  draw_profile_panel(
    prof, mat, coord, o, ylim,
    draw_x_axis = TRUE, main = o$title
  )
  invisible(NULL)
}

## plot_combined: Draw the profile above the heatmap in one integrated figure.
plot_combined <- function(prof, mat, hm, coord, o, colors, zlim, ylim,
                          out_file, dev_type) {
  msg("Writing combined plot: ", out_file)
  open_device(out_file, dev_type, o$width, o$height, o$dpi, o$background)
  old_par <- par(no.readonly = TRUE)
  on.exit({
    par(old_par)
    try(dev.off(), silent = TRUE)
  }, add = TRUE)

  layout(
    matrix(c(1L, 0L, 2L, 3L), nrow = 2L, byrow = TRUE),
    widths = c(6, 1.3), heights = c(o$profile_height, 2)
  )
  par(
    cex.axis = o$font_size / 12,
    cex.lab = o$font_size / 12,
    cex.main = o$font_size / 12
  )

  ## Both panels share the same column, so their left/right margins must match
  ## exactly; otherwise the plot regions differ in width and the x axis and the
  ## center line do not line up with the heatmap below.
  par(mar = c(0, 5, 2, 1))
  draw_profile_panel(
    prof, mat, coord, o, ylim,
    draw_x_axis = FALSE, main = o$title
  )

  par(mar = c(5, 5, 0, 1))
  draw_heatmap_panel(
    hm, coord, o, colors, zlim, dev_type,
    draw_x_axis = TRUE, draw_colorbar = FALSE, main = NULL
  )

  par(mar = c(5, 0, 0, 4))
  draw_colorbar_panel(colors, zlim, o)
  invisible(NULL)
}

## read_one_profile: Read one input file and return its average profile for comparison.
read_one_profile <- function(file, o) {
  first <- readLines(file, n = 1L, warn = FALSE)
  if (!length(first)) {
    stop("Input file is empty: ", file, call. = FALSE)
  }
  sep <- resolve_sep(o$delimiter, first)
  itype <- o$input_type
  if (identical(itype, "auto")) {
    itype <- detect_input_type(file, sep)
  }
  msg("  format: ", itype)

  if (identical(itype, "ave")) {
    av <- read_ave_file(file, sep)
    y  <- smooth_values(av$coord, av$y, o$smooth_spar, o$smooth_window)
    return(list(x = av$coord, y = y))
  }

  sample <- read_sample(file, sep, nrows = 5L)
  score_start <- detect_score_start(sample, o$flank, o$meta_cols)
  detailed <- read_matrix_file(file, sep, score_start, ncol(sample))
  prepared <- prepare_regions(detailed$mat, detailed$meta, o)
  coord <- (seq_len(ncol(prepared$mat)) - (ncol(prepared$mat) + 1L) / 2) * o$bin_size
  quiet <- o
  quiet$error <- "none"
  prof <- compute_profile(prepared$mat, coord, quiet)
  msg("  regions: ", nrow(prepared$mat), ", positions: ", length(coord))
  list(x = prof$x, y = prof$y)
}

## align_profiles: Put profiles from different files on a common coordinate grid.
align_profiles <- function(profiles) {
  if (length(profiles) == 1L) {
    return(list(coord = profiles[[1L]]$x, profiles = profiles))
  }
  lengths <- vapply(profiles, function(p) length(p$x), integer(1L))
  grid <- profiles[[which.max(lengths)]]$x
  lo <- max(vapply(profiles, function(p) min(p$x, na.rm = TRUE), numeric(1L)))
  hi <- min(vapply(profiles, function(p) max(p$x, na.rm = TRUE), numeric(1L)))
  if (is.finite(lo) && is.finite(hi) && hi > lo) {
    grid <- grid[grid >= lo & grid <= hi]
  }
  if (!length(grid)) {
    stop("Input files have no overlapping coordinate range.", call. = FALSE)
  }
  aligned <- lapply(profiles, function(p) {
    ok <- is.finite(p$x) & is.finite(p$y)
    y <- if (length(p$x) == length(grid) && all(p$x == grid)) {
      p$y
    } else {
      stats::approx(p$x[ok], p$y[ok], xout = grid)$y
    }
    list(x = grid, y = y)
  })
  list(coord = grid, profiles = aligned)
}

## draw_grouped_profile_panel: Draw overlaid average curves in the current panel.
draw_grouped_profile_panel <- function(profiles, labels, colors, o, ylim,
                                       draw_x_axis = TRUE, main = o$title) {
  x <- if (identical(o$x_unit, "kb")) profiles[[1L]]$x / 1000 else profiles[[1L]]$x
  plot(
    x, profiles[[1L]]$y, type = "n", axes = FALSE,
    xlim = range(x, na.rm = TRUE), ylim = ylim,
    xlab = if (draw_x_axis) x_axis_label(o) else "",
    ylab = o$y_label, main = main
  )
  for (i in seq_along(profiles)) {
    lines(x, profiles[[i]]$y, col = colors[i], lwd = o$line_width)
  }
  if (o$center_line) {
    abline(v = 0, col = o$center_line_color, lwd = o$line_width)
  }
  if (draw_x_axis) {
    axis(1L)
  }
  axis(2L)
  box()
  if (!is.null(o$legend) && nzchar(o$legend) && !identical(tolower(o$legend), "none")) {
    legend(
      o$legend, legend = labels, col = colors, lwd = o$line_width,
      bty = "n", cex = o$font_size / 14
    )
  }
  invisible(NULL)
}

## plot_grouped_profile: Save an overlaid multi-file profile comparison figure.
plot_grouped_profile <- function(profiles, labels, colors, o, ylim,
                                 out_file, dev_type) {
  msg("Writing comparison profile: ", out_file)
  open_device(out_file, dev_type, o$width, o$height, o$dpi, o$background)
  old_par <- par(no.readonly = TRUE)
  on.exit({
    par(old_par)
    try(dev.off(), silent = TRUE)
  }, add = TRUE)

  par(
    mar = c(5, 5, 2, 2),
    cex.axis = o$font_size / 12,
    cex.lab = o$font_size / 12,
    cex.main = o$font_size / 12
  )
  draw_grouped_profile_panel(
    profiles, labels, colors, o, ylim, draw_x_axis = TRUE, main = o$title
  )
  invisible(NULL)
}

## -------------------------------------------------------------------------
## Main
## -------------------------------------------------------------------------
inputs <- split_list_arg(opt$input)
if (!length(inputs)) {
  stop("--input/-i is required. Use --help for usage.", call. = FALSE)
}
missing <- inputs[!file.exists(inputs)]
if (length(missing)) {
  stop("Input file not found: ", paste(missing, collapse = ", "), call. = FALSE)
}
if (identical(opt$plot, "curve")) {
  opt$plot <- "profile"
}
if (!opt$plot %in% c("heatmap", "profile", "both")) {
  stop("Invalid --plot value.", call. = FALSE)
}
if (!opt$input_type %in% c("auto", "matrix", "ave")) {
  stop("Invalid --input-type value.", call. = FALSE)
}
if (!opt$x_unit %in% c("bp", "kb")) {
  stop("Invalid --x-unit value.", call. = FALSE)
}
if (opt$width <= 0 || opt$height <= 0 || opt$dpi <= 0) {
  stop("Width, height and dpi must be positive.", call. = FALSE)
}
if (opt$profile_height <= 0) {
  stop("--profile-height must be positive.", call. = FALSE)
}
if (opt$heatmap_label_line < 0) {
  stop("--heatmap-label-line must be non-negative.", call. = FALSE)
}

multi <- length(inputs) > 1L
if (multi && !identical(opt$plot, "profile")) {
  stop("Multiple input files require --plot profile (overlaid average curves).", call. = FALSE)
}
if (multi && opt$error %in% c("sd", "sem")) {
  message("Note: --error is ignored for multi-file comparison.")
}

out <- prepare_outputs(opt)

if (multi) {
  ## Read each file as an average profile, align coordinates, then overlay.
  profiles <- lapply(inputs, function(f) {
    msg("Reading profile from: ", f)
    read_one_profile(f, opt)
  })
  labels <- split_list_arg(opt$samples_label)
  if (length(labels) != length(profiles)) {
    labels <- vapply(inputs, function(f) strip_ext(basename(f)), character(1L))
    msg("Using file basenames as legend labels.")
  }
  aligned  <- align_profiles(profiles)
  profiles <- aligned$profiles
  colors   <- split_list_arg(opt$samples_color)
  if (!length(colors)) {
    colors <- c(
      opt$line_color, "#E6550D", "#31A354", "#756BB1", "#D73027", "#17BECF", "#8C564B", "#BCBD22"
    )
  }
  colors <- rep_len(colors, length(profiles))
  msg("Comparing ", length(profiles), " files over ", length(aligned$coord), " positions")
  combined <- list(
    y = unlist(lapply(profiles, function(p) p$y)), lower = NULL, upper = NULL
  )
  ylim <- resolve_ylim(opt$y_min, opt$y_max, combined)
  msg("Profile y-axis limits: ", ylim[1L], " to ", ylim[2L])
  plot_grouped_profile(
    profiles, labels, colors, opt, ylim, out$files$plot, out$type
  )
} else {
  first_line <- readLines(inputs[1L], n = 1L, warn = FALSE)
  if (!length(first_line)) stop("Input file is empty.", call. = FALSE)
  sep <- resolve_sep(opt$delimiter, first_line)
  msg(
    "Delimiter resolved as: ",
    if (identical(sep, "\t")) "tab" else if (identical(sep, "")) "whitespace" else sep
  )

  input_type <- opt$input_type
  if (identical(input_type, "auto")) {
    input_type <- detect_input_type(inputs[1L], sep)
  }
  msg("Input type: ", input_type)

  mat   <- NULL
  meta  <- NULL
  coord <- NULL
  ave_y <- NULL

  if (identical(input_type, "ave")) {
    ave <- read_ave_file(inputs[1L], sep)
    coord <- ave$coord
    ave_y <- ave$y
    msg("Read averaged profile with ", length(coord), " positions")
  } else {
    sample <- read_sample(inputs[1L], sep, nrows = 5L)
    score_start <- detect_score_start(sample, opt$flank, opt$meta_cols)
    n_total <- ncol(sample)
    msg("Score columns start at column ", score_start, " of ", n_total)

    detailed <- read_matrix_file(inputs[1L], sep, score_start, n_total)
    mat  <- detailed$mat
    meta <- detailed$meta
    msg("Read ", nrow(mat), " regions x ", ncol(mat), " positions")

    expected <- 2L * as.integer(opt$flank) + 1L
    if (ncol(mat) != expected) {
      message(
        sprintf(
          "Note: detected %d score columns, but --flank implies %d. Using the detected column count.",
          ncol(mat), expected
        )
      )
    }

    detailed <- prepare_regions(mat, meta, opt)
    mat  <- detailed$mat
    meta <- detailed$meta

    coord <- (seq_len(ncol(mat)) - (ncol(mat) + 1L) / 2) * opt$bin_size
    if (ncol(mat) %% 2L == 0L) {
      message("Note: even number of score columns; center is between two bins.")
    }
  }

  colors <- if (opt$plot %in% c("heatmap", "both")) {
    make_palette(opt$palette, opt$reverse_color)
  } else {
    NULL
  }
  hm <- NULL
  zlim <- NULL
  prof <- NULL
  ylim <- NULL

  if (opt$plot %in% c("heatmap", "both")) {
    if (is.null(mat)) {
      stop(
        "Heatmap requires a detailed matrix input (*.cns), not an averaged profile.",
        call. = FALSE
      )
    }
    hm <- scale_matrix(mat, opt$scale_regions)
    vals <- hm[is.finite(hm)]
    if (!identical(opt$scale_regions, "none") && is.null(opt$min) && is.null(opt$max)) {
      zlim <- c(-3, 3)
    } else {
      zlim <- resolve_limits(opt$min, opt$max, vals, opt$quantile)
    }
    msg("Heatmap color limits: ", zlim[1L], " to ", zlim[2L])
  }

  if (opt$plot %in% c("profile", "both")) {
    if (!is.null(mat)) {
      prof <- compute_profile(mat, coord, opt)
    } else {
      y <- smooth_values(coord, ave_y, opt$smooth_spar, opt$smooth_window)
      prof <- list(x = coord, y = y, lower = NULL, upper = NULL)
    }
    ylim <- resolve_ylim(opt$y_min, opt$y_max, prof)
    ## In the combined figure the profile panel is short, so a y axis that
    ## starts at the data minimum exaggerates the curve. Anchor it at zero for
    ## non-negative scores, as deepTools does; --y-min still overrides this.
    if (identical(opt$plot, "both") && is.null(opt$y_min) && ylim[1L] >= 0) {
      ylim[1L] <- 0
    }
    msg("Profile y-axis limits: ", ylim[1L], " to ", ylim[2L])
  }

  if (identical(opt$plot, "both")) {
    plot_combined(
      prof, mat, hm, coord, opt, colors, zlim, ylim, out$files$plot, out$type
    )
  } else if (identical(opt$plot, "heatmap")) {
    plot_heatmap(hm, coord, opt, colors, zlim, out$files$plot, out$type)
  } else {
    plot_profile(prof, mat, coord, opt, ylim, out$files$plot, out$type)
  }
}

cat("Output written:\n")
for (f in unlist(out$files)) {
  cat("  ", f, "\n", sep = "")
}
