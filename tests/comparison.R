library(offlineatlas)
fails <- function(expr) stopifnot(inherits(tryCatch(force(expr), error = identity), "error"))
world <- sf::st_read(example_file("world_sf.geojson"), quiet = TRUE)
world <- world[world$id %in% c("FRA", "DEU", "BEL"), ]
a <- world; a$period <- "2000"; a$value <- c(-2, 0, 15); a$category <- c("A", "B", "A")
b <- world; b$period <- "2020"; b$value <- c(5, NA, 15); b$category <- c("B", NA, "A")
x <- atlas("Comparison", units = "USD", sources = "Test source") |>
  add_areas(rbind(a,b), values = c("value", "category"), time = "period",
    breaks = list(c(0,10), NULL), categories = list(NULL, c("A", "B")),
    colors = list(c("#440154", "#21908C", "#FDE725"), c("#5E3C99", "#E66101"))) |>
  set_view()
original <- x
compare <- set_comparison(x, c(2020,2000))
stopifnot(identical(x, original), identical(unlist(compare$comparison$times), c("2020","2000")),
  identical(set_comparison(compare, enabled = FALSE), original))
fails(set_comparison(x,c(2000,2000)))
fails(set_comparison(x,c(2000,2010)))
fails(set_comparison(x,2000))
fails(set_comparison(x,enabled=NA))
fails(set_comparison(atlas()))
fails(as_ggplot(x,time=c(2000,2020,2000)))
fails(as_ggplot(x,time=c(2000,2010)))
fails(as_ggplot(x,time=c(2000,2020),layers="anything"))
fails(as_ggplot(x,time=c(2000,2020),layout="circle"))
both <- as_ggplot(compare)
stopifnot(inherits(both,"ggplot"), nrow(both$data)==6,
  identical(levels(both$data$comparison_period), c("2020","2000")),
  identical(both$data$value, c(b$value,a$value)),
  length(both$scales$scales)==1,
  nrow(ggplot2::ggplot_build(both)$layout$layout)==2)
single <- as_ggplot(compare,time=2000)
stopifnot(nrow(single$data)==3)
for (times in list(c(2000,2020),c(2020,2000))) {
  categorical <- as_ggplot(x,variable="category",time=times)
  stopifnot("missing" %in% categorical$scales$scales[[1]]$limits,
    !any(grepl("\\([0-9]+\\)",categorical$scales$scales[[1]]$labels)),
    nrow(ggplot2::ggplot_build(categorical)$layout$layout)==2)
}
styled <- set_palette(x,variable="value",zero_color="#EEEEEE") |>
  set_number_format(style="currency",currency="USD",digits=2) |>
  set_legend(type="bar")
stopifnot(nrow(ggplot2::ggplot_build(as_ggplot(styled,time=c(2000,2020)))$layout$layout)==2)
network <- atlas() |> add_nodes(data.frame(id=c("a","b"),x=c(1,2),y=c(1,2)),
  id="id",longitude="x",latitude="y")
fails(set_comparison(network))
path <- tempfile(fileext=".html")
export_html(compare,path,compress=TRUE)
html <- paste(readLines(path,warn=FALSE),collapse="\n")
stopifnot(grepl('id="left-map"',html,fixed=TRUE),grepl('id="right-map"',html,fixed=TRUE),
  grepl('data-encoding="gzip"',html,fixed=TRUE))
unlink(path)
