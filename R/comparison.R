# Two snapshots of the same area variable share geometry and fixed scales.
comparison_periods <- function(x, times = NULL) {
  if (!is.null(x$nodes) || is.null(x$areas) || !length(x$variables) ||
      length(x$area_frames) < 2L)
    stop("Comparison needs an area time series with at least two periods and no network nodes", call. = FALSE)
  available <- vapply(x$area_frames, function(f) f$time, character(1))
  if (is.null(times)) {
    numeric <- suppressWarnings(as.numeric(available))
    ordered <- available[order(if (anyNA(numeric)) available else numeric)]
    times <- ordered[c(1L, length(ordered))]
  }
  times <- as.character(times)
  if (length(times) != 2L || anyNA(times) || anyDuplicated(times) ||
      !all(times %in% available))
    stop("times must identify exactly two different available periods", call. = FALSE)
  times
}

set_comparison <- function(x, times = NULL, enabled = TRUE) {
  check_atlas(x)
  if (!is.logical(enabled) || length(enabled) != 1L || is.na(enabled))
    stop("enabled must be TRUE or FALSE", call. = FALSE)
  if (!enabled) { x$comparison <- NULL; return(x) }
  x$comparison <- list(times = as.list(comparison_periods(x, times)))
  x
}

comparison_ggplot <- function(x, times, variable) {
  times <- comparison_periods(x, times)
  # Counts would differ between panels; a shared categorical key has no counts.
  x$comparison <- NULL
  x$legend$show_counts <- FALSE
  plots <- lapply(times, function(time) as_ggplot(x, variable = variable, time = time))
  plot <- plots[[1]]
  rows <- do.call(rbind, lapply(plots, function(p) p$data))
  # Always keep a missing key even if only the second panel has missing values.
  keys <- unique(unlist(lapply(plots, function(p) levels(p$data$fill_key))))
  rows$fill_key <- factor(as.character(rows$fill_key), levels = keys)
  rows$comparison_period <- factor(rows$time, levels = times)
  plot$data <- rows
  v <- if (is.null(variable)) x$variables[[1]] else
    Filter(function(v) identical(v$source_column, variable), x$variables)[[1]]
  if (identical(v$type, "categorical") && "missing" %in% keys &&
      !"missing" %in% plots[[1]]$scales$scales[[1]]$limits) {
    plot$scales <- plots[[2]]$scales
  }
  plot + ggplot2::facet_wrap(~comparison_period, nrow = 1, drop = FALSE) +
    ggplot2::labs(subtitle = paste(c(v$label, if (nzchar(x$units)) paste("Units", x$units)), collapse = " | ")) +
    ggplot2::theme(strip.text = ggplot2::element_text(size = 14, face = "bold"),
      panel.spacing = grid::unit(5, "mm"))
}
