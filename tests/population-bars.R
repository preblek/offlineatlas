library(offlineatlas)
fails <- function(expr) stopifnot(inherits(tryCatch(force(expr), error = identity), "error"))
world <- sf::st_read(example_file("world_sf.geojson"), quiet = TRUE)
world <- world[world$id %in% c("FRA", "DEU", "BEL"), ]
a <- world; a$year <- 2000; a$value <- c(-2,0,15); a$category <- c("A","B","A")
b <- world; b$year <- 2020; b$value <- c(5,NA,15); b$category <- c("B",NA,"A")
x <- atlas("Shares") |> add_areas(rbind(a,b), values=c("value","category"),time="year",
  breaks=list(c(0,10),NULL),categories=list(NULL,c("A","B")),
  colors=list(c("#440154","#21908C","#FDE725"),c("#5E3C99","#E66101"))) |>
  set_comparison()
people <- sf::st_drop_geometry(rbind(a,b))[c("id","year","value","category")]
people$population <- c(100,200,300,120,220,NA)
totals <- data.frame(year=c(2000,2020),population=c(650,400))
configured <- set_population_bars(x,people,totals=totals)
s <- population_shares(configured)
stopifnot(is.null(x$population_bars), all(abs(tapply(s$share,s$time,sum)-1)<1e-12),
  identical(s$population[s$time=="2000"],c(100,200,300,50)),
  identical(s$population[s$time=="2020"],c(0,120,0,280)),
  all(s$missing_population_records[s$time=="2020"]==1),
  all(s$unallocated_population[s$time=="2020"]==60),
  anyNA(configured$population_bars$data$population),
  identical(set_population_bars(configured),x))
z <- configured |> set_palette(variable="value",zero_color="#EEEEEE")
zs <- population_shares(z,2000)
stopifnot(zs$population[zs$key=="zero"]==200, zs$population[zs$key=="class_2"]==0,
  zs$color[zs$key=="zero"]=="#EEEEEE")
recolored <- set_palette(configured,variable="value",colors=c("#111111","#555555","#999999"))
stopifnot(population_shares(recolored)$color[1]=="#111111")
cat <- set_population_bars(x,people,value="category",variable="category",totals=totals)
cs <- population_shares(cat,2000)
stopifnot(identical(cs$population,c(400,200,50)))
extra <- people[1,,drop=FALSE]; extra$id <- "NOT_ON_MAP"; extra$population <- 10
extras <- set_population_bars(x,rbind(people,extra),totals=totals)
stopifnot(population_shares(extras,2000)$population[1]==110)
fails(set_population_bars(x,rbind(people,people[1,]),totals=totals))
bad <- people; bad$population[1] <- -1
fails(set_population_bars(x,bad,totals=totals))
bad <- totals; bad$population[1] <- 599
fails(set_population_bars(x,people,totals=bad))
bad <- totals; bad$population[1] <- NA
fails(set_population_bars(x,people,totals=bad))
fails(set_population_bars(x,people,totals=totals[1,,drop=FALSE]))
fails(set_population_bars(x,people,variable="nonexistent",totals=totals))
fails(population_shares(x))
fails(population_shares(configured,c(2000,2000)))
fails(population_shares(configured,1900))

# Snapshot integrity and real missing-map coverage, including Greenland's own IDs.
snapshot <- jsonlite::fromJSON(example_file("worldbank_life_expectancy.json"))
d <- snapshot$observations
stopifnot(nrow(d)==1085,!anyDuplicated(d[c("id","year")] ),
  identical(d$life_expectancy[d$id=="GRL" & d$year==1960],58.552243902439),
  identical(d$life_expectancy[d$id=="GRL" & d$year==2024],70.2734146341463))
