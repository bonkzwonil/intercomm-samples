# Intercomm, CICS and IMS

The Intercomm column comes from the manuals and from this program. The CICS and IMS columns describe the classic
systems in general and were not tested here.

| | Intercomm | CICS | IMS (TM/DC) |
|---|---|---|---|
| Runs as | one job; optional satellite regions | one region; later several, linked by MRO | control region plus separate message regions (MPP) |
| Multitasking | own dispatcher inside one MVS task | own dispatcher, classically one MVS task | MVS schedules the message regions |
| User types | verb, 4 characters, plus separator | transaction ID, 1 to 4 characters | transaction code, up to 8 characters |
| Code to program | `BTVERB` → `SYCTTBL` | PCT → PPT (today: CSD definitions) | `TRANSACT` → `APPLCTN` → PSB |
| Input reaches the program | through a message queue, as a parameter | directly: a task starts, the program does `RECEIVE` | through a message queue: `GU` on the I/O PCB |
| Program calls | `CALL 'COBREENT' USING code, ...` | `EXEC CICS ...`, needs a translator | `CALL 'CBLTDLI' USING func, pcb, ...` |
| Variables | must be in the dynamic work space (Linkage Section) | Working-Storage, CICS makes a copy per task | Working-Storage, the region runs one message at a time |
| Screens | MMU: `MAPIN`, `MAPOUT`, `MAPEND` | BMS: `RECEIVE MAP`, `SEND MAP` | MFS: outside the program, which sees only message segments |
| Data | File Handler: `SELECT`, `GETV`, `RELEASE`; ddname in the JCL | `READ`, `STARTBR`, `READNEXT`; file in the FCT | DL/I databases through PCBs; no direct use of a plain KSDS |
| State between screens | user area in the SPA, Store/Fetch, dynamic data queues, `CONVERSE` | COMMAREA, temporary storage | scratchpad area (SPA) |
| Next screen to same program | the verb must be in the next message | `RETURN TRANSID(...)` | transaction code in the message, or a conversation |
| Undo after a failure | optional: File Recovery, Backout-on-the-Fly | dynamic transaction backout, for recoverable resources | built in, databases and messages together |

## What this means in practice

**Intercomm sits between the two.** Like IMS it is driven by message queues: the program gets a complete message, puts
its answer into a queue and ends. Like CICS it runs all applications in its own address space, with its own dispatcher.
That is fast and small, but a program that overwrites foreign storage can hurt everybody. IMS message regions are separate
address spaces and isolate better.

**Reentrancy is your job.** Up to four copies of `STKQRY` run at the same time and share one Working-Storage. Anything
that changes must be in the Linkage Section, in storage that Intercomm gets for every message. Nothing warns you if you
forget it, so test with two terminals at once.

**Calls are plain COBOL calls.** There is no translator as for CICS. The price is a control word per service:
four bytes that carry options in and return codes out, and that must be cleared before every call. There is no
`HANDLE CONDITION`; a program that does not look at the control word does not notice errors.

**Maps are close to BMS.** Both use Assembler macros that create a load module and a COBOL copy book. In Intercomm the map
then also goes into an on-line file. IMS programs know nothing about the 3270: MFS does all of it.

**Tables are Assembler source.** A new verb means: assemble two tables, link Intercomm again, restart. Early CICS and IMS
had the same procedure with their own macros; current CICS defines such things on-line.

**The file must be in the start-up JCL**, and before `DD PMISTOP`, where the File Handler stops looking. A missing file is
no start-up error. The program sees it at `SELECT` (code 9).

**The same program elsewhere.** In CICS it would be a `RECEIVE MAP`, a `STARTBR`/`READNEXT` loop, `SEND MAP` and
`RETURN TRANSID('STKQ')` with the position in the COMMAREA. In IMS the KSDS would first have to become a database (for
example HIDAM or HISAM); the program would be `GU` on the I/O PCB, a `GN` loop on the database PCB, and `ISRT` of the answer.
