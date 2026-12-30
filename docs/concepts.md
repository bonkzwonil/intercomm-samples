# Concepts

The examples are from the stock search. It uses queues, `COBREENT`, a map and hidden fields; the chat adds Store/Fetch.
Updates, `INTENQ` and the other ways to keep state are described from the manuals and were not tried here.

## Queues

Every message goes through queues, input as well as output. File access and map calls are ordinary subroutine calls.

1. The Front End finds the verb `STKQ` and puts the message into the queue of subsystem `NQ`.
2. As soon as a thread is free, Intercomm starts `STKQRY` with this one message.
3. The program puts the finished screen into the queue of the terminal (`MAPEND` with option `Q`) and ends.
4. The Front End sends it.

So a program never waits for a terminal. `MNCL=4` in `SYCTTBL` allows four messages in progress, `NUMCL=10` ten waiting in
storage. A program can also send a message to another subsystem or terminal. `INTFC002I NO OUTPUT QUEUED` after CLEAR
means that nothing is waiting for this terminal.

## Queue or Store/Fetch?

A queue transports, Store/Fetch remembers.

| | Queue | Store/Fetch |
|---|---|---|
| Like | a letter box | a note on the board |
| Today | RabbitMQ, Kafka | Redis |
| Holds | one message after the other | one value per key |
| After reading | the message is gone | the value stays until somebody deletes it |
| Starts a program | yes | no |

The chat needs both. When Anna writes "hello":

1. Her input goes into the queue of `CHTFRONT` and starts it.
2. `CHTFRONT` puts "Anna says hello" into the queue of `CHTHUB` and ends.
3. `CHTHUB` starts and knows nothing, because a program forgets everything after each message. It fetches the room from
   Store/Fetch: who is here, and the last lines.
4. It adds the line, puts the new screen into the queue of every terminal and stores the room again.

With the queue alone `CHTHUB` would not know the members. With Store/Fetch alone nobody would hear about the new line.

## One after the other

If two programs fetch, change and store the same string at the same time, one change is lost:

```
Anna:  fetch (10 lines)                       + "hello", store
Bert:                    fetch (same 10)                        + "hi", store     -> "hello" is gone
```

`MNCL=1` prevents this: the next message only starts when the one before has finished. This holds as long as a single subsystem
changes the string. The price is a bottleneck. The alternative, from the manual and not tried, is a lock per key: `FETCH` with
option `X` locks, `STORE` with `H` unlocks.

So many senders can fill a queue quickly and one receiver works it off at its own speed. This is closer to RabbitMQ than to Kafka:
a message is gone after processing and cannot be read again, and each message has one receiver.

A queue smooths peaks, not a permanent overload. `NUMCL` messages wait in storage. After that `COBPUT` returns `04`. `CHTFRONT` then loses the
line, `EXCFRONT` tells the user that the order was **not** accepted. `EXCMATCH` and `EXCPRICE` may also use a part of the disk
queue (`DFLN=PMIQUE`, `PCEN=5`); our tests never filled the storage part.

## Several messages at the same time

One call of the program handles exactly one message, but up to four calls are interleaved:

```
Terminal A:  MAPIN - read ...waits... read - MAPOUT - end
Terminal B:            MAPIN - read ...waits... read - MAPOUT - end
```

Everything runs in one MVS task, and control changes only when a program calls a service that has to wait. This is
cooperative multitasking: between two calls the COBOL code is never interrupted, but an endless loop stops all terminals.

## COBREENT

`COBREENT` comes with Intercomm. COBOL programs call every service through it. The first parameter is the number of the
service, for example 96 for `FH-GETV`. The names are in the copy book `ICOMSBS`, the routines in the table `REENTSBS`, which
can also hold your own from 104 on.

COBOL keeps its own control data (save areas, Task Global Table) inside the program, and there is only one copy.
`COBREENT` saves this data before each service and restores it afterwards. It is no mutex: a mutex makes others wait,
`COBREENT` lets them run. It works more like `await` in modern languages. It does not save your Working-Storage.

## Maps

There is no separate map compiler. As with BMS, a map consists of macros, and the Assembler translates it twice: once
into a load module and once, with `SYMGEN`, into a COBOL copy book. `LOADMAPS` then copies the load module into the
on-line map file.

If fields change, map **and** program must be made again, otherwise they do not match.
Then load the new versions, see [below](commands.md#change-program-or-map-without-a-restart).

## Only send what changes

A 3270 has its own screen buffer of 24 x 80 = 1920 positions. The host does not send pages but orders to write into this buffer.
*Erase/Write* clears it first, *Write* changes only the given positions and leaves the rest alone.

In the chat the sender gets the whole screen with an empty text field. The others get a Write with the number of members and
all 17 lines, but without title, help and input fields. All 17 lines, because a 3270 cannot scroll: a new line at the
bottom moves every other line up. That is a few hundred bytes with short lines and about 1400 at most, as MMU compresses blanks.
It also repairs itself: a terminal that missed something is right again after the next message.

If everything has a fixed place, such as a list of prices, one changed field would be enough: a dozen bytes. For this,
leave the other fields at binary zeros and use option `D` of `MAPOUT`. The exchange does this with one row of its board.

## Updates and locks

This program only reads. For an update, `GETV` with `U` in the control word reads and locks, `PUTV` writes back and unlocks.
`RELEX` or `RELEASE` unlock without a change.

* VSAM locks the whole control interval, not just the record, and only with share option 1 or 2. This lock has no time-out.
* `SHAREOPTIONS(2 3)` lets one region write while others read. The readers may see old data.
* For anything that is not a file there is `INTENQ`/`INTDEQ`: a real mutex on a name of your choice.
* No lock survives from one screen to the next. If two users change the same record one after the other, the second wins.
  Before writing, read again with the lock and check that the record is still the one that was shown.

## State between screens

There is no direct counterpart of the COMMAREA. The choices:

| Where | Good for | Drawback |
|---|---|---|
| hidden fields on the screen (used here) | a little data; the host keeps nothing | comes from the terminal, so check it |
| Store/Fetch | work in progress per user, in storage or on disk | delete it yourself with `UNSTORE` |
| dynamic data queue | collecting many records | more calls |
| `CONVERSE` | the program waits for the next input in the middle of the code | stays active while waiting |
| USERSPA | fast data for everybody | every program can overwrite everything |

The SPA of Intercomm is the *System Parameter Area* and belongs to the whole system. The SPA of IMS is the *scratchpad area*
and belongs to one conversation.

**Store/Fetch** is like a server-side session: `STORE` on the first screen, `FETCH` and `STORE` on the following ones, `FETCH`
and `UNSTORE` on the last. "Not found" means that this is the first screen. All programs share one name space, so build the
key from application and terminal, for example `STKQ` + `LU0C1` + `POS`. The key belongs to the terminal, not to the person.

Programs can also exchange data this way, but Store/Fetch only keeps it and tells nobody. To start another program, send
a message to its subsystem. For many records use a dynamic data queue, for permanent data a file. Protect values that several
threads change, such as a common counter, with `INTENQ`/`INTDEQ`, or let a single subsystem with `MNCL=1` own them.
