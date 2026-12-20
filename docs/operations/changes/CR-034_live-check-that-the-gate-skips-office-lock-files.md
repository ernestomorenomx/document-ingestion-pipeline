# CR-034: live check that the gate skips Office lock files

- Date: 2026-12-19 (run at 18:13 local time, 2026-12-20 01:13 UTC)
- Findings addressed: BV-F-001 (closed as RESOLVED)
- Approved by: owner, typed approval phrase at the script prompt
- Backup taken: none needed. The check adds one synthetic file to the input folder and removes it; it writes nothing to the database. Before starting, the script requires that the input folder holds no visible file; hidden files are ignored by the gate and by the script.
- Change: no change to the system. A script placed an empty-content synthetic file whose name starts with `~$` and ends in `.docx` into the input folder of the active ingestion workflow, waited for three scheduled executions of that workflow, compared the counts of the document table and of the processing queue before and after, checked that the file was untouched and that no processing marker appeared, then removed the file. The gate that does this filtering was deployed in CR-003.
- Rollback: not applicable; the script removes its own file on exit, even when interrupted.
- Verification: observed in pasted output: `RESULT gate=OK executions_ok=3 errors=0 docs=30->30 queue=6->6 file_untouched=yes marker=no`, then "archivo de prueba borrado" (test file removed). The gate rule for names starting with `~$` is also covered by the offline gate tests, 19 scenarios, run on a throwaway copy of the repository with all passing. The earlier evidence of CR-003 (a lock-style file left for four scheduled runs, all successful) agrees with this result.
- Residual risk: the check shows that the execution succeeds and nothing is created, not the reason for the rejection of the file; the reason code is known only from the offline tests. The script that ran the check is not committed to the repository. Other temporary file shapes (for example names that Word or LibreOffice create with other prefixes) are covered only by the extension allow-list, not by a name rule.
