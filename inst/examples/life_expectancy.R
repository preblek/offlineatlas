# Generated from the worked vignette by pkgdown/sync-tutorial-scripts.R.
# Run in a folder you own. Exports replace previous files with the same names.
# All inputs are bundled with offlineatlas; no data download is needed.

## ----read-life-expectancy-----------------------------------------------------
library(offlineatlas)
stopifnot(packageVersion("offlineatlas") >= "0.0.15")

snapshot <- jsonlite::fromJSON(example_file("worldbank_life_expectancy.json"))
observations <- snapshot$observations
world_totals <- snapshot$world_aggregate

head(observations)
snapshot$periods
world_totals

# Each country or economy has one row per period.
stopifnot(!anyDuplicated(observations[c("id", "year")]))


## ----read-world-boundaries----------------------------------------------------
world <- sf::st_read(example_file("world_sf.geojson"), quiet = TRUE)

# The two sources use different codes for Kosovo. Make that match explicit.
world$source_id <- ifelse(world$id == "KOS", "XKX", world$id)

# Use the data source's names where a corresponding record is available.
country_names <- setNames(observations$label, observations$id)
matched_names <- unname(country_names[world$source_id])
world$label[!is.na(matched_names)] <- matched_names[!is.na(matched_names)]

# Inspect both directions of the join before drawing the map.
setdiff(world$source_id, observations$id)
setdiff(observations$id, world$source_id)


## ----join-life-expectancy-----------------------------------------------------
map_data <- do.call(rbind, lapply(snapshot$periods, function(year) {
  frame <- world
  period_data <- observations[observations$year == year, ]
  joined <- match(frame$source_id, period_data$id)

  frame$year <- year
  frame$matched <- !is.na(joined)
  frame$life_expectancy <- period_data$life_expectancy[joined]
  frame$notes <- ifelse(
    !frame$matched, "No matching World Bank economy.",
    ifelse(is.na(frame$life_expectancy), "No reported value for this period.", "")
  )
  frame
}))

# Greenland uses its own records, not Denmark's.
observations[observations$id == "GRL", c("id", "year", "life_expectancy")]

# Count available observations on the map in each period.
with(sf::st_drop_geometry(map_data),
     tapply(!is.na(life_expectancy), year, sum))


## ----create-life-map----------------------------------------------------------
breaks <- c(50, 60, 70, 80)
colors <- c("#D86459", "#E7AA50", "#C7C568", "#7CAF71", "#338B80")
band_labels <- c("Under 50", "50 to under 60", "60 to under 70",
                 "70 to under 80", "80 and over")

life <- atlas(
  "Life expectancy at birth across countries",
  description = "Compare periods using one fixed color scale.",
  units = "years",
  entity_name = "country or area",
  entity_names = "countries and areas",
  notice = paste(
    "Period life expectancy at birth, not observed age at death.",
    "Present-day boundaries are held fixed. Missing values are not imputed."
  ),
  sources = c(
    "World Bank WDI, SP.DYN.LE00.IN and SP.POP.TOTL (CC BY 4.0); Natural Earth boundaries (public domain).",
    paste("World Bank snapshot retrieved", snapshot$retrieved,
          "; API updated", snapshot$lastupdated),
    "https://data.worldbank.org/indicator/SP.DYN.LE00.IN",
    "https://data.worldbank.org/indicator/SP.POP.TOTL"
  )
) |>
  add_areas(
    map_data, id = "id", label = "label", matched = "matched",
    values = "life_expectancy", labels = "Life expectancy at birth",
    time = "year", notes = "notes",
    breaks = list(breaks), colors = list(colors)
  ) |>
  set_number_format(digits = 1) |>
  set_palette(missing_color = "#DEDEDA", border_color = "#FFFFFF",
              border_width = 0.5) |>
  set_legend(
    title = "Life expectancy at birth (years)", columns = 3,
    labels = list(life_expectancy = band_labels),
    missing_label = "No data / not classified"
  )

# Keep exports together. Use a folder you own if you want to retain them.
output_dir <- "."
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# First export the ordinary single-map viewer with a timeline.
export_html(life, file.path(output_dir, "life-expectancy-timeline.html"),
            compress = TRUE, overwrite = TRUE)


## ----compare-life-years-------------------------------------------------------
comparison <- set_comparison(life, times = c(1960, 2024))

export_html(comparison,
            file.path(output_dir, "life-expectancy-comparison.html"),
            compress = TRUE, overwrite = TRUE)


## ----static-comparison--------------------------------------------------------
figure <- as_ggplot(life, time = c(1960, 2024)) +
  ggplot2::labs(
    title = "Life expectancy at birth, 1960 and 2024",
    subtitle = "Identical color intervals in both maps; values in years",
    caption = paste(
      "World Bank WDI (CC BY 4.0), retrieved 6 December 2026.",
      "Natural Earth present-day boundaries (public domain). Missing data shown in gray.",
      sep = "\n"
    )
  )

figure

dir.create(file.path(output_dir, "static"), showWarnings = FALSE)
ggplot2::ggsave(file.path(output_dir, "static/life-expectancy-comparison.pdf"),
                figure, width = 13, height = 4.8, bg = "white")
