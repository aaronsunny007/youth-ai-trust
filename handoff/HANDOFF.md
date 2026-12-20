# Stata run: instructions for whoever has Stata

You are being asked to run seven Stata do-files once and send back one small folder of results. It takes about ten minutes. You do not need to understand the project.

## What this is

A UK survey analysis (Ofcom's 2025 media literacy trackers) that was first run in R. This folder repeats the same steps in Stata, from the same public Ofcom files, so the two can be compared. The protocol requires the second, independent run.

## You need

- Stata 16 or later (BE, SE, IC or MP all work; the files have 566 and 814 variables).
- This folder, unzipped anywhere. The two Ofcom data files are already in `data\raw` (public Ofcom downloads, source data (c) Ofcom).

## Steps

1. Open Stata.
2. Set the working directory to this unzipped folder, the one that contains `stata`, `config` and `data`:
   ```
   cd "C:\path\to\stata-handoff"
   ```
3. Run:
   ```
   do stata/master.do
   ```
   It prints each step and writes a log to `output\stata\master.log`. It should end with "Stata run complete".
4. Zip the **`output\stata`** folder and send it back. It holds only summary numbers (`res_*.csv`), a variable listing and the log.

**Do not send** `data\derived`: it holds person-level records.

## If something fails

Send the last 30 lines of `output\stata\master.log` (or a screenshot of the red error). Do not edit the do-files. A first run of code like this often hits a small syntax problem, and the error text is what the project owner needs.

## Time and licence

Nothing here changes or removes anything on your computer except creating `output` and `data\derived` inside this folder.
