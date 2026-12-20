# Second R implementation, independent of R/00-06. Run from the project root:  .\run.ps1 R\alt\alt_master.R
for (s in c("alt_adult", "alt_youth")) source(file.path("R/alt", paste0(s, ".R")))