ggplot2::ggsave(file.path(output_dir, "static/life-expectancy-comparison.png"),
                figure, width = 13, height = 4.8, dpi = 150, bg = "white")


## ----population-bars----------------------------------------------------------
comparison <- set_population_bars(
  comparison,
  data = observations, id = "id", time = "year",
  variable = "life_expectancy", value = "life_expectancy",
  population = "population", totals = world_totals, total = "population",
  title = "Share of the world's people, by country life expectancy",
  denominator_label = "World population",
  source = "World Bank WDI, SP.POP.TOTL and SP.DYN.LE00.IN, retrieved 6 December 2026 (CC BY 4.0)."
)

# Replace the earlier comparison export with this version, which adds bars.
export_html(comparison,
            file.path(output_dir, "life-expectancy-comparison.html"),
            compress = TRUE, overwrite = TRUE)

# Inspect the calculations before plotting them.
shares <- population_shares(comparison, times = c(1960, 2024))
shares[c("time", "label", "population", "share", "denominator")]
stopifnot(all(abs(tapply(shares$share, shares$time, sum) - 1) < 1e-10))


## ----static-population-bars---------------------------------------------------
keys <- unique(shares$key)
shares$key <- factor(shares$key, levels = keys)
shares$time <- factor(shares$time, levels = c("1960", "2024"))
shares$percentage <- ifelse(shares$share >= 0.05,
                            sprintf("%.1f%%", 100 * shares$share), "")
palette <- setNames(shares$color[match(keys, shares$key)], keys)
labels <- setNames(shares$label[match(keys, shares$key)], keys)

population_figure <- ggplot2::ggplot(
  shares, ggplot2::aes(x = share, y = "Population", fill = key)
) +
  ggplot2::geom_col(width = 0.65,
    position = ggplot2::position_stack(reverse = TRUE)) +
  ggplot2::geom_text(ggplot2::aes(label = percentage), size = 3.5,
    position = ggplot2::position_stack(vjust = 0.5, reverse = TRUE)) +
  ggplot2::facet_wrap(~time, nrow = 1) +
  ggplot2::scale_fill_manual(values = palette, breaks = keys, labels = labels,
                            drop = FALSE, name = "Life expectancy at birth (years)") +
  ggplot2::scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
  ggplot2::guides(fill = ggplot2::guide_legend(ncol = 3, byrow = TRUE,
                                             title.position = "top")) +
  ggplot2::labs(
    title = "Share of the world's people, by country life expectancy",
    subtitle = "All ages; denominator is the World Bank world population total for each year",
    caption = paste(
      "World Bank WDI, SP.DYN.LE00.IN and SP.POP.TOTL (CC BY 4.0), retrieved 6 December 2026.",
      "Gray includes unclassified values and population not allocated to the supplied country records.",
      "Natural Earth present-day boundaries (public domain); small economies may lack a map polygon.",
      sep = "\n"
    )
  ) +
  ggplot2::theme_void(base_size = 10) +
  ggplot2::theme(
    legend.position = "bottom", legend.text = ggplot2::element_text(size = 8),
    legend.title = ggplot2::element_text(size = 9),
    legend.key.size = grid::unit(3.2, "mm"),
    strip.text = ggplot2::element_blank(), panel.spacing = grid::unit(5, "mm"),
    plot.title = ggplot2::element_text(size = 12, face = "bold"),
    plot.subtitle = ggplot2::element_text(size = 9),
    plot.caption = ggplot2::element_text(size = 8, hjust = 0),
    plot.margin = ggplot2::margin(5, 10, 10, 10)
  )

# Place the map and the bars in one figure using grid, which ships with R.
# Show the single shared legend below the bars, rather than repeating it.
map_grob <- ggplot2::ggplotGrob(
  figure + ggplot2::labs(caption = NULL) +
    ggplot2::theme(legend.position = "none")
)
bar_grob <- ggplot2::ggplotGrob(population_figure)
stopifnot(length(map_grob$widths) == length(bar_grob$widths))
map_grob$widths <- bar_grob$widths <-
  grid::unit.pmax(map_grob$widths, bar_grob$widths)
combined <- grid::grobTree(
  grid::grobTree(map_grob, name = "maps",
                 vp = grid::viewport(layout.pos.row = 1)),
  grid::grobTree(bar_grob, name = "bars",
                 vp = grid::viewport(layout.pos.row = 2)),
  vp = grid::viewport(layout = grid::grid.layout(
    nrow = 2, ncol = 1, heights = grid::unit(c(3.8, 2), "null")
  )))


## ----show-combined, fig.height=6.3--------------------------------------------
grid::grid.newpage()
grid::grid.draw(combined)

ggplot2::ggsave(file.path(output_dir, "static/life-expectancy-population.pdf"),
                combined, width = 13, height = 6.3, bg = "white")
ggplot2::ggsave(file.path(output_dir, "static/life-expectancy-population.png"),
                combined, width = 13, height = 6.3, dpi = 150, bg = "white")

