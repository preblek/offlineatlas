html_escape <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}

# gzfile writes a real gzip stream. memCompress(type = "gzip") writes zlib,
# which is a different format from the browser's DecompressionStream("gzip").
gzip_payload <- function(bytes) {
  path <- tempfile(fileext = ".gz")
  on.exit(unlink(path))
  con <- gzfile(path, open = "wb", compression = 9)
  tryCatch(writeBin(bytes, con), finally = close(con))
  readBin(path, what = "raw", n = file.info(path)$size)
}

export_html <- function(x, file, overwrite = FALSE, compress = FALSE) {
  check_atlas(x)
  comparison <- !is.null(x$comparison)
  if (comparison) {
    comparison_periods(x, unlist(x$comparison$times))
    if (isTRUE(x$inset$visible))
      warning("Comparison output omits the geographic inset", call. = FALSE)
  }
  scalar_text(file, "file")
  if (is.null(x$nodes) && is.null(x$areas)) stop("Add nodes or areas before export", call. = FALSE)
  if (!is.logical(overwrite) || length(overwrite) != 1 || is.na(overwrite)) stop("overwrite must be TRUE or FALSE", call. = FALSE)
  if (!is.logical(compress) || length(compress) != 1 || is.na(compress)) stop("compress must be TRUE or FALSE", call. = FALSE)
  if (file.exists(file) && !overwrite) stop("File exists; use overwrite = TRUE", call. = FALSE)
  for (key in names(x$legend$labels)) {
    variable <- Filter(function(v) identical(v$source_column, key), x$variables)
    if (length(variable) != 1L) stop("Unknown legend variable: ", key, call. = FALSE)
    v <- variable[[1]]
    count <- if (identical(v$type, "categorical")) length(v$categories) else length(v$breaks) + 1L
    if (length(x$legend$labels[[key]]) != count)
      stop("Legend labels need one entry per interval or category for ", key, call. = FALSE)
  }
  if (!is.null(x$controls$initial_source) &&
      (!x$directed || !x$controls$initial_source %in% x$edges$from))
    stop("initial_source must identify a source in directed edges", call. = FALSE)
  times <- c(x$edges$time, vapply(x$area_frames, function(frame) frame$time, character(1)))
  if (!is.null(x$controls$initial_time) && !x$controls$initial_time %in% times)
    stop("initial_time is not present in the relationships or area periods", call. = FALSE)
  browser_data <- unclass(x)
  if (!is.null(x$population_bars)) {
    if (!comparison) warning("Population bars are shown only in the comparison viewer", call. = FALSE)
    browser_data$population_bars$shares <- population_shares(x)
  }
  # The exported viewer records the version doing the export, including when
  # x was restored from an older R session. The original object is unchanged.
  browser_data$package_version <- atlas_package_version()
  attr(browser_data, "area_geometry") <- NULL
  attr(browser_data, "node_attributes") <- NULL
  attr(browser_data, "network_layout") <- NULL
  payload <- jsonlite::toJSON(browser_data, auto_unbox = TRUE, na = "null", null = "null",
    dataframe = "rows", digits = NA)
  # Escape '<' even inside ordinary labels so a closing script tag is inert.
  payload <- gsub("<", "\\u003c", payload, fixed = TRUE)
  read_asset <- function(name) paste(readLines(system.file("runtime", name,
    package = "offlineatlas", mustWork = TRUE), warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  body <- gsub("{{PACKAGE_VERSION}}", html_escape(browser_data$package_version),
    read_asset(if (comparison) "comparison-body.html" else "body.html"), fixed = TRUE)
  data_tag <- '<script id="atlas-data" type="application/json">'
  runtime <- read_asset(if (comparison) "comparison.js" else "atlas.js")
  loading <- ""
  if (compress) {
    payload <- jsonlite::base64_enc(gzip_payload(charToRaw(enc2utf8(payload))))
    data_tag <- '<script id="atlas-data" type="application/octet-stream" data-encoding="gzip">'
    loading <- '<p id="atlas-load-status" role="status">Opening compressed atlas...</p>'
    runtime <- paste0("(async () => {\n", read_asset("decompress.js"), "\n", runtime,
      "\n})().catch(error => {\n",
      "  const message = document.createElement('p');\n",
      "  message.id = 'atlas-load-error'; message.setAttribute('role', 'alert');\n",
      "  message.style.cssText = 'padding:2rem;max-width:48rem;margin:auto';\n",
      "  message.textContent = error.atlasUnsupported ? error.message : ",
      "'This compressed atlas could not be opened. The file may be incomplete or damaged. Try downloading it again, or ask for an uncompressed export.';\n",
      "  document.body.replaceChildren(message);\n",
      "});")
  }
  # Fixed assembly keeps user data out of template replacement expressions.
  html <- paste0('<!doctype html>\n<html lang="en"><head><meta charset="utf-8">',
    '<meta name="viewport" content="width=device-width,initial-scale=1">',
    '<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; script-src \'unsafe-inline\'; style-src \'unsafe-inline\'; img-src blob: data:; font-src \'none\'; connect-src \'none\'; base-uri \'none\'; form-action \'none\'">',
    '<title>', html_escape(x$title), '</title><style>', read_asset("atlas.css"),
    if (comparison) read_asset("comparison.css") else "", '</style></head><body>',
    loading, body, data_tag, payload,
    '</script><script>', runtime, '</script></body></html>\n')
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  con <- base::file(file, open = "wb")
  on.exit(close(con))
  writeBin(charToRaw(enc2utf8(html)), con)
  invisible(normalizePath(file, mustWork = TRUE))
}
