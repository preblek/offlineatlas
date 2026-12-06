\name{population_shares}
\alias{population_shares}
\title{Inspect Population Shares for Map Categories}
\description{Calculate population shares using the current variable's fixed
breaks, categories, zero rule and palette, with explicit population denominators.}
\usage{population_shares(x, times = NULL)}
\arguments{
\item{x}{An atlas configured with \code{\link{set_population_bars}}.}
\item{times}{Distinct available periods, in the requested order. NULL includes
every atlas period, independently of the displayed comparison pair.}
}
\value{A data frame with time, variable, key, label, color, population, share,
denominator, unallocated_population, missing_population_records and source.
share is a proportion from zero to one, not a percentage. Zero-population
categories remain present to preserve consistent legends. unallocated_population
and missing_population_records are period-level coverage measures repeated
on each category row; do not sum these repeated columns across categories.}
\details{
Class intervals include their lower boundary. An exact zero gets its own
category only when a separate zero color is configured. Missing mapped values
and population not allocated to supplied records use the missing-data category.
Shares sum to one within each period. Records with unknown population are
counted but are not assigned an estimated population. The function never
reconstructs a global life table or a population-weighted mean.

Use the returned labels and colors together when drawing a bar with ggplot2.
This preserves the map's legend. The life expectancy vignette gives a complete
example of placing those bars beneath a two-panel map.
}
\seealso{\code{\link{set_population_bars}}, \code{\link{set_comparison}}}
