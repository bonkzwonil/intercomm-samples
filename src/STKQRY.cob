      * COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STKQRY.
       REMARKS. STOCK SYMBOL SEARCH, VERB STKQ, SUBSYSTEM CODE 'NQ'.
           ONE INPUT MESSAGE = ONE SCREEN.  THE KSDS IS READ FROM THE
           START; EVERY RECORD THAT CONTAINS THE SEARCH TEXT IS A HIT.
           ALL VARIABLES LIVE IN THE DYNAMIC WORK SPACE (LINKAGE
           SECTION): WORKING-STORAGE IS SHARED AND NEVER CHANGED.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  DD-STOCKS         PIC X(8)   VALUE 'STOCKS'.
       77  MAP-GROUP         PIC X(8)   VALUE 'STKMAP'.
       77  MAP-NAME          PIC X(8)   VALUE 'STKSCR'.
       77  PAGE-ROWS         PIC S9(4)  COMP VALUE +15.
       77  REC-SIZE          PIC S9(4)  COMP VALUE +48.
       01  COBREENT-CODES    COPY ICOMSBS.
       LINKAGE SECTION.
       01  INPUT-MESSAGE     COPY ICOMINMG.
           04  FILLER            PIC X(100).
       01  SPA-ADDR          PIC X(4).
       01  SCT-ADDR          PIC X(4).
       01  ICOM-RETURN       PIC S9(7) COMP.
       01  DYNAMIC-WORK-SPACE COPY ICOMDWS.
             04  FILLER          PIC X(6).
           02  SYMBOLIC-MAP.
      $$COPY STKMAP
           02  MCW-WORD          PIC S9(7) COMP SYNC.
           02  MCW REDEFINES MCW-WORD.
               04  MCW-RC        PIC X.
               04  FILLER        PIC X(3).
           02  MCB-WORDS         PIC S9(7) COMP SYNC OCCURS 12 TIMES.
           02  FHCW-WORD         PIC S9(7) COMP SYNC.
           02  FHCW REDEFINES FHCW-WORD.
               04  FH-RC         PIC X.
                   88  FH-OK         VALUE '0'.
                   88  FH-END        VALUE '2'.
               04  FILLER        PIC X(3).
           02  EXTDSCT-WORDS     PIC S9(7) COMP SYNC OCCURS 12 TIMES.
           02  REL-WORD          PIC S9(7) COMP SYNC.
           02  REL-FHCW REDEFINES REL-WORD PIC X(4).
           02  STOCK-RECORD.
               04  STK-SYMBOL    PIC X(8).
               04  STK-NAME      PIC X(40).
           02  STOCK-CHARS REDEFINES STOCK-RECORD.
               04  STK-CHAR      PIC X OCCURS 48 TIMES.
           02  START-KEY         PIC X(8).
           02  FILE-NAME         PIC X(8).
           02  QUERY.
               04  QUERY-CHAR    PIC X OCCURS 20 TIMES.
           02  QUERY-LEN         PIC S9(4) COMP.
           02  LAST-POS          PIC S9(4) COMP.
           02  I                 PIC S9(4) COMP.
           02  J                 PIC S9(4) COMP.
           02  K                 PIC S9(4) COMP.
           02  HITS              PIC S9(4) COMP.
           02  FIRST-HIT         PIC S9(4) COMP.
           02  LAST-HIT          PIC S9(4) COMP.
           02  ROW               PIC S9(4) COMP.
           02  AID-KEY           PIC X.
               88  PF7-KEY           VALUE '7'.
               88  PF8-KEY           VALUE '8'.
           02  HIT-FLAG          PIC X.
               88  IS-HIT            VALUE 'Y'.
           02  FROM-NUM          PIC 9(4).
           02  HIT-MESSAGE.
               04  M-FIRST       PIC ZZZ9.
               04  M-TO          PIC X(4).
               04  M-LAST        PIC ZZZ9.
               04  M-OF          PIC X(4).
               04  M-HITS        PIC ZZZ9.
               04  M-TEXT        PIC X(20).
           02  ERROR-MESSAGE-LINE REDEFINES HIT-MESSAGE.
               04  E-TEXT        PIC X(25).
               04  E-CODE        PIC X.
               04  FILLER        PIC X(14).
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
           PERFORM READ-SCREEN.
           MOVE LOW-VALUES TO STKSCR.
           MOVE SPACES TO HIT-MESSAGE.
           MOVE ZERO TO HITS.
           PERFORM SEARCH-FILE THRU SEARCH-EXIT.
      *    PAGED PAST THE END: GO BACK TO THE LAST PAGE, READ AGAIN
           IF FH-END AND HITS > 0 AND FIRST-HIT > HITS
               COMPUTE K = (HITS - 1) / PAGE-ROWS
               COMPUTE FIRST-HIT = K * PAGE-ROWS + 1
               COMPUTE LAST-HIT = FIRST-HIT + PAGE-ROWS - 1
               MOVE ZERO TO HITS
               PERFORM SEARCH-FILE THRU SEARCH-EXIT.
           IF FH-END
               PERFORM BUILD-MESSAGE.
           PERFORM SEND-SCREEN.
           GOBACK.

       READ-SCREEN.
           MOVE LOW-VALUES TO STKSCR.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPIN, MCB-WORDS (1), MAP-GROUP,
               MAP-NAME, INPUT-MESSAGE, MCW, STKSCR.
           MOVE QAID TO AID-KEY.
           MOVE QTEXT TO QUERY.
           EXAMINE QUERY REPLACING ALL LOW-VALUE BY SPACE.
           EXAMINE QPREV REPLACING ALL LOW-VALUE BY SPACE.
           MOVE 1 TO FIRST-HIT.
           IF QFROM IS NUMERIC AND QUERY = QPREV
               MOVE QFROM TO FROM-NUM
               MOVE FROM-NUM TO FIRST-HIT
               IF PF8-KEY
                   ADD PAGE-ROWS TO FIRST-HIT
               ELSE
                   IF PF7-KEY AND FIRST-HIT > PAGE-ROWS
                       SUBTRACT PAGE-ROWS FROM FIRST-HIT
                   ELSE
                       MOVE 1 TO FIRST-HIT.
           COMPUTE LAST-HIT = FIRST-HIT + PAGE-ROWS - 1.
           MOVE 20 TO QUERY-LEN.
           PERFORM SHORTEN-QUERY UNTIL QUERY-LEN = 0
               OR QUERY-CHAR (QUERY-LEN) NOT = SPACE.
           COMPUTE LAST-POS = REC-SIZE - QUERY-LEN + 1.
       SHORTEN-QUERY.
           SUBTRACT 1 FROM QUERY-LEN.

       SEARCH-FILE.
           MOVE LOW-VALUES TO START-KEY.
           MOVE DD-STOCKS TO FILE-NAME.
           MOVE SPACES TO FHCW.
           CALL 'COBREENT' USING FH-SELECT, EXTDSCT-WORDS (1), FHCW,
               FILE-NAME.
           IF NOT FH-OK
               MOVE 'FILE SELECT FAILED, CODE' TO E-TEXT
               MOVE FH-RC TO E-CODE
               GO TO SEARCH-EXIT.
      *    S = GO ON SEQUENTIALLY FROM HERE, F = FULL KEY, FIRST >=
           MOVE ' SF ' TO FHCW.
           CALL 'COBREENT' USING FH-GETV, EXTDSCT-WORDS (1), FHCW,
               STOCK-RECORD, START-KEY.
           PERFORM CHECK-RECORD UNTIL NOT FH-OK.
           IF NOT FH-END
               MOVE 'FILE READ FAILED, CODE' TO E-TEXT
               MOVE FH-RC TO E-CODE.
           MOVE SPACES TO REL-FHCW.
           CALL 'COBREENT' USING FH-RELEASE, EXTDSCT-WORDS (1),
               REL-FHCW.
       SEARCH-EXIT.
           EXIT.

       CHECK-RECORD.
           MOVE 'N' TO HIT-FLAG.
           IF QUERY-LEN = 0
               MOVE 'Y' TO HIT-FLAG
           ELSE
               PERFORM CHECK-POSITION VARYING I FROM 1 BY 1
                   UNTIL IS-HIT OR I > LAST-POS.
           IF IS-HIT
               ADD 1 TO HITS
               IF HITS NOT < FIRST-HIT AND HITS NOT > LAST-HIT
                   COMPUTE ROW = HITS - FIRST-HIT + 1
                   MOVE STK-SYMBOL TO RSYM (ROW)
                   MOVE STK-NAME TO RNAME (ROW).
           MOVE SPACES TO FHCW.
           CALL 'COBREENT' USING FH-GETV, EXTDSCT-WORDS (1), FHCW,
               STOCK-RECORD.
       CHECK-POSITION.
           MOVE I TO K.
           MOVE 1 TO J.
           PERFORM NEXT-CHAR UNTIL J > QUERY-LEN
               OR STK-CHAR (K) NOT = QUERY-CHAR (J).
           IF J > QUERY-LEN
               MOVE 'Y' TO HIT-FLAG.
       NEXT-CHAR.
           ADD 1 TO J.
           ADD 1 TO K.

       BUILD-MESSAGE.
           IF LAST-HIT > HITS
               MOVE HITS TO LAST-HIT.
           IF HITS = 0
               MOVE 'NOTHING FOUND' TO HIT-MESSAGE
           ELSE
               MOVE FIRST-HIT TO M-FIRST
               MOVE ' TO ' TO M-TO
               MOVE LAST-HIT TO M-LAST
               MOVE ' OF ' TO M-OF
               MOVE HITS TO M-HITS.

       SEND-SCREEN.
           MOVE QUERY TO QTEXT.
           MOVE QUERY TO QPREV.
           MOVE FIRST-HIT TO FROM-NUM.
           MOVE FROM-NUM TO QFROM.
           MOVE HIT-MESSAGE TO QMSG.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-NAME, STKSCR, MCW, OMSGH-TID.
           IF MCW-RC = '0'
               MOVE ' Q  ' TO MCW
               CALL 'COBREENT' USING MAPEND, MCB-WORDS (1),
                   OUTPUT-MESSAGE, MCW
               IF MCW-RC = '8'
                   NEXT SENTENCE
               ELSE
                   MOVE 12 TO ICOM-RETURN
           ELSE
               MOVE 12 TO ICOM-RETURN.
