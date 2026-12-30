      * COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. EXCMATCH.
       REMARKS. STOCK EXCHANGE, MATCHING, SUBSYSTEM 'NM', MNCL=1.
           OWNS THE ORDER BOOKS, ONE STORE/FETCH STRING PER SYMBOL.
           BEST PRICE FIRST, THEN FIRST COME FIRST SERVED.  A TRADE
           IS MADE AT THE PRICE OF THE ORDER THAT WAS THERE BEFORE.
           TELLS 'NP' (EXCPRICE) WHO GETS A NOTICE AND WHAT CHANGED.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  BOOK-KEY-LEN      PIC S9(4)  COMP VALUE +12.
       77  BOOK-SIZE         PIC S9(4)  COMP VALUE +272.
       77  MAX-ENTRIES       PIC S9(4)  COMP VALUE +10.
       01  COBREENT-CODES    COPY ICOMSBS.
       LINKAGE SECTION.
       01  INPUT-MESSAGE     COPY ICOMINMG.
           04  IN-KIND           PIC X.
           04  IN-SYMBOL         PIC X(8).
           04  IN-SIDE           PIC 9.
           04  IN-QTY            PIC 9(5).
           04  IN-PRICE          PIC 9(7).
       01  SPA-ADDR          PIC X(4).
       01  SCT-ADDR          PIC X(4).
       01  ICOM-RETURN       PIC S9(7) COMP.
       01  DYNAMIC-WORK-SPACE COPY ICOMDWS.
             04  OUT-KIND        PIC X.
             04  OUT-SYMBOL      PIC X(8).
             04  OUT-TEXT        PIC X(60).
             04  FILLER          PIC X.
           02  SFCW-WORD         PIC S9(7) COMP SYNC.
           02  SFCW REDEFINES SFCW-WORD.
               04  SF-RC         PIC X.
               04  FILLER        PIC X(3).
           02  DATA-LEN          PIC S9(4) COMP SYNC.
           02  BOOK-KEY.
               04  BOOK-APPL     PIC X(4).
               04  BOOK-SYMBOL   PIC X(8).
      *    SIDE 1 = BUYERS (HIGHEST FIRST), 2 = SELLERS (LOWEST FIRST)
           02  BOOK.
               04  LAST-PRICE    PIC S9(7) COMP.
               04  VOLUME        PIC S9(9) COMP.
               04  BOOK-SIDE OCCURS 2 TIMES.
                   06  ENTRIES   PIC S9(4) COMP.
                   06  ENTRY-ROW OCCURS 10 TIMES.
                       08  E-PRICE   PIC S9(7) COMP.
                       08  E-QTY     PIC S9(7) COMP.
                       08  E-TID     PIC X(5).
           02  NEW-BOOK          PIC X.
           02  MINE              PIC S9(4) COMP.
           02  OTHER             PIC S9(4) COMP.
           02  REST              PIC S9(7) COMP.
           02  DEAL-QTY          PIC S9(7) COMP.
           02  DEAL-PRICE        PIC S9(7) COMP.
           02  MY-LIMIT          PIC S9(7) COMP.
           02  CANCELLED         PIC S9(4) COMP.
           02  I                 PIC S9(4) COMP.
           02  J                 PIC S9(4) COMP.
           02  K                 PIC S9(4) COMP.
           02  S                 PIC S9(4) COMP.
           02  DONE-FLAG         PIC X.
           02  RET-CODE          PIC XX.
           02  NOTICE-COUNT      PIC S9(4) COMP.
           02  NOTICE-ROW OCCURS 32 TIMES.
               04  NOTICE-TID    PIC X(5).
               04  NOTICE-TEXT   PIC X(60).
           02  NOTICE.
               04  N-HH          PIC XX.
               04  N-COLON       PIC X.
               04  N-MM          PIC XX.
               04  FILLER        PIC X.
               04  N-WHAT        PIC X(12).
               04  N-QTY         PIC ZZZZ9.
               04  FILLER        PIC X.
               04  N-SYMBOL      PIC X(8).
               04  N-AT          PIC X(3).
               04  N-PRICE       PIC ZZZZ9.99.
               04  FILLER        PIC X(17).
       PROCEDURE DIVISION USING INPUT-MESSAGE
                                SPA-ADDR
                                SCT-ADDR
                                ICOM-RETURN
                                DYNAMIC-WORK-SPACE.
       MAIN-LINE.
           MOVE ZERO TO ICOM-RETURN, NOTICE-COUNT.
           MOVE MESSG-HDR TO OMESSG-HDR.
           MOVE MSGH-RSCH TO OMSGH-SSCH.
           MOVE MSGH-RSC TO OMSGH-SSC.
           PERFORM FETCH-BOOK.
           IF IN-KIND = 'C'
               PERFORM CANCEL-ORDERS
           ELSE
               PERFORM NEW-ORDER.
      *    FIRST KEEP THE BOOK, THEN TELL: NOBODY HEARS OF A TRADE
      *    THAT IS NOT IN THE BOOK
           PERFORM STORE-BOOK.
           IF SF-RC = '0'
               PERFORM SEND-NOTICE VARYING I FROM 1 BY 1
                   UNTIL I > NOTICE-COUNT
               MOVE 'P' TO OUT-KIND
               MOVE SPACES TO OUT-TEXT
               PERFORM QUEUE-MESSAGE
           ELSE
               MOVE 12 TO ICOM-RETURN.
           GOBACK.

       FETCH-BOOK.
           MOVE 'EXCB' TO BOOK-APPL.
           MOVE IN-SYMBOL TO BOOK-SYMBOL.
           MOVE 'N' TO NEW-BOOK.
           MOVE BOOK-SIZE TO DATA-LEN.
           MOVE ' KT ' TO SFCW.
           CALL 'COBREENT' USING INTFETCH, SFCW, BOOK-KEY,
               BOOK-KEY-LEN, BOOK, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE 'Y' TO NEW-BOOK
               MOVE LOW-VALUES TO BOOK.
       STORE-BOOK.
           MOVE BOOK-SIZE TO DATA-LEN.
           IF NEW-BOOK = 'Y'
               MOVE ' CTA' TO SFCW
           ELSE
               MOVE ' CTR' TO SFCW.
           CALL 'COBREENT' USING INTSTORE, SFCW, BOOK-KEY,
               BOOK-KEY-LEN, BOOK, DATA-LEN.

       NEW-ORDER.
           MOVE IN-SIDE TO MINE.
           COMPUTE OTHER = 3 - MINE.
           MOVE IN-QTY TO REST.
           MOVE IN-PRICE TO MY-LIMIT.
           MOVE 'N' TO DONE-FLAG.
           PERFORM TRY-TO-TRADE UNTIL DONE-FLAG = 'Y'.
           IF REST > 0
               IF ENTRIES (MINE) NOT < MAX-ENTRIES
                   MOVE 'BOOK FULL' TO OUT-TEXT
                   PERFORM NOTICE-ABOUT-REST
               ELSE
                   PERFORM ENTER-IN-BOOK
                   IF MINE = 1
                       MOVE 'OPEN: BUY' TO OUT-TEXT
                       PERFORM NOTICE-ABOUT-REST
                   ELSE
                       MOVE 'OPEN: SELL' TO OUT-TEXT
                       PERFORM NOTICE-ABOUT-REST.
       NOTICE-ABOUT-REST.
           MOVE REST TO DEAL-QTY.
           MOVE MY-LIMIT TO DEAL-PRICE.
           PERFORM START-NOTICE.
           MOVE MSGH-TID TO NOTICE-TID (NOTICE-COUNT).

       TRY-TO-TRADE.
           IF REST = 0 OR ENTRIES (OTHER) = 0
               MOVE 'Y' TO DONE-FLAG
           ELSE
               IF (MINE = 1 AND E-PRICE (OTHER, 1) > MY-LIMIT) OR
                  (MINE = 2 AND E-PRICE (OTHER, 1) < MY-LIMIT)
                   MOVE 'Y' TO DONE-FLAG
               ELSE
                   PERFORM TRADE.
       TRADE.
           MOVE E-PRICE (OTHER, 1) TO DEAL-PRICE.
           MOVE E-QTY (OTHER, 1) TO DEAL-QTY.
           IF DEAL-QTY > REST
               MOVE REST TO DEAL-QTY.
           SUBTRACT DEAL-QTY FROM REST.
           SUBTRACT DEAL-QTY FROM E-QTY (OTHER, 1).
           ADD DEAL-QTY TO VOLUME.
           MOVE DEAL-PRICE TO LAST-PRICE.
           IF MINE = 1
               MOVE 'BOUGHT' TO OUT-TEXT
           ELSE
               MOVE 'SOLD' TO OUT-TEXT.
           PERFORM START-NOTICE.
           MOVE MSGH-TID TO NOTICE-TID (NOTICE-COUNT).
           IF MINE = 1
               MOVE 'SOLD' TO OUT-TEXT
           ELSE
               MOVE 'BOUGHT' TO OUT-TEXT.
           PERFORM START-NOTICE.
           MOVE E-TID (OTHER, 1) TO NOTICE-TID (NOTICE-COUNT).
           IF E-QTY (OTHER, 1) = 0
               MOVE OTHER TO S
               MOVE 1 TO J
               PERFORM REMOVE-ENTRY.
       START-NOTICE.
           MOVE SPACES TO NOTICE.
           MOVE MSGH-HH TO N-HH.
           MOVE ':' TO N-COLON.
           MOVE MSGH-MM TO N-MM.
           MOVE OUT-TEXT TO N-WHAT.
           MOVE DEAL-QTY TO N-QTY.
           MOVE IN-SYMBOL TO N-SYMBOL.
           MOVE 'AT' TO N-AT.
           COMPUTE N-PRICE = DEAL-PRICE / 100.
           ADD 1 TO NOTICE-COUNT.
           MOVE NOTICE TO NOTICE-TEXT (NOTICE-COUNT).

      *    BEHIND ALL ORDERS WITH THE SAME OR A BETTER PRICE
       ENTER-IN-BOOK.
           ADD 1 TO ENTRIES (MINE).
           MOVE ENTRIES (MINE) TO I.
           MOVE 'N' TO DONE-FLAG.
           PERFORM FIND-PLACE UNTIL DONE-FLAG = 'Y'.
           MOVE MY-LIMIT TO E-PRICE (MINE, I).
           MOVE REST TO E-QTY (MINE, I).
           MOVE MSGH-TID TO E-TID (MINE, I).
       FIND-PLACE.
           COMPUTE K = I - 1.
           IF K = 0
               MOVE 'Y' TO DONE-FLAG
           ELSE
               IF (MINE = 1 AND E-PRICE (MINE, K) < MY-LIMIT) OR
                  (MINE = 2 AND E-PRICE (MINE, K) > MY-LIMIT)
                   MOVE ENTRY-ROW (MINE, K) TO ENTRY-ROW (MINE, I)
                   MOVE K TO I
               ELSE
                   MOVE 'Y' TO DONE-FLAG.
       REMOVE-ENTRY.
           PERFORM CLOSE-GAP VARYING K FROM J BY 1
               UNTIL K NOT < ENTRIES (S).
           MOVE ENTRIES (S) TO K.
           MOVE LOW-VALUES TO ENTRY-ROW (S, K).
           SUBTRACT 1 FROM ENTRIES (S).
       CLOSE-GAP.
           COMPUTE I = K + 1.
           MOVE ENTRY-ROW (S, I) TO ENTRY-ROW (S, K).

       CANCEL-ORDERS.
           MOVE ZERO TO CANCELLED.
           MOVE 1 TO S.
           PERFORM CANCEL-ENTRY VARYING J FROM ENTRIES (1) BY -1
               UNTIL J < 1.
           MOVE 2 TO S.
           PERFORM CANCEL-ENTRY VARYING J FROM ENTRIES (2) BY -1
               UNTIL J < 1.
           IF CANCELLED = 0
               MOVE ZERO TO DEAL-QTY, DEAL-PRICE
               MOVE 'NOTHING OPEN' TO OUT-TEXT
               PERFORM START-NOTICE
               MOVE MSGH-TID TO NOTICE-TID (NOTICE-COUNT).
       CANCEL-ENTRY.
           IF E-TID (S, J) = MSGH-TID
               ADD 1 TO CANCELLED
               MOVE E-QTY (S, J) TO DEAL-QTY
               MOVE E-PRICE (S, J) TO DEAL-PRICE
               MOVE 'CANCELLED' TO OUT-TEXT
               PERFORM START-NOTICE
               MOVE MSGH-TID TO NOTICE-TID (NOTICE-COUNT)
               PERFORM REMOVE-ENTRY.

       SEND-NOTICE.
           MOVE 'N' TO OUT-KIND.
           MOVE NOTICE-TID (I) TO OMSGH-TID.
           MOVE NOTICE-TEXT (I) TO OUT-TEXT.
           PERFORM QUEUE-MESSAGE.
       QUEUE-MESSAGE.
           MOVE IN-SYMBOL TO OUT-SYMBOL.
           MOVE 'N' TO OMSGH-RSCH.
           MOVE 'P' TO OMSGH-RSC.
           MOVE 'M' TO OMSGH-VMI.
           MOVE '2' TO OMSGH-QPR.
           MOVE 111 TO OMSGH-LENGTH.
           CALL 'COBREENT' USING COBPUT, OUTPUT-MESSAGE, RET-CODE.
           IF RET-CODE NOT = '00'
               MOVE 12 TO ICOM-RETURN.
