# After Stata is installed and licensed (you enter the licence in Stata's own setup): runs the Stata side,
# then the full acceptance check and the R-vs-Stata comparison. Usage from the project root:  .\run_stata.ps1
$s = Get-Command StataMP-64, StataSE-64, StataBE-64, stata -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
if (-not $s) { $s = Get-ChildItem "C:\Program Files\Stata*\Stata*-64.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName }
if (-not $s) { Write-Error "Stata not found. Install and license it first (see docs/research_log.md)."; exit 1 }
& $s /e do stata\master.do          # /e = batch mode; log is written to master.log in this folder
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
.\run.ps1 R\07_acceptance.R         # without --r-only: needs both languages
.\run.ps1 R\08_compare_runs.R       # R vs Stata exports, tolerance 0.00001
