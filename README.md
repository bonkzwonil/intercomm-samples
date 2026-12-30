# Three small Intercomm applications

Hamburg, 2027, Mathias Menzel-Nielsen

Intercomm is a teleprocessing monitor for IBM mainframes from the 1970s, a competitor of CICS and IMS/DC.
Release 9.0 comes with [TK5](https://www.prince-webdesign.nl/tk5), the MVS 3.8j distribution for the Hercules emulator.

## Motivation
I got curious about INTERCOMM when I saw its inclusion in the Changelogs from MVS TK.
However I could not find any useful demos or samples for it.
But all the Manuals were available, so I sit down on some quiet Christmas days and wrote 3 Sample Apps for it,
which I wished would be there when I was searching for them :)

What I found out about the system really amazed me, it was quite ahead of its time for the early 70s. 
We get Queues, which can be serialized, with storage, quite a bit as in kafka much later.
Multiple producers can send messages and they can get processed one by one by a consumer...

## The Samples

The first sample is a very minimal and simple  program: one 3270 screen that searches in a list stock symbols
(NASDAQ-100 and S&P 500) from a VSAM KSDS. 

```
  STKQ                        STOCK SYMBOL SEARCH                   INTERCOMM

  SEARCH ===>  micro                SYMBOL OR PART OF THE NAME

  SYMBOL    COMPANY
  AMD       ADVANCED MICRO DEVICES
  MCHP      MICROCHIP TECHNOLOGY
  ...

  1 TO    6 OF    6

  ENTER=SEARCH PF7=BACK PF8=FORWARD CLEAR=END
```

