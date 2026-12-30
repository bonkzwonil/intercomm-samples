      * COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. EXCPRICE.
       REMARKS. STOCK EXCHANGE, DISTRIBUTOR, SUBSYSTEM 'NP', MNCL=1.
           KNOWS WHO WATCHES WHAT (ONE STORE/FETCH STRING) AND SENDS
           PRICES TO THE WATCHERS OF A SYMBOL, NOTICES TO ONE TRADER.
           READS THE ORDER BOOKS OF EXCMATCH, BUT NEVER CHANGES THEM.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  MAP-GROUP         PIC X(8)   VALUE 'EXCMAP'.
       77  MAP-BOARD         PIC X(8)   VALUE 'EXCBRD'.
       77  MAP-NOTICES       PIC X(8)   VALUE 'EXCNOT'.
       77  MAP-INPUT         PIC X(8)   VALUE 'EXCINP'.
       77  LIST-KEY          PIC X(8)   VALUE 'EXCWATCH'.
       77  LIST-KEY-LEN      PIC S9(4)  COMP VALUE +8.
       77  LIST-SIZE         PIC S9(4)  COMP VALUE +2970.
       77  BOOK-KEY-LEN      PIC S9(4)  COMP VALUE +12.
       77  BOOK-SIZE         PIC S9(4)  COMP VALUE +272.
       77  MAX-MEMBERS       PIC S9(4)  COMP VALUE +8.
       77  MAX-SYMBOLS       PIC S9(4)  COMP VALUE +8.
       77  MAX-NOTICES       PIC S9(4)  COMP VALUE +5.
       77  MAX-IDLE          PIC S9(4)  COMP VALUE +30.
       77  AREA-SIZE         PIC S9(4)  COMP VALUE +3042.
      *    R = THE NEXT MESSAGE MAY OVERLAY THIS ONE WITHOUT INPUT
       77  OPT-RELEASE       PIC X(4)   VALUE 'R   '.
       77  OPT-HOLD          PIC X(4)   VALUE '    '.
      *    3270 ORDER IC (INSERT CURSOR)
       01  ORDER-CODES.
           02  IC-NUM        PIC S9(4)  COMP VALUE +19.
           02  IC-CHARS REDEFINES IC-NUM.
               04  FILLER    PIC X.
               04  IC-ORDER  PIC X.
       01  COBREENT-CODES    COPY ICOMSBS.
       LINKAGE SECTION.
       01  INPUT-MESSAGE     COPY ICOMINMG.
      *    J = SHOW THE SCREEN, W = WATCH OR UNWATCH, L = LEAVE,
      *    P = PRICE CHANGED, N = NOTICE FOR THIS TERMINAL
           04  IN-KIND           PIC X.
           04  IN-SYMBOL         PIC X(8).
           04  IN-TEXT           PIC X(60).
       01  SPA-ADDR          PIC X(4).
       01  SCT-ADDR          PIC X(4).
       01  ICOM-RETURN       PIC S9(7) COMP.
       01  DYNAMIC-WORK-SPACE COPY ICOMDWS.
             04  OUT-CHAR        PIC X OCCURS 3000 TIMES.
           02  FILLER            PIC X(6).
           02  SYMBOLIC-MAP.
      $$COPY EXCMAP
           02  MCW-WORD          PIC S9(7) COMP SYNC.
           02  MCW REDEFINES MCW-WORD.
               04  MCW-RC        PIC X.
               04  FILLER        PIC X(2).
               04  MCW-4         PIC X.
           02  MCB-WORDS         PIC S9(7) COMP SYNC OCCURS 12 TIMES.
           02  SFCW-WORD         PIC S9(7) COMP SYNC.
           02  SFCW REDEFINES SFCW-WORD.
               04  SF-RC         PIC X.
               04  FILLER        PIC X(3).
           02  DATA-LEN          PIC S9(4) COMP SYNC.
           02  WATCH-LIST.
               04  MEMBERS       PIC S9(4) COMP.
               04  MEMBER OCCURS 8 TIMES.
                   06  MEM-TID   PIC X(5).
                   06  MEM-TIME  PIC S9(4) COMP.
                   06  MEM-SYMBOL PIC X(8) OCCURS 8 TIMES.
                   06  MEM-NOTICE PIC X(60) OCCURS 5 TIMES.
           02  BOOK-KEY.
               04  BOOK-APPL     PIC X(4).
               04  BOOK-SYMBOL   PIC X(8).
      *    SAME LAYOUT AS IN EXCMATCH
           02  BOOK.
               04  LAST-PRICE    PIC S9(7) COMP.
               04  VOLUME        PIC S9(9) COMP.
               04  BOOK-SIDE OCCURS 2 TIMES.
                   06  ENTRIES   PIC S9(4) COMP.
                   06  ENTRY-ROW OCCURS 10 TIMES.
                       08  E-PRICE   PIC S9(7) COMP.
                       08  E-QTY     PIC S9(7) COMP.
                       08  E-TID     PIC X(5).
           02  I                 PIC S9(4) COMP.
           02  J                 PIC S9(4) COMP.
           02  K                 PIC S9(4) COMP.
           02  R                 PIC S9(4) COMP.
           02  S                 PIC S9(4) COMP.
           02  TOTAL             PIC S9(7) COMP.
           02  ME                PIC S9(4) COMP.
           02  NOW               PIC S9(4) COMP.
           02  IDLE              PIC S9(4) COMP.
           02  NEW-LIST          PIC X.
           02  SEND-TID          PIC X(5).
           02  SEND-OPTION       PIC X(4).
           02  RET-CODE          PIC XX.
           02  ANSWER            PIC X(70).
           02  ED-PRICE          PIC ZZZZ9.99.
           02  ED-QTY            PIC ZZZZZZ9.
           02  ED-VOLUME         PIC ZZZZZZZZ9.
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
           MOVE SPACES TO ANSWER.
           PERFORM FETCH-LIST.
           COMPUTE NOW = MSGH-HH * 60 + MSGH-MM.
           PERFORM CHECK-IDLE VARYING I FROM MEMBERS BY -1
               UNTIL I < 1.
           MOVE ZERO TO ME.
           PERFORM FIND-ME VARYING I FROM 1 BY 1 UNTIL I > MEMBERS.
           IF IN-KIND = 'P'
               PERFORM SEND-PRICE VARYING I FROM MEMBERS BY -1
                   UNTIL I < 1
           ELSE
               IF IN-KIND = 'N'
                   IF ME > 0
                       PERFORM SEND-NOTICE
                   ELSE
                       NEXT SENTENCE
               ELSE
                   PERFORM FROM-TERMINAL.
           PERFORM STORE-LIST.
           GOBACK.

       FETCH-LIST.
           MOVE 'N' TO NEW-LIST.
           MOVE LIST-SIZE TO DATA-LEN.
           MOVE ' KT ' TO SFCW.
           CALL 'COBREENT' USING INTFETCH, SFCW, LIST-KEY,
               LIST-KEY-LEN, WATCH-LIST, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE 'Y' TO NEW-LIST
               MOVE SPACES TO WATCH-LIST
               MOVE ZERO TO MEMBERS.
       STORE-LIST.
           MOVE LIST-SIZE TO DATA-LEN.
           IF NEW-LIST = 'Y'
               MOVE ' CTA' TO SFCW
           ELSE
               MOVE ' CTR' TO SFCW.
           CALL 'COBREENT' USING INTSTORE, SFCW, LIST-KEY,
               LIST-KEY-LEN, WATCH-LIST, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE 12 TO ICOM-RETURN.

      *    AS IN THE CHAT: WHO IS SILENT FOR MAX-IDLE MINUTES HAS TO GO
       CHECK-IDLE.
           COMPUTE IDLE = NOW - MEM-TIME (I).
           IF IDLE < 0
               ADD 1440 TO IDLE.
           IF IDLE NOT < MAX-IDLE AND MEM-TID (I) NOT = MSGH-TID
               MOVE I TO J
               PERFORM REMOVE-MEMBER.
       REMOVE-MEMBER.
           MOVE MEMBER (MEMBERS) TO MEMBER (J).
           MOVE SPACES TO MEMBER (MEMBERS).
           SUBTRACT 1 FROM MEMBERS.
       FIND-ME.
           IF MEM-TID (I) = MSGH-TID
               MOVE I TO ME.

       FROM-TERMINAL.
           IF IN-KIND = 'L'
               MOVE 'YOU HAVE LEFT.  CLEAR = END, ENTER = COME BACK'
                   TO ANSWER
           ELSE
               IF ME = 0
                   PERFORM NEW-MEMBER.
           IF ME > 0
               MOVE NOW TO MEM-TIME (ME)
               IF IN-KIND = 'W'
                   PERFORM WATCH-SYMBOL.
           PERFORM SEND-SCREEN.
           IF IN-KIND = 'L' AND ME > 0
               MOVE ME TO J
               PERFORM REMOVE-MEMBER.
       NEW-MEMBER.
           IF MEMBERS NOT < MAX-MEMBERS
               MOVE 'NO MORE ROOM FOR ANOTHER TERMINAL' TO ANSWER
           ELSE
               ADD 1 TO MEMBERS
               MOVE MEMBERS TO ME
               MOVE SPACES TO MEMBER (ME)
               MOVE MSGH-TID TO MEM-TID (ME)
               MOVE 'AAPL' TO MEM-SYMBOL (ME, 1)
               MOVE 'AMZN' TO MEM-SYMBOL (ME, 2)
               MOVE 'MSFT' TO MEM-SYMBOL (ME, 3)
               MOVE 'NVDA' TO MEM-SYMBOL (ME, 4).
       WATCH-SYMBOL.
           MOVE ZERO TO J, K.
           PERFORM LOOK-AT-SYMBOL VARYING R FROM MAX-SYMBOLS BY -1
               UNTIL R < 1.
           IF J > 0
               MOVE SPACES TO MEM-SYMBOL (ME, J)
               MOVE 'NO LONGER WATCHED' TO ANSWER
           ELSE
               IF K > 0
                   MOVE IN-SYMBOL TO MEM-SYMBOL (ME, K)
                   MOVE 'WATCHED' TO ANSWER
               ELSE
                   MOVE 'THE BOARD IS FULL' TO ANSWER.
       LOOK-AT-SYMBOL.
           IF MEM-SYMBOL (ME, R) = IN-SYMBOL
               MOVE R TO J.
           IF MEM-SYMBOL (ME, R) = SPACES
               MOVE R TO K.

      *    THE WHOLE SCREEN FOR THE TERMINAL THAT ASKED
       SEND-SCREEN.
           MOVE MSGH-TID TO SEND-TID.
           MOVE LOW-VALUES TO SYMBOLIC-MAP.
           IF ME > 0
               PERFORM FILL-SYMBOL VARYING R FROM 1 BY 1
                   UNTIL R > MAX-SYMBOLS
               PERFORM FILL-NOTICE VARYING K FROM 1 BY 1
                   UNTIL K > MAX-NOTICES.
           MOVE ANSWER TO QMSG.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-BOARD, EXCBRD, MCW, SEND-TID.
           MOVE '  N ' TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-NOTICES, EXCNOT, MCW, SEND-TID.
           MOVE '  N ' TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-INPUT, EXCINP, MCW, SEND-TID.
           IF IN-KIND = 'L' OR ME = 0
               MOVE OPT-HOLD TO SEND-OPTION
           ELSE
               MOVE OPT-RELEASE TO SEND-OPTION.
           PERFORM END-MAP.
           PERFORM SEND-IT.
       FILL-SYMBOL.
           IF MEM-SYMBOL (ME, R) NOT = SPACES
               MOVE MEM-SYMBOL (ME, R) TO BOOK-SYMBOL
               PERFORM FILL-ROW.

      *    ONLY ONE ROW, AND ONLY TO THOSE WHO WATCH THE SYMBOL.
      *    FIELDS WITH LOW-VALUES ARE NOT SENT
       SEND-PRICE.
           MOVE ZERO TO J.
           PERFORM FIND-ROW VARYING R FROM 1 BY 1
               UNTIL R > MAX-SYMBOLS.
           IF J > 0
               MOVE J TO R
               MOVE MEM-TID (I) TO SEND-TID
               MOVE LOW-VALUES TO SYMBOLIC-MAP
               MOVE IN-SYMBOL TO BOOK-SYMBOL
               PERFORM FILL-ROW
               MOVE '   D' TO MCW
               CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
                   MAP-BOARD, EXCBRD, MCW, SEND-TID
               PERFORM SEND-UPDATE
               IF RET-CODE NOT = '00'
                   MOVE I TO J
                   PERFORM REMOVE-MEMBER.
       FIND-ROW.
           IF MEM-SYMBOL (I, R) = IN-SYMBOL
               MOVE R TO J.
      *    THE BOOK IS THE TRUTH; THE MESSAGE ONLY SAYS 'LOOK AGAIN'
       FILL-ROW.
           MOVE 'EXCB' TO BOOK-APPL.
           MOVE BOOK-SIZE TO DATA-LEN.
           MOVE ' KT ' TO SFCW.
           CALL 'COBREENT' USING INTFETCH, SFCW, BOOK-KEY,
               BOOK-KEY-LEN, BOOK, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE LOW-VALUES TO BOOK.
           MOVE BOOK-SYMBOL TO BSYM (R).
      *    MMU DOES NOT SEND BLANK FIELDS, THE OLD VALUE WOULD STAY
           MOVE '       -' TO BLAST (R), BBID (R), BASK (R).
           MOVE '      -' TO BBQTY (R), BAQTY (R).
           MOVE '        -' TO BVOL (R).
           IF VOLUME > 0
               COMPUTE ED-PRICE = LAST-PRICE / 100
               MOVE ED-PRICE TO BLAST (R)
               MOVE VOLUME TO ED-VOLUME
               MOVE ED-VOLUME TO BVOL (R).
           IF ENTRIES (1) > 0
               COMPUTE ED-PRICE = E-PRICE (1, 1) / 100
               MOVE ED-PRICE TO BBID (R)
               MOVE 1 TO S
               PERFORM ADD-UP
               MOVE ED-QTY TO BBQTY (R).
           IF ENTRIES (2) > 0
               COMPUTE ED-PRICE = E-PRICE (2, 1) / 100
               MOVE ED-PRICE TO BASK (R)
               MOVE 2 TO S
               PERFORM ADD-UP
               MOVE ED-QTY TO BAQTY (R).

      *    QUANTITY OF ALL ORDERS WITH THE BEST PRICE
       ADD-UP.
           MOVE ZERO TO TOTAL.
           PERFORM ADD-ENTRY VARYING K FROM 1 BY 1
               UNTIL K > ENTRIES (S).
           MOVE TOTAL TO ED-QTY.
       ADD-ENTRY.
           IF E-PRICE (S, K) = E-PRICE (S, 1)
               ADD E-QTY (S, K) TO TOTAL.

       SEND-NOTICE.
           PERFORM MOVE-UP VARYING J FROM 2 BY 1
               UNTIL J > MAX-NOTICES.
           MOVE IN-TEXT TO MEM-NOTICE (ME, MAX-NOTICES).
           MOVE MSGH-TID TO SEND-TID.
           MOVE LOW-VALUES TO SYMBOLIC-MAP.
           PERFORM FILL-NOTICE VARYING K FROM 1 BY 1
               UNTIL K > MAX-NOTICES.
           MOVE '   D' TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-NOTICES, EXCNOT, MCW, SEND-TID.
           PERFORM SEND-UPDATE.
       MOVE-UP.
           COMPUTE K = J - 1.
           MOVE MEM-NOTICE (ME, J) TO MEM-NOTICE (ME, K).
       FILL-NOTICE.
           MOVE MEM-NOTICE (ME, K) TO NLINE (K).

      *    AN UPDATE MUST NOT DISTURB THE INPUT FIELDS (SEE CHTHUB):
      *    NO CURSOR ORDER, WCC WITHOUT KEYBOARD AND MDT BITS
       SEND-UPDATE.
           MOVE OPT-RELEASE TO SEND-OPTION.
           PERFORM END-MAP.
           COMPUTE J = OMSGH-LENGTH - 42.
           IF J > 5 AND J NOT > 3000
               COMPUTE K = J - 1
               IF OUT-CHAR (K) = IC-ORDER
                   COMPUTE K = J - 4
                   MOVE OUT-CHAR (J) TO OUT-CHAR (K)
                   SUBTRACT 4 FROM OMSGH-LENGTH.
           MOVE SPACE TO OUT-CHAR (2).
           PERFORM SEND-IT.
       END-MAP.
           MOVE AREA-SIZE TO OMSGH-LENGTH.
           MOVE SEND-TID TO OMSGH-TID.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPEND, MCB-WORDS (1),
               OUTPUT-MESSAGE, MCW.
       SEND-IT.
           IF MCW-RC = '8' OR MCW-RC = '0'
               CALL 'COBREENT' USING FESENDC, OUTPUT-MESSAGE,
                   RET-CODE, SEND-OPTION
           ELSE
               MOVE '99' TO RET-CODE
               MOVE 12 TO ICOM-RETURN.
