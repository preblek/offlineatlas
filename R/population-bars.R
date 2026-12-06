# Population totals are supplied explicitly. They need not equal the population
# represented by the map's polygons, which can omit small countries entirely.
set_population_bars <- function(x, data = NULL, id = "id", time = "year",
                                population = "population", variable = NULL,
                                value = variable, totals = NULL, total = population,
                                title = "Population by mapped value",
                                denominator_label = "Total population",
                                source = "") {
  check_atlas(x)
  if (is.null(data)) { x$population_bars <- NULL; return(x) }
  comparison_periods(x)
  if (is.null(variable)) variable <- x$variables[[1]]$source_column
  if (is.null(value)) value <- variable
  for (s in c(id, time, population, variable, value, total)) scalar_text(s, "Column name")
  for (s in list(title, denominator_label)) scalar_text(s, "Population label")
  if (!is.character(source) || length(source) != 1L || is.na(source))
    stop("source must be one character string", call. = FALSE)
  v <- Filter(function(v) identical(v$source_column, variable), x$variables)
  if (length(v) != 1L) stop("Unknown population-bar variable", call. = FALSE)
  if (!is.data.frame(data) || !all(c(id,time,population,value) %in% names(data)))
    stop("data must contain the id, time, population and value columns", call. = FALSE)
  if (!is.data.frame(totals) || !all(c(time,total) %in% names(totals)))
    stop("Supply totals with one time and total-population row per period", call. = FALSE)
  rows <- data.frame(id = as.character(data[[id]]), time = as.character(data[[time]]),
    value = data[[value]], population = data[[population]], stringsAsFactors = FALSE)
  denominators <- data.frame(time = as.character(totals[[time]]), population = totals[[total]])
  if (anyNA(rows[c("id","time")]) || any(!nzchar(rows$id)) || any(!nzchar(rows$time)) ||
      anyDuplicated(rows[c("id","time")]))
    stop("Population observations need unique, nonmissing id-time pairs", call. = FALSE)
  if (anyNA(denominators$time) || anyDuplicated(denominators$time))
    stop("Population totals need unique, nonmissing periods", call. = FALSE)
  if (!is.numeric(rows$population) || any(!is.na(rows$population) &
      (!is.finite(rows$population) | rows$population < 0)) ||
      !is.numeric(denominators$population) || any(!is.finite(denominators$population) | denominators$population <= 0))
    stop("Populations must be nonnegative numbers or NA; totals must be finite and positive", call. = FALSE)
  if (identical(v[[1]]$type,"categorical")) {
    rows$value <- as.character(rows$value)
    if (any(!is.na(rows$value) & !rows$value %in% unlist(v[[1]]$categories)))
      stop("Population values include an unknown category", call. = FALSE)
  } else if (!is.numeric(rows$value) || any(!is.na(rows$value) & !is.finite(rows$value)))
    stop("Numeric population-bar values must be finite numbers or NA", call. = FALSE)
  periods <- vapply(x$area_frames, function(f) f$time, character(1))
  if (!all(periods %in% rows$time) || !all(periods %in% denominators$time))
    stop("Population data and totals must cover every atlas period", call. = FALSE)
  rows <- rows[rows$time %in% periods, , drop = FALSE]
  denominators <- denominators[match(periods, denominators$time), , drop = FALSE]
  x$population_bars <- list(variable = variable, title = title,
    denominator_label = denominator_label, source = source,
    data = rows, totals = denominators)
  # Validate denominators immediately, before an export can be created.
  population_shares(x)
  x
}

population_shares <- function(x, times = NULL) {
  check_atlas(x)
  config <- x$population_bars
  if (is.null(config)) stop("Configure population bars with set_population_bars first", call. = FALSE)
  v <- Filter(function(v) identical(v$source_column, config$variable), x$variables)[[1]]
  available <- vapply(x$area_frames, function(f) f$time, character(1))
  if (is.null(times)) times <- available
  times <- as.character(times)
  if (!length(times) || anyNA(times) || anyDuplicated(times) || !all(times %in% available))
    stop("times must identify distinct available periods", call. = FALSE)
  categorical <- identical(v$type,"categorical")
  breaks <- unlist(v$breaks, use.names = FALSE)
  if (categorical) labels <- unlist(v$categories, use.names = FALSE) else {
    b <- format_atlas_numbers(breaks, v$number_format)
    labels <- c(paste0("<", b[1]), if (length(b)>1) paste0(utils::head(b,-1)," to <",utils::tail(b,-1)),
      paste0("\u2265",utils::tail(b,1)))
  }
  if (!is.null(x$legend$labels[[config$variable]])) labels <- unlist(x$legend$labels[[config$variable]])
  keys <- paste0("class_",seq_along(labels))
  colors <- if (is.null(v$colors)) c("#edf4db","#c7dfb1","#8fc1a0","#4c9d91","#247577","#164c60")[seq_along(labels)] else unlist(v$colors)
  separate_zero <- !categorical && !is.null(v$zero_color)
  if (separate_zero) {
    zero <- findInterval(0,breaks)+1L
    labels[zero] <- paste0(labels[zero]," (excluding zero)")
    keys <- c(keys,"zero"); colors <- c(colors,v$zero_color)
    labels <- c(labels,if(is.null(v$zero_label)) "Recorded zero" else v$zero_label)
  }
  keys <- c(keys,"missing")
  colors <- c(colors,if(is.null(v$missing_color)) "#d8dbd7" else v$missing_color)
  labels <- c(labels,if(is.null(x$legend$missing_label)) "Unavailable or unmatched" else x$legend$missing_label)
  out <- lapply(times, function(period) {
    r <- config$data[config$data$time==period,,drop=FALSE]
    denominator <- config$totals$population[match(period,config$totals$time)]
    reported <- sum(r$population,na.rm=TRUE)
    if (reported > denominator)
      stop("Reported country populations exceed the supplied total in ",period,
        "; check for duplicate or overlapping populations", call. = FALSE)
    groups <- if(categorical) match(r$value,unlist(v$categories)) else findInterval(r$value,breaks)+1L
    group_keys <- ifelse(is.na(r$value),"missing",paste0("class_",groups))
    if(separate_zero) group_keys[!is.na(r$value)&r$value==0] <- "zero"
    counts <- vapply(keys,function(k) sum(r$population[group_keys==k],na.rm=TRUE),numeric(1))
    # The residual is unclassified, not assigned an inferred life expectancy.
    counts[length(counts)] <- counts[length(counts)] + denominator-reported
    data.frame(time=period,variable=config$variable,key=keys,label=labels,color=colors,
      population=unname(counts),share=unname(counts)/denominator,denominator=denominator,
      unallocated_population=denominator-reported,
      missing_population_records=sum(is.na(r$population)),source=config$source,
      stringsAsFactors=FALSE)
  })
  do.call(rbind,out)
}
