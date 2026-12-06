\name{set_population_bars}
\alias{set_population_bars}
\title{Add Population-Share Bars to a Comparison}
\description{Supply a population table and explicit totals for bars that use
the same intervals, categories and colors as one area variable.}
\usage{
set_population_bars(x, data = NULL, id = "id", time = "year",
  population = "population", variable = NULL, value = variable,
  totals = NULL, total = population, title = "Population by mapped value",
  denominator_label = "Total population", source = "")
}
\arguments{
\item{x}{An area time-series atlas with at least two periods and no network nodes.}
\item{data}{A data frame with one row per nonoverlapping population and period.
NULL removes the population-bar configuration.}
\item{id}{Column identifying each population, such as a country code.}
\item{time}{Period column name, used in both data and totals.}
\item{population}{Population column in data. Finite nonnegative numbers or NA.}
\item{variable}{Area variable's source column. NULL selects the first variable.}
\item{value}{Column in data containing the mapped value. Defaults to variable.}
\item{totals}{Data frame with one explicit denominator per atlas period.}
\item{total}{Population-denominator column in totals. Finite positive numbers.}
\item{title}{Heading for the bars.}
\item{denominator_label}{Label for the population denominator.}
\item{source}{Source attribution for the population calculation.}
}
\details{
Enable the comparison viewer with \code{\link{set_comparison}} and export with
\code{\link{export_html}}. Each bar shows population shares for its panel's
period. Selection and zoom never change the population denominator. Only one
population-bar variable is configured at a time. Bars are hidden when another
variable is selected. Single-map exports omit the bars with a warning.

Use the full population table, not only the rows that have polygons. IDs need
not match the geometry, allowing small economies to contribute even if they
cannot be drawn. The author must supply the same indicator definitions and
values used in the map and avoid overlapping populations or aggregate rows.
The function does not infer population weights or verify cross-source joins.

The total must cover all reported populations. Any residual between the total
and their sum is unclassified. It joins known population with missing mapped
values in the missing-data segment. A missing population estimate is not
replaced with zero in the stored data; it contributes no quantified population
to a category and is reported in the coverage count. The explicit total keeps
unallocated population in the denominator. Totals below reported sums are rejected.

Population values and mapped values are retained, and shares are recalculated
from the current palette and categories on export. This keeps recoloring and
separate zero colors consistent. Use a missing-label description suitable for
both maps and bars, such as \dQuote{No data / not classified}.

Browser SVG and PNG comparisons include the bars. Population shares CSV
contains all categories for both displayed periods, independent of selection.
All data JSON retains population inputs, totals and calculated shares.
\code{\link{population_shares}} returns these calculations for use in R.
\code{\link{as_ggplot}} still returns maps only; the life expectancy vignette
shows how to compose maps and population bars with one shared legend using
ggplot2 and grid, without additional packages.
}
\value{An offline_atlas object with the population-bar configuration.}
\seealso{\code{\link{population_shares}}, \code{\link{set_comparison}},
\code{vignette("compare-periods", package = "offlineatlas")}}
\examples{
world <- sf::st_read(example_file("world_sf.geojson"), quiet = TRUE)
small <- world[!is.na(match(world$id, c("FRA", "DEU"))), ]
first <- small; first$year <- 2000; first$value <- c(60, 70)
last <- small; last$year <- 2020; last$value <- c(75, NA)
areas <- rbind(first, last)
x <- atlas("Population shares") |>
  add_areas(areas, values = "value", time = "year",
    breaks = list(c(60, 70, 80))) |>
  set_comparison(c(2000, 2020))
people <- sf::st_drop_geometry(areas)[c("id", "year", "value")]
people$population <- c(100, 200, 120, 220)
totals <- data.frame(year = c(2000, 2020), population = c(310, 350))
x <- set_population_bars(x, people, totals = totals, variable = "value",
  source = "Fictional teaching populations")
population_shares(x)
}
