# Install the samples on your own TK5

Everything happens in TSO, the installation needs no Python and no copy of your system. Compiling takes less than a minute.

## Before you start

* You need TK5 with its disk INT001 and Intercomm 9.0. Both are in the normal distribution. It was tested with TK5 Update 6.
* Use a user who may write `INT.*`, for example `HERC01` or `HERC02`.
* **Make a backup** of the directory `dasd` while TK5 is down. Not only of the disk INT001: the catalog is on another disk.
* Intercomm must be down. On the Hercules console, `/D A,L` must not show it.

Changes:

| | |
|---|---|
| new | `INT.SYMSTK` (sources and jobs), `INT.MODSTK` (programs and our own copy of the Intercomm module), `INT.STOCKS` (VSAM file) |
| added | three maps, `STKMAP`, `CHTMAP`, `EXCMAP`, in `INT.SYMMDF`, `INT.MODMDF` and `INT.INTSTOR2` |
| not changed | the Intercomm of TK5. Its procedure `ICOMEXEC` still starts it, without the samples |

Two members are made from those of your TK5 during the installation: the network table `VTTK4` without alternate terminals, and the start job
`RUN` from the procedure `ICOMEXEC`. The program `mawk`, which is part of TK5, does that.

## Way 1: the .xmi file and TSO

1. Upload [`dist/intercomm-samples.xmi`](dist/intercomm-samples.xmi) in **binary** to the data set `INTSAMP.XMIT` with fixed records of 80. At `READY`
   (in ISPF choose `X` first) start the file transfer of your 3270 emulator: *send*, *TSO*, *binary*, record format *fixed*, length 80.
   The command behind it is

       IND$FILE PUT INTSAMP.XMIT RECFM(F) LRECL(80) BLKSIZE(3120) SPACE(15,15) TRACKS

2. Unpack it, still at `READY`:

       RECEIVE INDS(INTSAMP.XMIT) DSN('INT.SYMSTK') NOPROMPT

   Press Enter at each `***`. Instead of `RECEIVE` you can submit [`jcl/RECVXMI.jcl`](jcl/RECVXMI.jcl), a batch job that does the same.
3. Install:

       SUBMIT 'INT.SYMSTK(INSTALL)'

## Way 2: the .jcl file and the card reader

[`dist/intercomm-samples.jcl`](dist/intercomm-samples.jcl) is one job with everything in it. Its job card has `HERC01` and the password that TK5 is
delivered with; change them if yours are different. Send it to the card reader of TK5, port 3505:

    nc -w1 localhost 3505 < dist/intercomm-samples.jcl

This deletes and replaces an `INT.SYMSTK` that already exists.

## Check the result

The job `INSTALL` prints a list of its steps. Every step must end with 0000 or 0004. `*FLUSH*` for the step `BADASM` is normal: it only
runs after an error.

| If | then |
|---|---|
| `AWKVTT` or `AWKRUN` ends with 0008 | your `INT.SYMUSR(VTTK4)` or `SYS2.PROCLIB(ICOMEXEC)` is different from the one of TK5 Update 6 |
| a step ends with S913 | the user of the job may not write `INT.*` |
| the job waits for data sets (`IEF863I`) | somebody uses the data set in the message, often Intercomm |

## Start, use, stop

    SUBMIT 'INT.SYMSTK(RUN)'

Intercomm is up when the console shows `INTERCOMM IS READY`. Then, on another terminal, at the TK5 logon screen:

    LOGON APPLID=INTERCOM

Press CLEAR and type `STKQ,` or `CHAT,` or `EXCH,` **with the comma**. More in the [README](README.md#use-it).

Intercomm waits on the console with the message `nn INTVT034R`. This reply stops it:

    /R nn,NRCD

The leading `/` is for the Hercules console, which passes the rest to MVS.

## Update and remove

* **Update:** `REMOVE`, then install the new version.
* **Remove:** stop Intercomm, log off from TSO if you ran `RECEIVE` in this session, log on again, then `SUBMIT 'INT.SYMSTK(REMOVE)'`.
  Three unused maps stay in the map file `INT.INTSTOR2`. The upload `INTSAMP.XMIT` is yours to delete.
