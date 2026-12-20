# Builds handoff\stata-handoff.zip: everything someone with Stata needs to run the Phase 1 do-files, and nothing from the R side
# (the protocol, p12, keeps the two languages independent). Re-run it whenever a stata\*.do file or config\mapping.csv changes.
$h = "handoff\stata-handoff"
Remove-Item $h, "handoff\stata-handoff.zip" -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory "$h\stata", "$h\config", "$h\data\raw" -Force | Out-Null
foreach ($f in "master", "00_setup", "01_import_cohort", "02_survey_estimates", "03_regression", "04_paired", "05_youth") { Copy-Item "stata\$f.do" "$h\stata\" }
Copy-Item config\mapping.csv "$h\config\"
Copy-Item data\raw\adult_2025.sav, data\raw\youth_2025_26.sav "$h\data\raw\"
Copy-Item handoff\HANDOFF.md "$h\README.md"
tar -a -c -f handoff\stata-handoff.zip -C $h .   # tar, not Compress-Archive: forward slashes in the zip, so it opens on Mac and Linux too
Remove-Item $h -Recurse -Force
Get-Item handoff\stata-handoff.zip | Select-Object Name, @{n = "MB"; e = { [math]::Round($_.Length / 1MB, 1) }}
