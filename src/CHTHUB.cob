      * COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CHTHUB.
       REMARKS. CHAT DISTRIBUTOR, SUBSYSTEM CODE 'NH', MNCL=1.
           OWNS THE ROOM: WHO IS HERE AND THE LAST LINES, ONE STRING
           IN STORE/FETCH.  ONLY ONE MESSAGE AT A TIME IS PROCESSED,
           SO THE ROOM NEEDS NO LOCK AND ALL SEE THE SAME ORDER.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  MAP-GROUP         PIC X(8)   VALUE 'CHTMAP'.
       77  MAP-TOP           PIC X(8)   VALUE 'CHTTOP'.
       77  MAP-LOG           PIC X(8)   VALUE 'CHTLOG'.
       77  MAP-INPUT         PIC X(8)   VALUE 'CHTINP'.
       77  ROOM-KEY          PIC X(8)   VALUE 'CHATROOM'.
       77  ROOM-KEY-LEN      PIC S9(4)  COMP VALUE +8.
       77  MAX-MEMBERS       PIC S9(4)  COMP VALUE +8.
       77  LOG-LINES         PIC S9(4)  COMP VALUE +17.
       77  ROOM-SIZE         PIC S9(4)  COMP VALUE +1414.
       77  MAX-IDLE          PIC S9(4)  COMP VALUE +30.
       77  AREA-SIZE         PIC S9(4)  COMP VALUE +2642.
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
           04  IN-KIND           PIC X.
           04  IN-NAME           PIC X(8).
           04  IN-TEXT           PIC X(60).
       01  SPA-ADDR          PIC X(4).
       01  SCT-ADDR          PIC X(4).
       01  ICOM-RETURN       PIC S9(7) COMP.
       01  DYNAMIC-WORK-SPACE COPY ICOMDWS.
             04  OUT-CHAR        PIC X OCCURS 2600 TIMES.
           02  FILLER            PIC X(6).
           02  SYMBOLIC-MAP.
      $$COPY CHTMAP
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
           02  ROOM.
               04  MEMBERS       PIC S9(4) COMP.
               04  MEMBER OCCURS 8 TIMES.
                   06  MEM-TID   PIC X(5).
                   06  MEM-NAME  PIC X(8).
                   06  MEM-TIME  PIC S9(4) COMP.
               04  LOG-LINE      PIC X(76) OCCURS 17 TIMES.
           02  I                 PIC S9(4) COMP.
           02  J                 PIC S9(4) COMP.
           02  K                 PIC S9(4) COMP.
           02  ME                PIC S9(4) COMP.
           02  NOW               PIC S9(4) COMP.
           02  IDLE              PIC S9(4) COMP.
           02  NEW-ROOM          PIC X.
           02  SEND-TID          PIC X(5).
           02  MAP-OPTION        PIC X.
           02  SEND-OPTION       PIC X(4).
           02  RET-CODE          PIC XX.
           02  COUNT-2           PIC Z9.
           02  CURSOR-FIELD.
               04  CURSOR-LEN    PIC XX.
               04  CURSOR-REST   PIC X(61).
           02  OLD-NAME          PIC X(8).
           02  NOTICE            PIC X(60).
           02  NEW-LINE.
               04  N-HH          PIC XX.
               04  N-COLON       PIC X.
               04  N-MM          PIC XX.
               04  FILLER        PIC X.
               04  N-NAME        PIC X(8).
               04  FILLER        PIC XX.
               04  N-TEXT        PIC X(60).
               04  N-SYSTEM REDEFINES N-TEXT.
                   06  N-WHAT    PIC X(14).
                   06  N-WHO     PIC X(8).
                   06  FILLER    PIC X(38).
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
           MOVE SPACES TO NOTICE.
           PERFORM FETCH-ROOM.
           COMPUTE NOW = MSGH-HH * 60 + MSGH-MM.
           PERFORM CHECK-IDLE VARYING I FROM MEMBERS BY -1
               UNTIL I < 1.
           MOVE ZERO TO ME.
           PERFORM FIND-ME VARYING I FROM 1 BY 1 UNTIL I > MEMBERS.
           IF IN-KIND = 'L'
               PERFORM LEAVE-ROOM
           ELSE
               PERFORM ENTER-ROOM
               IF ME > 0 AND IN-TEXT NOT = SPACES
                   PERFORM START-LINE
                   MOVE MEM-NAME (ME) TO N-NAME
                   MOVE IN-TEXT TO N-TEXT
                   PERFORM ADD-LINE.
      *    THE SENDER GETS THE WHOLE SCREEN WITH AN EMPTY TEXT FIELD
           MOVE MSGH-TID TO SEND-TID.
           MOVE SPACE TO MAP-OPTION.
           IF ME > 0
               MOVE OPT-RELEASE TO SEND-OPTION
           ELSE
               MOVE OPT-HOLD TO SEND-OPTION.
           PERFORM SEND-SCREEN.
      *    THE OTHERS ONLY GET THE DATA OF THE UPPER TWO MAPS
           MOVE 'D' TO MAP-OPTION.
           MOVE OPT-RELEASE TO SEND-OPTION.
           PERFORM SEND-MEMBER VARYING I FROM MEMBERS BY -1
               UNTIL I < 1.
           PERFORM STORE-ROOM.
           GOBACK.

       FETCH-ROOM.
           MOVE 'N' TO NEW-ROOM.
           MOVE ROOM-SIZE TO DATA-LEN.
      *    K = KEEP THE STORED COPY, T = TRANSIENT
           MOVE ' KT ' TO SFCW.
           CALL 'COBREENT' USING INTFETCH, SFCW, ROOM-KEY,
               ROOM-KEY-LEN, ROOM, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE 'Y' TO NEW-ROOM
               MOVE SPACES TO ROOM
               MOVE ZERO TO MEMBERS.
       STORE-ROOM.
           MOVE ROOM-SIZE TO DATA-LEN.
      *    C = IN CORE, T = TRANSIENT, A = ADD, R = REPLACE
           IF NEW-ROOM = 'Y'
               MOVE ' CTA' TO SFCW
           ELSE
               MOVE ' CTR' TO SFCW.
           CALL 'COBREENT' USING INTSTORE, SFCW, ROOM-KEY,
               ROOM-KEY-LEN, ROOM, DATA-LEN.
           IF SF-RC NOT = '0'
               MOVE 12 TO ICOM-RETURN.

      *    LOGGED OFF WITHOUT PF3: INTERCOMM STILL TAKES THE MESSAGES
      *    AND SHOWS THEM AT THE ALTERNATE TERMINAL.  SO WHO IS SILENT
      *    FOR MAX-IDLE MINUTES HAS TO GO.  ENTER BRINGS HIM BACK
       CHECK-IDLE.
           COMPUTE IDLE = NOW - MEM-TIME (I).
           IF IDLE < 0
               ADD 1440 TO IDLE.
           IF IDLE NOT < MAX-IDLE AND MEM-TID (I) NOT = MSGH-TID
               PERFORM START-LINE
               MOVE '*** GOODBYE' TO N-WHAT
               MOVE MEM-NAME (I) TO N-WHO
               PERFORM ADD-LINE
               MOVE I TO J
               PERFORM REMOVE-MEMBER.
       FIND-ME.
           IF MEM-TID (I) = MSGH-TID
               MOVE I TO ME.
       ENTER-ROOM.
           IF ME > 0
               PERFORM CHANGE-NAME
           ELSE
               IF MEMBERS NOT < MAX-MEMBERS
                   MOVE 'THE ROOM IS FULL' TO NOTICE
               ELSE
                   ADD 1 TO MEMBERS
                   MOVE MEMBERS TO ME
                   MOVE MSGH-TID TO MEM-TID (ME)
                   MOVE IN-NAME TO MEM-NAME (ME)
                   PERFORM DEFAULT-NAME
                   PERFORM START-LINE
                   MOVE '*** WELCOME' TO N-WHAT
                   MOVE MEM-NAME (ME) TO N-WHO
                   PERFORM ADD-LINE.
           IF ME > 0
               MOVE NOW TO MEM-TIME (ME).
       DEFAULT-NAME.
           IF MEM-NAME (ME) = SPACES
               MOVE MSGH-TID TO MEM-NAME (ME).
       CHANGE-NAME.
           IF IN-NAME NOT = SPACES AND IN-NAME NOT = MEM-NAME (ME)
               MOVE MEM-NAME (ME) TO OLD-NAME
               MOVE IN-NAME TO MEM-NAME (ME)
               PERFORM START-LINE
               MOVE OLD-NAME TO N-NAME
               MOVE '*** IS NOW' TO N-WHAT
               MOVE IN-NAME TO N-WHO
               PERFORM ADD-LINE.
       LEAVE-ROOM.
           MOVE 'YOU HAVE LEFT.  CLEAR = END, ENTER = JOIN AGAIN'
               TO NOTICE.
           IF ME > 0
               PERFORM START-LINE
               MOVE '*** GOODBYE' TO N-WHAT
               MOVE MEM-NAME (ME) TO N-WHO
               PERFORM ADD-LINE
               MOVE ME TO J
               PERFORM REMOVE-MEMBER
               MOVE ZERO TO ME.
       REMOVE-MEMBER.
           MOVE MEMBER (MEMBERS) TO MEMBER (J).
           MOVE SPACES TO MEMBER (MEMBERS).
           SUBTRACT 1 FROM MEMBERS.

       START-LINE.
           MOVE SPACES TO NEW-LINE.
           MOVE MSGH-HH TO N-HH.
           MOVE ':' TO N-COLON.
           MOVE MSGH-MM TO N-MM.
       ADD-LINE.
           PERFORM MOVE-UP VARYING J FROM 2 BY 1 UNTIL J > LOG-LINES.
           MOVE NEW-LINE TO LOG-LINE (LOG-LINES).
       MOVE-UP.
           COMPUTE K = J - 1.
           MOVE LOG-LINE (J) TO LOG-LINE (K).

      *    A TERMINAL THAT TAKES NO MORE MESSAGES IS DROPPED.  FROM THE
      *    LAST MEMBER TO THE FIRST: THE GAP IS FILLED FROM THE END
       SEND-MEMBER.
           IF MEM-TID (I) NOT = MSGH-TID
               MOVE MEM-TID (I) TO SEND-TID
               PERFORM SEND-SCREEN
               IF RET-CODE NOT = '00'
                   MOVE I TO J
                   PERFORM REMOVE-MEMBER.

       SEND-SCREEN.
           MOVE LOW-VALUES TO SYMBOLIC-MAP.
           MOVE MEMBERS TO COUNT-2.
           MOVE COUNT-2 TO TCOUNT.
           PERFORM FILL-LINE VARYING J FROM 1 BY 1
               UNTIL J > LOG-LINES.
           MOVE SPACES TO MCW.
           MOVE MAP-OPTION TO MCW-4.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-TOP, CHTTOP, MCW, SEND-TID.
           MOVE '  N ' TO MCW.
           MOVE MAP-OPTION TO MCW-4.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-LOG, CHTLOG, MCW, SEND-TID.
           IF MAP-OPTION = SPACE
               PERFORM ADD-INPUT-MAP.
           MOVE AREA-SIZE TO OMSGH-LENGTH.
           MOVE SEND-TID TO OMSGH-TID.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPEND, MCB-WORDS (1),
               OUTPUT-MESSAGE, MCW.
           IF MAP-OPTION = 'D'
               PERFORM KEEP-INPUT.
           IF MCW-RC = '8' OR MCW-RC = '0'
               CALL 'COBREENT' USING FESENDC, OUTPUT-MESSAGE,
                   RET-CODE, SEND-OPTION
           ELSE
               MOVE '99' TO RET-CODE
               MOVE 12 TO ICOM-RETURN.
      *    WITHOUT AN INPUT FIELD MMU ENDS WITH SBA(1,1), IC, ETX.  ONLY
      *    KEEP THE ETX, OR THE CURSOR LEAVES THE TEXT FIELD
       KEEP-INPUT.
           COMPUTE J = OMSGH-LENGTH - 42.
           IF J > 5 AND J NOT > 2600
               COMPUTE K = J - 1
               IF OUT-CHAR (K) = IC-ORDER
                   COMPUTE K = J - 4
                   MOVE OUT-CHAR (J) TO OUT-CHAR (K)
                   SUBTRACT 4 FROM OMSGH-LENGTH.
      *    THE TEXT STARTS WITH COMMAND AND WCC.  WCC BLANK = LEAVE THE
      *    KEYBOARD AND THE MDT BITS OF THE INPUT FIELDS ALONE
           MOVE SPACE TO OUT-CHAR (2).
       FILL-LINE.
           MOVE LOG-LINE (J) TO LLINE (J).
       ADD-INPUT-MAP.
           IF ME > 0
               MOVE MEM-NAME (ME) TO QNAME
           ELSE
               MOVE IN-NAME TO QNAME.
           MOVE NOTICE TO QMSG.
      *    HIGH-VALUES IN THE LENGTH = PUT THE CURSOR HERE
           MOVE HIGH-VALUES TO CURSOR-LEN.
           MOVE LOW-VALUES TO CURSOR-REST.
           MOVE CURSOR-FIELD TO QTEXTF.
           MOVE '  N ' TO MCW.
           CALL 'COBREENT' USING MAPOUT, MCB-WORDS (1), MAP-GROUP,
               MAP-INPUT, CHTINP, MCW, SEND-TID.
