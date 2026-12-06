\name{set_comparison}
\alias{set_comparison}
\title{Compare Two Periods with a Shared Map Legend}
\description{Configure a standalone two-panel area map with linked selection,
pan and zoom, or return to the single-map viewer. Both panels use the same
variable, geographic extent, breaks, categories, colors and missing-value key.}
\usage{set_comparison(x, times = NULL, enabled = TRUE)}
\arguments{
\item{x}{An area atlas with at least two time periods and no network nodes.}
\item{times}{Exactly two distinct available periods, in left-to-right order.
NULL selects the earliest and latest available periods.}
\item{enabled}{TRUE enables comparison. FALSE removes the comparison setting.}
}
\details{
Pass the result to \code{\link{export_html}} to create a comparison viewer.
Readers can change either period, swap periods, change the variable, search
for an area, and select areas in either panel. Pan and zoom are linked. Choosing
the other panel's period swaps the two periods, keeping them distinct.
Click selects one area; Ctrl-click or Command-click toggles additional areas.
Search narrows its results, not the map or export selection. Clear selection
restores all areas in the table and CSV. Numeric details show right minus left;
categorical variables have no numeric difference.

The SVG and PNG downloads contain both panels, period labels, one shared
legend, selected-area details when applicable, and source captions. The
heading dialog follows \code{\link{set_export_options}}. Comparison data CSV
contains one row per selected area and displayed period, with panel, time,
variable, raw value, status, notes, units, notice and sources. Missing values
are blank, never zero. All data JSON contains every embedded period.

The comparison viewer supports area variables, numeric or categorical. It
does not show network layers, playback, history charts, illustrated backgrounds
or geographic insets. Export warns if an enabled inset is omitted. Maps stack
on narrow screens; downloaded figures remain side by side. The selected-area
summary is below the maps; it is not a floating selection card.

Palette, number-format, style and export-heading settings apply. Legend type,
title, labels, columns, missing label, note and visibility apply. Above places
the shared legend above the maps; below and sidebar place it below. Shared
category keys omit counts because counts differ by period. Control visibility
for variable, search, selection, downloads, zoom and reset applies; other
single-view control settings are not used. Period selectors remain available.

\code{\link{as_ggplot}} defaults to these two periods when comparison is
enabled. An explicit scalar time still creates one snapshot. Alternatively,
pass two periods directly to as_ggplot without enabling the browser comparison.
Static output requires retained sf geometry. Neither comparison changes the
underlying data or automatically computes population-weighted statistics.
Optional \code{\link{set_population_bars}} adds population-share bars from an
explicit population table and denominators. Their colors follow the map legend.
}
\value{An offline_atlas object.}
\seealso{\code{\link{as_ggplot}}, \code{\link{export_html}}, \code{\link{set_legend}},
\code{\link{set_population_bars}}}
\examples{
world <- sf::st_read(example_file("world_sf.geojson"), quiet = TRUE)
small <- world[!is.na(match(world$id, c("FRA", "DEU"))), ]
first <- small; first$year <- 2000; first$value <- c(65, 70)
last <- small; last$year <- 2020; last$value <- c(75, 80)
x <- atlas("Two periods", units = "years") |>
  add_areas(rbind(first, last), values = "value", time = "year",
    breaks = list(c(60, 70, 80))) |>
  set_view() |>
  set_comparison(c(2000, 2020))
p <- as_ggplot(x)
}
