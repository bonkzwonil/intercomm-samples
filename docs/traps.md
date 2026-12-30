# Traps

* Changed fields belong in the dynamic work space, and `GET=` in `SYCTTBL` must be large enough for them.
* This COBOL knows no subscripts like `A (I - 1)`; compute them first.
* No empty `SEGMENT` at the end of a map: the copy book then contains a group without fields.
* **A full log stops all terminals.** Intercomm logs every message to `INTERLOG`. When that is full, it changes to `INTERLOC` and asks the
  operator (`INTFR080R`). When both are full (`INTFR081I`), everything waits for the answer; the terminals show `X WAIT`. About 900
  orders filled both. The log is only needed to restart messages after a crash, and our subsystems have
  `RESTART=NO`. So the job `RUN` (made by `src/AWKRUN.awk`) has `//INTERLOG DD DUMMY`, and nothing can fill up.

  If you need the log (not tried, from the manual): put `DSN=INT.INTERLOG,DISP=SHR` back, with the same `DCB` as `INTERLOC`, and
  allocate both files larger. At each `INTFR080R` copy the full file with a batch job, then reply `U` (use it again). `A` means abend.
* `LIMIT` is a reserved word in this COBOL.
* `COPY` below an `01` level does not work in this compiler. `COPRE` replaces lines with `$$COPY name` (`$$` in columns 7 and 8).
* `DD DYNLLIB` must be present, so that Intercomm resolves the calls of dynamically loaded programs.
* Assembler continuation: an `X` exactly in column 72, the next line starts in column 16.
* `INTMI301I ... SUBCODE X'C3C3' NOT RESOLVED` at start-up is normal on TK5, also without this application.