The second is a Realtime [chat](#the-chat) for several terminals, with two programs, queues and Store/Fetch.
The third one is a [stock exchange](#the-exchange) with order books, matching and live prices, it cam handle quite some load and it utilizes queues and fetch/store.

## Install

You need TK5 (or other MVS with INTERCOMM, but I only tested TK5) and a 3270 emulator with file transfer. 
Upload [`dist/intercomm-samples.xmi`](dist/intercomm-samples.xmi) in binary to `INTSAMP.XMIT` (fixed
records of 80), then in TSO:

    RECEIVE INDS(INTSAMP.XMIT) DSN('INT.SYMSTK') NOPROMPT
    SUBMIT 'INT.SYMSTK(INSTALL)'
    SUBMIT 'INT.SYMSTK(RUN)'         when INSTALL has ended

**[INSTALL.md](INSTALL.md) has the details**: what changes on your TK5, a way through the card reader, how to check, stop and remove. TK5's own Intercomm stays as it is.

## Use it

**/!\ LOOK AT THE COMMA! YOU NEED IT AFTER THE KEYWORD**: I KNOW ITS STRANGE BUT THATS HOW IT WORKS: Press Clear, enter 4letter code as in CICS  *AND A COMMA* 

| Step | Type |
|---|---|
| log on, at the TK5 logon screen | `LOGON APPLID=INTERCOM` |
| start the search | `STKQ,` (**with the comma**, see [why](docs/commands.md#the-comma-at-the-end)) |
| start the chat | `CHAT,` |
| start the exchange | `EXCH,` |
| search | any part of symbol or name, upper or lower case; empty = everything |
| leave the screen | CLEAR |
| log off | `SPLU,TPULU0C1,SHUTD` (LU0C1 = your terminal, CUU0C1 on the logon screen) |

* `INTFC003I NO VERB FOUND IN PREVIOUS MSG STARTING STKQ` means that **the comma is missing**. Type `STKQ,` right away.
* If the keyboard stays locked after a logon, press RESET and CLEAR. Only the first logon after a start gets a greeting.
* Do not log off LU0C0. It stands in for the control terminal (`VTTK4`), and in our tests it hung after `SPLU`.
* Closing the 3270 emulator does not log off. The next connection to the same address is still in Intercomm.

## How it works

```
 3270 ──VTAM──> Front End ──verb STKQ──> queue of subsystem NQ ──> STKQRY ──File Handler──> KSDS
                BTVRBTB                  INTSCT                     │ MAPIN / MAPOUT / MAPEND
 3270 <──VTAM── Front End <──────────── queue of the terminal <─────┘
```

* **`src/USRBTVRB.asm`**: the verb `STKQ` belongs to subsystem `NQ`.
* **`src/USRSCTS.asm`**: `NQ` is the reentrant COBOL program `STKQRY`, with at most 4 messages at the same time.
* **`src/STKMAP.asm`**: the screen.
* **`src/STKQRY.cob`**: the program. One message in, one screen out, then it ends.

The program keeps nothing between two screens. The verb, the last search text and the position are protected fields on
the screen with the modified data tag set, so the terminal sends them back every time. That is why ENTER finds the program again.

The search reads the whole file for every screen, because it looks for text anywhere in the record. With 518 records
the answer takes about 0.1 seconds on Hercules. A big file would need a better idea.

## The chat

```
  CHAT                            CHAT ROOM               2  HERE   INTERCOMM
  14:21           *** WELCOME   ANNA
  14:21 ANNA      GOOD MORNING
  14:21 BERT      HELLORLD!

  NAME ===>  ANNA
  TEXT ===>
```

Start it with `CHAT,`, enter a name and write. PF3 leaves the room; press it **before** CLEAR, otherwise new lines keep
coming to the empty screen. Up to eight terminals can join. The last 17 lines are kept until Intercomm ends:
17 is what fits between title and input fields. The room takes 1414 bytes, Store/Fetch allows 32767 per string.

```
 terminal ──CHAT──> NC: CHTFRONT ──COBPUT──> queue of NH ──> CHTHUB ──FESENDC──> queue of every terminal
                    reads the screen                         │  one at a time
                    up to 4 at once                          └─ Store/Fetch: members, last lines
```

Two subsystems that share no data and only talk through a queue, today one would say two microservices:

* **`CHTFRONT`** turns the screen into a message of 69 bytes (say or leave, name, text) and ends. It never answers the
  terminal; the answer comes from `CHTHUB`.
* **`CHTHUB`** owns the room, one Store/Fetch string with the key `CHATROOM`. It adds the line, stores the room and sends it
  to all members.

Noteworthy:

* **`MNCL=1` replaces the lock.** Intercomm gives `CHTHUB` one message at a time. So nobody else can change the room
  meanwhile, and everybody sees the lines in the same order.
* **A message without a request needs a permit.** A terminal normally gets one output per input. The option `R` of
  `FESENDC` says that the next message may follow without input. The screen of the stock search does not set it,
  so nobody is disturbed there.
* **The others keep what they are typing.** The screen consists of three maps. The sender gets all three, the others only the
  data of the upper two (option `D` of `MAPOUT`), so the input fields stay as they are.
* **MMU puts the cursor into the upper left corner** if a map has no input field. `CHTHUB` cuts this order off the finished
  message and also clears the bits that unlock the keyboard and reset the modified data tags.
* **A terminal that logged off is not an error.** TK5's network table names an alternate terminal for each screen (`ALT=`). There
  the lines for LU0C3 appeared on LU0C2, whose user may never have started the chat. `src/AWKVTT.awk` removes the
  alternates of LU0C1 to LU0C6. Now the output waits, after ten lines `FESENDC` returns `04`, and `CHTHUB` removes the member
  (the console shows `INTMG600I ... MSG LOST` once). After the next logon press CLEAR.
* Everybody who has sent nothing for 30 minutes is removed too. ENTER brings them back.

There is no publish/subscribe service in Intercomm. The list of members plus the loop in `CHTHUB` is one.
The exchange adds topics.

## The exchange

```
  EXCH                          STOCK EXCHANGE                      INTERCOMM
  SYMBOL        LAST    BID QTY       BID     ASK    ASK QTY    VOLUME
  AAPL        250.00         6     249.00   251.40        4         14
  MSFT             -         -          -        -        -          -

  YOUR MESSAGES
  14:45 BOUGHT         10 AAPL    AT   250.00

  BUY/SELL  B SYMBOL  AAPL     QUANTITY  10    LIMIT  250.00
```

Start it with `EXCH,`. Enter an order and press ENTER: it is checked and shown. PF5 sends it. PF6 cancels all your open orders
for the symbol, PF4 puts a symbol on your board or takes it off (up to eight), PF3 leaves.

```
 terminal ──EXCH──> NX: EXCFRONT ──order──> NM: EXCMATCH ──"AAPL changed"──> NP: EXCPRICE ──> all who watch AAPL
                    checks, 2 steps         one at a time   "you bought 10"  one at a time ──> one trader
                    up to 4 at once         └─ order books                   └─ who watches what
```

* **`EXCFRONT`** checks the order against `STOCKS` and keeps it in Store/Fetch under `EXCO` + terminal. PF5 fetches it with option `D`,
  which deletes it in the same call. So PF5 pressed twice never sends an order twice. If the screen no longer shows the same order,
  nothing is sent.
* **`EXCMATCH`** owns the order books, one Store/Fetch string per symbol. The best price comes first, then the oldest order. A trade is made at
  the price of the order that was there before. `MNCL=1`, so there are no locks.
* **`EXCPRICE`** knows who watches what. This is publish/subscribe with the symbol as topic. The message only says *look again*;
  the numbers come from the book, so a late message never shows an old price.
* A new price only sends one row of the screen.

**Demo market:** alone on an exchange nothing happens. [`tools/maker.py`](tools/maker.py) lets prices move until you press Ctrl-C: a market maker
offers to buy and to sell around a wandering price, a taker trades against it, and both also trade with you.
They use two terminals and the same keys as a person. It runs on your PC and needs Python 3 and `s3270` (package x3270 or s3270).

    python3 tools/maker.py                 # --host localhost:3270, --rate 2 orders or cancels per second

With `--rate 0` it runs at full speed, about 50 orders per second on a laptop.

Limits: ten open orders per side and symbol, eight terminals, no money and no portfolio; you can even trade with yourself. The books are in
storage and gone when Intercomm ends, as `RESTART=NO` also gives up waiting messages. The notice of a trade is lost if the
trader has left; the trade itself is not.

What we learned:

* **`MAPIN` frees the input message.** Copy what you need from the header first. Our first version read `MSGH-TID` afterwards, and
  that worked only until somebody else got the storage. `MAPOUT` then answered `73` (terminal unknown).
* **Check `MAPOUT` before `MAPEND`.** `MAPEND` without a valid output is a deliberate program check (`ISK 0,3`).
* **MMU does not send blank fields.** With a Write the old value stays on the screen. The board shows `-` instead.
* **COBOL library routines must be part of Intercomm.** `IS NUMERIC` and the conversion of text to a number call `ILBOWTB0` and `ILBOIDB0`,
  and TK5's link list has neither. The result is a program check at address 4. `src/ILINKSTK.lnk` adds them.

## Change it

Edit the members of `INT.SYMSTK` and submit `INSTALL` again; Intercomm must be down for that. To change one program while Intercomm is
running, see [here](docs/commands.md#change-program-or-map-without-a-restart).

| Directory | Contents |
|---|---|
| `src/` | COBOL programs, maps, tables. `AWKVTT` and `AWKRUN` change two members of TK5 during the installation: the network table and the procedure that starts Intercomm |
| `jcl/` | `INSTALL`, `REMOVE`, `RECVXMI` |
| `data/` | the 518 stock symbols |
| `dist/` | the two files for the installation, made from the directories above |
| `tools/` | `maker.py`, the [demo market](#the-exchange) for the stock exchange |

## More about Intercomm

* [Concepts](docs/concepts.md): queues, Store/Fetch, threads, `COBREENT`, maps, locks, state between screens
* [System commands](docs/commands.md), reload without restart, users and security
* [Intercomm, CICS and IMS](docs/cics-ims.md) compared
* [Traps](docs/traps.md) we fell into

## Sources

* Intercomm manuals at [bitsavers (mirror)](https://ftp.mirrorservice.org/sites/www.bitsavers.org/pdf/ibm/370/INTERCOMM):
  COBOL Programmers Guide, Message Mapping Utilities, Store/Fetch Facility, Operating Reference Manual, Basic System Macros, System Control Commands
* CICS: [CICS Application Programming Guide](https://resources.oreilly.com/examples/9781565926769/-/raw/master/zipfiles/PDFs/CICSTS/dfhp300.pdf);
  IMS: [IBM Redbook SG24-5352](https://www.redbooks.ibm.com/redbooks/pdfs/sg245352.pdf)
* Symbols, December 2026: Wikipedia, [NASDAQ-100](https://en.wikipedia.org/wiki/List_of_NASDAQ-100_companies) and
  [S&P 500](https://en.wikipedia.org/wiki/List_of_S%26P_500_companies), text under CC BY-SA 4.0

## Copyright 2026 by Mathias Menzel-Nielsen
## License

[BSD 2-Clause](LICENSE). Intercomm itself is not included; it comes with TK5.
