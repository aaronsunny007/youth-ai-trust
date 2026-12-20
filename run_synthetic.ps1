# Runs phases 3-5 (R/09-14) on INVENTED data in .\synthetic_run, a throwaway copy. Real data folders are never touched.
# Usage: .\run_synthetic.ps1
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot; $sb = Join-Path $root "synthetic_run"
if (Test-Path $sb) {
  if (-not (Test-Path (Join-Path $sb "SYNTHETIC_DATA_NOTICE.txt"))) { throw "$sb exists and is not a synthetic sandbox; not deleting it." }
  Remove-Item $sb -Recurse -Force
}
New-Item -ItemType Directory $sb | Out-Null
foreach ($d in "R", "config", "instruments") { Copy-Item (Join-Path $root $d) (Join-Path $sb $d) -Recurse }
Remove-Item (Join-Path $sb "instruments\claim_pool.csv") -ErrorAction SilentlyContinue
"All files in this folder are invented test data. Nothing here is a finding." | Set-Content (Join-Path $sb "SYNTHETIC_DATA_NOTICE.txt")
Set-Location $sb
function Step($label, $script) { Write-Host "`n=== $label"; & (Join-Path $root "run.ps1") $script; if ($LASTEXITCODE) { throw "$label failed" } }
New-Item -ItemType Directory data\task, data\interaction, data\delphi, output\r -Force | Out-Null
& (Join-Path $root "run.ps1") R\synthetic\make_synthetic.R pool
$env:POWER_DRYRUN = "yes";  Step "09 power simulation (placeholder inputs)" R\09_power_sim.R; Remove-Item Env:POWER_DRYRUN
$env:N_READERS = "200";     Step "10 randomise" R\10_randomise.R; Remove-Item Env:N_READERS
& (Join-Path $root "run.ps1") R\synthetic\make_synthetic.R data
foreach ($s in "11_task_analysis", "12_scale_validation", "13_interactions", "14_delphi") { Step $s "R\$s.R" }
Set-Location $root
