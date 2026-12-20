# Import the untouched adult file and check types, unique IDs and code ranges (protocol s11).
source("R/00_setup.R")
raw <- read_raw(cfg("raw_adult")); v <- avars()
miss <- setdiff(v, names(raw))
if (length(miss)) stop("Not in raw file: ", paste(miss, collapse = ", "))
id <- raw[[v[["id"]]]]
stopifnot(!anyNA(id), !anyDuplicated(id))
inspect_raw(raw, v, v[["weight"]], file.path(OUT, "inspect_adult.txt"))
message("Read output/r/inspect_adult.txt and confirm labels, legal values and weights against config/mapping.csv")
