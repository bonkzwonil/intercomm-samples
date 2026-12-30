      * COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. EXCFRONT.
       REMARKS. STOCK EXCHANGE, VERB EXCH, SUBSYSTEM CODE 'NX'.
           READS THE SCREEN AND CHECKS THE ORDER.  ENTER KEEPS IT IN
           STORE/FETCH, PF5 FETCHES IT AND QUEUES IT FOR 'NM'
           (EXCMATCH).  WATCHING AND LEAVING GO TO 'NP' (EXCPRICE).
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  MAP-GROUP         PIC X(8)   VALUE 'EXCMAP'.
       77  MAP-INPUT         PIC X(8)   VALUE 'EXCINP'.
       77  DD-STOCKS         PIC X(8)   VALUE 'STOCKS'.
       77  PEND-SIZE         PIC S9(4)  COMP VALUE +22.
       77  PEND-KEY-LEN      PIC S9(4)  COMP VALUE +9.
       77  AREA-SIZE         PIC S9(4)  COMP VALUE +1042.
       77  OPT-RELEASE       PIC X(4)   VALUE 'R   '.
      *    LOGICAL CODES FOR MAPEND: WRITE1 = WRITE WITHOUT ERASE,
      *    RKEYBD = UNLOCK THE KEYBOARD, KEEP THE MDT BITS
       01  LOGICAL-CODES.
           02  WRITE1-NUM    PIC S9(4)  COMP VALUE +1.
           02  WRITE1-CHARS REDEFINES WRITE1-NUM.
               04  FILLER    PIC X.
               04  WRITE1    PIC X.
           02  RKEYBD-NUM    PIC S9(4)  COMP VALUE +2.
           02  RKEYBD-CHARS REDEFINES RKEYBD-NUM.
               04  FILLER    PIC X.
               04  RKEYBD    PIC X.
       01  COBREENT-CODES    COPY ICOMSBS.
       LINKAGE SECTION.
       01  INPUT-MESSAGE     COPY ICOMINMG.
           04  FILLER            PIC X(100).
       01  SPA-ADDR          PIC X(4).
       01  SCT-ADDR          PIC X(4).
       01  ICOM-RETURN       PIC S9(7) COMP.
       01  DYNAMIC-WORK-SPACE COPY ICOMDWS.
      *      THE SAME 69 BYTES FOR EXCMATCH AND EXCPRICE
             04  OUT-KIND        PIC X.
             04  OUT-SYMBOL      PIC X(8).
             04  OUT-SIDE        PIC 9.
             04  OUT-QTY         PIC 9(5).
             04  OUT-PRICE       PIC 9(7).
             04  FILLER          PIC X(47).
             04  FILLER          PIC X(931).
           02  FILLER            PIC X(6).
           02  SYMBOLIC-MAP.
      $$COPY EXCMAP
           02  MCW-WORD          PIC S9(7) COMP SYNC.
           02  MCW REDEFINES MCW-WORD.
               04  MCW-RC        PIC X.
               04  FILLER        PIC X.
               04  MCW-3         PIC X.
               04  MCW-4         PIC X.
           02  MCB-WORDS         PIC S9(7) COMP SYNC OCCURS 12 TIMES.
           02  SFCW-WORD         PIC S9(7) COMP SYNC.
           02  SFCW REDEFINES SFCW-WORD.
               04  SF-RC         PIC X.
               04  FILLER        PIC X(3).
           02  FHCW-WORD         PIC S9(7) COMP SYNC.
           02  FHCW REDEFINES FHCW-WORD.
               04  FH-RC         PIC X.
               04  FILLER        PIC X(3).
           02  EXTDSCT-WORDS     PIC S9(7) COMP SYNC OCCURS 12 TIMES.
           02  REL-WORD          PIC S9(7) COMP SYNC.
           02  REL-FHCW REDEFINES REL-WORD PIC X(4).
           02  DATA-LEN          PIC S9(4) COMP SYNC.
           02  PEND-KEY.
               04  PEND-APPL     PIC X(4).
               04  PEND-TID      PIC X(5).
           02  THE-ORDER.
               04  ORD-KIND      PIC X.
               04  ORD-SYMBOL    PIC X(8).
               04  ORD-SIDE      PIC 9.
               04  ORD-QTY       PIC 9(5).
               04  ORD-PRICE     PIC 9(7).
           02  STORED-ORDER      PIC X(22).
           02  STOCK-RECORD.
               04  STK-SYMBOL    PIC X(8).
               04  STK-NAME      PIC X(40).
           02  FILE-NAME         PIC X(8).
           02  I                 PIC S9(4) COMP.
           02  RET-CODE          PIC XX.
           02  KEEP-HEADER       PIC X(42).
           02  KEEP-SIDE         PIC X.
           02  KEEP-SYM          PIC X(8).
           02  KEEP-QTY          PIC X(5).
           02  KEEP-PRICE        PIC X(8).
           02  ERROR-FLAG        PIC X.
               88  HAS-ERROR         VALUE 'Y'.
           02  SCAN-FIELD.
               04  SCAN-CHAR     PIC X OCCURS 8 TIMES.
           02  SCAN-DIGIT        PIC 9.
           02  SCAN-STATE        PIC X.
           02  SCAN-NUMBER       PIC S9(9) COMP.
           02  SCAN-DECIMALS     PIC S9(4) COMP.
           02  ANSWER.
               04  A-SIDE        PIC X(5).
               04  A-QTY         PIC ZZZZ9.
               04  FILLER        PIC X.
               04  A-SYMBOL      PIC X(8).
               04  A-AT          PIC X(3).
               04  A-PRICE       PIC ZZZZ9.99.
               04  FILLER        PIC X(2).
               04  A-TEXT        PIC X(38).
       PROCEDURE DIVISION USING INPUT-MESSAGE
                                SPA-ADDR
                                SCT-ADDR
                                ICOM-RETURN
                                DYNAMIC-WORK-SPACE.
       MAIN-LINE.
           MOVE ZERO TO ICOM-RETURN.
           MOVE MESSG-HDR TO OMESSG-HDR.
           MOVE MSGH-RSCH TO OMSGH-SSCH.
           MOVE MSGH-RSC TO OMSGH-SSC.
           MOVE OMESSG-HDR TO KEEP-HEADER.
      *    MAPIN FREES THE INPUT MESSAGE: FROM HERE ON ONLY USE OUR COPY
           MOVE LOW-VALUES TO EXCINP.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPIN, MCB-WORDS (1), MAP-GROUP,
               MAP-INPUT, INPUT-MESSAGE, MCW, EXCINP.
           EXAMINE QSIDE REPLACING ALL LOW-VALUE BY SPACE.
           EXAMINE QSYM REPLACING ALL LOW-VALUE BY SPACE.
           EXAMINE QQTY REPLACING ALL LOW-VALUE BY SPACE.
           EXAMINE QPRICE REPLACING ALL LOW-VALUE BY SPACE.
           MOVE 'EXCO' TO PEND-APPL.
           MOVE OMSGH-TID TO PEND-TID.
           MOVE SPACES TO ANSWER.
           MOVE 'N' TO ERROR-FLAG.
           MOVE SPACES TO THE-ORDER.
           MOVE QSYM TO ORD-SYMBOL.
           MOVE ZERO TO ORD-SIDE, ORD-QTY, ORD-PRICE.
           IF QAID = '3'
               MOVE 'L' TO ORD-KIND
               PERFORM ASK-DISTRIBUTOR
           ELSE
               IF QAID = '4'
                   PERFORM WATCH-SYMBOL
               ELSE
                   IF QAID = '5'
                       PERFORM SEND-ORDER
                   ELSE
                       IF QAID = '6'
                           PERFORM CANCEL-ORDERS
                       ELSE
                           IF QSIDE = SPACE AND QSYM = SPACES AND
                              QQTY = SPACES AND QPRICE = SPACES
                               MOVE 'J' TO ORD-KIND
                               PERFORM ASK-DISTRIBUTOR
                           ELSE
                               PERFORM KEEP-ORDER.
           GOBACK.

      *    THE ANSWER TO THESE COMES FROM EXCPRICE
       ASK-DISTRIBUTOR.
           MOVE 'P' TO OMSGH-RSC.
           PERFORM QUEUE-MESSAGE.
           IF RET-CODE NOT = '00'
               MOVE 'SYSTEM BUSY, TRY AGAIN' TO ANSWER
               PERFORM ANSWER-TERMINAL.
       WATCH-SYMBOL.
           PERFORM FIND-SYMBOL.
           IF HAS-ERROR
               PERFORM ANSWER-TERMINAL
           ELSE
               MOVE 'W' TO ORD-KIND
               PERFORM ASK-DISTRIBUTOR.

      *    FIRST STEP: CHECK, KEEP, ASK
       KEEP-ORDER.
           PERFORM CHECK-ORDER.
           IF NOT HAS-ERROR
               MOVE '  T ' TO SFCW
               CALL 'COBREENT' USING INTUNSTO, SFCW, PEND-KEY,
                   PEND-KEY-LEN
               MOVE PEND-SIZE TO DATA-LEN
               MOVE ' CTA' TO SFCW
               CALL 'COBREENT' USING INTSTORE, SFCW, PEND-KEY,
                   PEND-KEY-LEN, THE-ORDER, DATA-LEN
               IF SF-RC = '0'
                   PERFORM SHOW-ORDER
                   MOVE 'PRESS PF5 TO SEND THIS ORDER' TO A-TEXT
               ELSE
                   MOVE 'ORDER NOT KEPT, TRY AGAIN' TO ANSWER.
           PERFORM ANSWER-TERMINAL.
      *    SECOND STEP.  FETCH WITH D DELETES THE ORDER IN THE SAME
      *    CALL: PF5 PRESSED TWICE NEVER SENDS IT TWICE
       SEND-ORDER.
           MOVE PEND-SIZE TO DATA-LEN.
           MOVE ' DT ' TO SFCW.
           CALL 'COBREENT' USING INTFETCH, SFCW, PEND-KEY,
               PEND-KEY-LEN, STORED-ORDER, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE 'NO ORDER WAITING.  ENTER ONE, THEN PRESS ENTER'
                   TO ANSWER
           ELSE
               PERFORM CHECK-ORDER
               IF NOT HAS-ERROR
                   IF STORED-ORDER NOT = THE-ORDER
                       MOVE 'ORDER CHANGED, NOT SENT.  PRESS ENTER'
                           TO ANSWER
                   ELSE
                       PERFORM PASS-ORDER.
           PERFORM ANSWER-TERMINAL.
       PASS-ORDER.
           MOVE 'M' TO OMSGH-RSC.
           PERFORM QUEUE-MESSAGE.
           PERFORM SHOW-ORDER.
           IF RET-CODE = '00'
               MOVE 'SENT' TO A-TEXT
           ELSE
               MOVE 'NOT ACCEPTED: BUSY.  ENTER = AGAIN' TO A-TEXT.
       CANCEL-ORDERS.
           PERFORM FIND-SYMBOL.
           IF NOT HAS-ERROR
               MOVE 'C' TO ORD-KIND
               MOVE 'M' TO OMSGH-RSC
               PERFORM QUEUE-MESSAGE
               IF RET-CODE = '00'
                   MOVE 'CANCEL REQUEST SENT' TO ANSWER
               ELSE
                   MOVE 'NOT ACCEPTED: BUSY.  TRY AGAIN' TO ANSWER.
           PERFORM ANSWER-TERMINAL.

       CHECK-ORDER.
           MOVE 'O' TO ORD-KIND.
           IF QSIDE = 'B'
               MOVE 1 TO ORD-SIDE
           ELSE
               IF QSIDE = 'S'
                   MOVE 2 TO ORD-SIDE
               ELSE
                   MOVE 'BUY/SELL MUST BE B OR S' TO ANSWER
                   MOVE 'Y' TO ERROR-FLAG.
           IF NOT HAS-ERROR
               PERFORM FIND-SYMBOL.
           IF NOT HAS-ERROR
               MOVE QQTY TO SCAN-FIELD
               PERFORM SCAN-A-NUMBER
               IF SCAN-STATE = 'E' OR SCAN-DECIMALS NOT = -1 OR
                  SCAN-NUMBER < 1
                   MOVE 'QUANTITY MUST BE 1 TO 99999' TO ANSWER
                   MOVE 'Y' TO ERROR-FLAG
               ELSE
                   MOVE SCAN-NUMBER TO ORD-QTY.
           IF NOT HAS-ERROR
               MOVE QPRICE TO SCAN-FIELD
               PERFORM SCAN-A-NUMBER
               PERFORM ADD-DECIMALS UNTIL SCAN-DECIMALS NOT < 2
               IF SCAN-STATE = 'E' OR SCAN-NUMBER < 1 OR
                  SCAN-NUMBER > 9999999
                   MOVE 'LIMIT MUST BE 0.01 TO 99999.99' TO ANSWER
                   MOVE 'Y' TO ERROR-FLAG
               ELSE
                   MOVE SCAN-NUMBER TO ORD-PRICE.
       ADD-DECIMALS.
           IF SCAN-DECIMALS < 0
               MOVE ZERO TO SCAN-DECIMALS.
           MULTIPLY 10 BY SCAN-NUMBER.
           ADD 1 TO SCAN-DECIMALS.

      *    STATE: B = BEFORE, N = IN THE NUMBER, A = AFTER, E = ERROR
      *    DECIMALS: -1 = NO POINT SO FAR
       SCAN-A-NUMBER.
           MOVE 'B' TO SCAN-STATE.
           MOVE ZERO TO SCAN-NUMBER.
           MOVE -1 TO SCAN-DECIMALS.
           PERFORM SCAN-ONE-CHAR VARYING I FROM 1 BY 1 UNTIL I > 8.
           IF SCAN-STATE = 'B'
               MOVE 'E' TO SCAN-STATE.
       SCAN-ONE-CHAR.
           IF SCAN-CHAR (I) = SPACE
               IF SCAN-STATE = 'N'
                   MOVE 'A' TO SCAN-STATE
               ELSE
                   NEXT SENTENCE
           ELSE
               IF SCAN-STATE = 'A' OR SCAN-STATE = 'E'
                   MOVE 'E' TO SCAN-STATE
               ELSE
                   MOVE 'N' TO SCAN-STATE
                   IF SCAN-CHAR (I) = '.' AND SCAN-DECIMALS = -1
                       MOVE ZERO TO SCAN-DECIMALS
                   ELSE
                       IF SCAN-CHAR (I) NOT NUMERIC OR
                          SCAN-DECIMALS = 2
                           MOVE 'E' TO SCAN-STATE
                       ELSE
                           PERFORM ADD-DIGIT.
       ADD-DIGIT.
           MOVE SCAN-CHAR (I) TO SCAN-DIGIT.
           COMPUTE SCAN-NUMBER = SCAN-NUMBER * 10 + SCAN-DIGIT.
           IF SCAN-DECIMALS NOT < 0
               ADD 1 TO SCAN-DECIMALS.

       FIND-SYMBOL.
           MOVE DD-STOCKS TO FILE-NAME.
           MOVE SPACES TO STOCK-RECORD.
           MOVE SPACES TO FHCW.
           CALL 'COBREENT' USING FH-SELECT, EXTDSCT-WORDS (1), FHCW,
               FILE-NAME.
           IF FH-RC NOT = '0'
               MOVE 'STOCK FILE NOT AVAILABLE' TO ANSWER
               MOVE 'Y' TO ERROR-FLAG
           ELSE
               MOVE SPACES TO FHCW
               CALL 'COBREENT' USING FH-GETV, EXTDSCT-WORDS (1), FHCW,
                   STOCK-RECORD, ORD-SYMBOL
               IF FH-RC NOT = '0' OR STK-SYMBOL NOT = ORD-SYMBOL
                   MOVE 'UNKNOWN SYMBOL.  STKQ FINDS THEM' TO ANSWER
                   MOVE 'Y' TO ERROR-FLAG.
           MOVE SPACES TO REL-FHCW.
           IF ANSWER NOT = 'STOCK FILE NOT AVAILABLE'
               CALL 'COBREENT' USING FH-RELEASE, EXTDSCT-WORDS (1),
                   REL-FHCW.

       SHOW-ORDER.
           MOVE SPACES TO ANSWER.
           IF ORD-SIDE = 1
               MOVE 'BUY' TO A-SIDE
           ELSE
               MOVE 'SELL' TO A-SIDE.
           MOVE ORD-QTY TO A-QTY.
           MOVE ORD-SYMBOL TO A-SYMBOL.
           MOVE 'AT' TO A-AT.
           COMPUTE A-PRICE = ORD-PRICE / 100.

       QUEUE-MESSAGE.
           MOVE 'N' TO OMSGH-RSCH.
           MOVE 'M' TO OMSGH-VMI.
           MOVE '2' TO OMSGH-QPR.
           MOVE 111 TO OMSGH-LENGTH.
           MOVE ORD-KIND TO OUT-KIND.
           MOVE ORD-SYMBOL TO OUT-SYMBOL.
           MOVE ORD-SIDE TO OUT-SIDE.
           MOVE ORD-QTY TO OUT-QTY.
           MOVE ORD-PRICE TO OUT-PRICE.
           CALL 'COBREENT' USING COBPUT, OUTPUT-MESSAGE, RET-CODE.

      *    ONLY THE LOWER PART OF THE SCREEN; PRICES STAY AS THEY ARE
       ANSWER-TERMINAL.
           MOVE QSIDE TO KEEP-SIDE.
           MOVE QSYM TO KEEP-SYM.
           MOVE QQTY TO KEEP-QTY.
           MOVE QPRICE TO KEEP-PRICE.
           MOVE LOW-VALUES TO EXCINP.
           MOVE KEEP-SIDE TO QSIDE.
           MOVE KEEP-SYM TO QSYM.
           MOVE KEEP-QTY TO QQTY.
           MOVE KEEP-PRICE TO QPRICE.
           MOVE ANSWER TO QMSG.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-INPUT, EXCINP, MCW, PEND-TID.
           IF MCW-RC = '0'
               PERFORM SEND-ANSWER
           ELSE
               MOVE 12 TO ICOM-RETURN.
      *    MAPEND AFTER A FAILED MAPOUT IS A PROGRAM CHECK
       SEND-ANSWER.
           MOVE KEEP-HEADER TO OMESSG-HDR.
           MOVE AREA-SIZE TO OMSGH-LENGTH.
           MOVE SPACES TO MCW.
           MOVE WRITE1 TO MCW-3.
           MOVE RKEYBD TO MCW-4.
           CALL 'COBREENT' USING MAPEND, MCB-WORDS (1),
               OUTPUT-MESSAGE, MCW.
           IF MCW-RC = '8' OR MCW-RC = '0'
               CALL 'COBREENT' USING FESENDC, OUTPUT-MESSAGE,
                   RET-CODE, OPT-RELEASE
           ELSE
               MOVE 12 TO ICOM-RETURN.
