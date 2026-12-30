# System commands

`STKQ`, `CHAT` and `EXCH` are our verbs. Intercomm brings 42 more, comparable to `CEMT`, `CESN` and friends in CICS. They have no common
prefix, so check `INT.SYMREL(BTVRBTB)` before you name your own verb. All examples here were run on this system.

| Type | Effect |
|---|---|
| `SNBK,HELLO` | echo, tests the terminal |
| `SWCH,(LU0C1)HELLO` | sends text to another terminal, up to five in the parentheses |
| `VTST,CONN` | connected terminals |
| `TALY,SU` | storage and threads |
| `TALY,BE(N,Q)` | messages of subsystem NQ: processed, waiting, cancelled |
| `FHST,STOCKS,` | reads and writes of our file |
| `FILE,STOCKS,LOCK` and `UNLOCK` | takes the file away from the programs and gives it back; `STKQRY` then reports code 9 |
| `LOCK,TPULU0C1,STKQ,` | ties the terminal to our verb: every input goes to the stock search, no verb needed |
| `UNLK,TPULU0C1,` | unties it |
| `MMUC,DELT,(STKMAP,STKSCR)` | drops the map from storage, the next use reads the new one |
| `LOAD,NAME,STKQRY` + FIELD MARK | loads the new version of the program |

`FHST` shows what the full scan costs:

```
  FILE NAME   SELECT       GET       PUT      READ     WRITE     TOTAL     AVERAGE
  STOCKS          81     42039         0         0         0     42039      519.00
```

`FILE ... CLOSE`, `DEALL` and `ALLOC` (from the manual, not tried) release a file for a batch job and take it back.

## The comma at the end

The manual ends every command with an end-of-transmission character. Our terminals do not send one. Some routines are
content with a separator instead, hence `STKQ,`, some need neither, and `LOAD` insists on the character.
The 3270 key FIELD MARK produces a suitable one: `STKQ` + FIELD MARK works as well as `STKQ,`.

Commands can also be entered on the MVS console as a reply to `INTVT034R`, for example `/R 00,LOAD,NAME,STKQRY`.
There the end is recognized.

## Change program or map without a restart

Example `CHTHUB`:

1. Edit the member `CHTHUB` of `INT.SYMSTK`.
2. Compile only this program: copy the job card and the two steps `COPRE3` and `CHTHUB` from `INT.SYMSTK(INSTALL)` into a job of your own and
   submit it. It replaces the program in `INT.MODSTK`.
3. Activate it on the console: `/R nn,LOAD,NAME,CHTHUB`, as the reply to `INTVT034R`.

For a map with new texts, copy it to `INT.SYMMDF` and run its `...LOAD` step and `LOADMAPS`, all as in `INSTALL`. Then enter `MMUC,DELT,(STKMAP,STKSCR)`,
for the chat `MMUC,DELT,(CHTMAP,CHTTOP)` and so on for each map. If fields change, the program must be compiled again too, because the copy book changes.

This is the counterpart of `CEMT SET PROGRAM(...) NEWCOPY`. Until the command is entered, the old version stays in use.
New verbs and subsystems still need `INSTALL` and a restart.

## Users and security

`LOGON APPLID=INTERCOM` connects a terminal, it does not identify a person. Two features do, neither is active here:

* **Basic Security**: `SIGN,ON,number`. The operator number must be listed for this terminal. There is no password.
* **Extended Security System**: `SECU,SIGNON,user,password`, with rights for terminals, transactions, subsystems and files.
  This is the counterpart of `CESN`.

A verb with `SECUR=YES` works only on the control terminal. The macro forces this for `NRCD` and `IMCD`, which close Intercomm down.
It does **not** do so for `ABND`, which ends Intercomm with an abend, so do not try that one for fun.
