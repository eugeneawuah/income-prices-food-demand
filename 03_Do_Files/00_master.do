* INCOME, PRICES AND FOOD DEMAND: REPLICATION ENTRY POINT
* First cd to the repository root in Stata.
* Default: frozen cleaned source files. Optional: raw source workbooks.
* Examples:
* do "03_Do_Files/00_master.do"
* do "03_Do_Files/00_master.do" raw
args input_mode
if "`input_mode'" == "" local input_mode "clean"
if !inlist("`input_mode'", "clean", "raw") {
    display as error "Input mode must be clean or raw."
    exit 198
}
capture confirm file "03_Do_Files/01_main_replication.do"
if _rc {
    display as error "Set the working directory to the repository root first."
    exit 601
}
do "03_Do_Files/01_main_replication.do" "`input_mode'"
do "03_Do_Files/02_supplementary_replication.do"
display "Replication complete. Inspect Replication_Output/ and compare to the archived tables."
