# Stata replication scripts

Run from the repository root using Stata (Stata 18 recommended). The do-files use official Stata commands plus the user-written `estout` package (`esttab`); the scripts install it from SSC if missing. An active Stata license and, if installing the package, an internet connection are required.

1. `00_master.do` calls the two analysis files in order. By default it starts from the three frozen cleaned components. Use **raw** mode only with all three original Excel workbooks locally available.
2. `01_main_replication.do` contains the original master analysis, with portable locations, a cleaned-data entry route, sample verification, and the final table-formatting block observed in the successful log.
3. `02_supplementary_replication.do` contains the commands recovered from the author's successful supplementary Stata log. The standalone original do-file was absent; its initialization was reconstructed using portable locations. The econometric commands are the original logged commands.

Both stages write generated output to `Replication_Output/` (ignored by Git). They do not overwrite the frozen source files, figures, tables or paper. Successful original logs are in [08_Logs](../08_Logs/).

The revised portable scripts were statically inspected, but were not executed in Stata during package preparation. The archived estimates and tables are unchanged; no additional regressions were run.
