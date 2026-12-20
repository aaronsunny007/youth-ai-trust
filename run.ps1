# Run any project script with the R this machine has (Rscript is not on PATH after the winget install).
# Usage, from the project root:  .\run.ps1 R\env_check.R     .\run.ps1 R\master.R
$r = (Get-Command Rscript -ErrorAction SilentlyContinue).Source
if (-not $r) { $r = (Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" -ErrorAction SilentlyContinue | Sort-Object FullName | Select-Object -Last 1).FullName }
if (-not $r) { Write-Error "R not found. Install it with: winget install RProject.R"; exit 1 }
& $r @args
exit $LASTEXITCODE
