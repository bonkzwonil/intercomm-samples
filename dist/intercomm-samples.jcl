//INSTALL  JOB (1),'INTERCOMM SAMPLES',CLASS=A,MSGCLASS=A,
//  USER=HERC01,PASSWORD=CUL8TR,
//  MSGLEVEL=(1,1),REGION=8192K,TIME=(5,0)
//* BUILDS THE SAMPLE APPLICATIONS FROM THE LIBRARY INT.SYMSTK.
//* INT.SYMSTK WITH DISP=SHR ONLY: AFTER RECEIVE THE TSO SESSION STILL
//* HOLDS IT
//* EVERY STEP SHOULD END WITH 0000 OR 0004.  INTERCOMM MUST BE DOWN.
//*
//DELLIB   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE INT.SYMSTK
  SET MAXCC = 0
/*
//ALLOCLIB EXEC PGM=IEFBR14
//SYM      DD DSN=INT.SYMSTK,DISP=(,CATLG),UNIT=SYSDA,VOL=SER=INT001,
//            SPACE=(TRK,(15,15,10)),
//            DCB=(DSORG=PO,RECFM=FB,LRECL=80,BLKSIZE=6160)
//SOURCE   EXEC PGM=IEBUPDTE,PARM=NEW
//SYSPRINT DD SYSOUT=*
//SYSUT2   DD DSN=INT.SYMSTK,DISP=OLD
//SYSIN    DD DATA,DLM='@@'
./ ADD NAME=AWKRUN
# START JOB: TK5'S PROCEDURE ICOMEXEC AS IN-STREAM PROCEDURE, WITH OUR
# LOAD LIBRARY IN FRONT, OUR FILE, AND WITHOUT A LOG
BEGIN {
  print "//INTERCOM JOB (1),'INTERCOMM SAMPLES',CLASS=A,MSGCLASS=A,"
  print "//  MSGLEVEL=(1,1),TIME=1440"
}
{ l = substr($0, 1, 71); name = $1 }
substr(l, 1, 3) == "//*" { next }
name == "//LOGPRINT" { over = 1 }
over { next }
substr(l, 3, 1) != " " { skip = 0 }
skip { next }
name == "//INTERLOG" {
  print "//* THE LOG IS ONLY FOR A RESTART, AND OUR SUBSYSTEMS HAVE"
  print "//* RESTART=NO.  A FULL LOG WOULD STOP ALL TERMINALS"
  print "//INTERLOG DD DUMMY,DCB=(DSORG=PS,BLKSIZE=4100,RECFM=VB,LRECL=4096)"
  skip = 1; n++; next
}
name == "//STEPLIB" {
  print "//STEPLIB  DD DSN=INT.MODSTK,DISP=SHR"
  sub(/STEPLIB/, "       ", l); n++
}
name == "//PMISTOP" {
  print "//* USER FILES BEFORE PMISTOP: THE FILE HANDLER LOOKS NO FURTHER"
  print "//STOCKS   DD DSN=INT.STOCKS,DISP=SHR,AMP=(AMORG,'RECFM=F')"
  print l
  print "//* LINKS LOADED PROGRAMS TO THE RUNNING SYSTEM"
  print "//DYNLLIB  DD DSN=INT.MODSTK,DISP=SHR"
  n++; next
}
{ print l }
END {
  print "//         PEND"
  print "//RUN      EXEC ICOMEXEC,IPROG=ICOMSTK,IREGSIZ=8192K"
  if (n != 3) exit 8
}
./ ADD NAME=AWKVTT
# NETWORK TABLE: TAKES THE ALTERNATE TERMINAL (ALT=) AWAY FROM LU0C1
# TO LU0C6.  OUTPUT FOR A TERMINAL THAT LOGGED OFF MUST NOT APPEAR ON
# ANOTHER ONE.  COLUMN 72 HOLDS THE CONTINUATION MARK
{ l = substr($0, 1, 71); c = substr($0, 72, 1) }
/ LUNIT NAME=LU0C[1-6],/ { n += sub(/ALT=LU0C[0-6],/, "", l) }
{ printf "%-71s%s\n", l, c }
END { if (n != 6) exit 8 }
./ ADD NAME=CHTFRONT
      * COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CHTFRONT.
       REMARKS. CHAT, VERB CHAT, SUBSYSTEM CODE 'NC'.
           READS THE SCREEN AND QUEUES A SHORT MESSAGE FOR SUBSYSTEM
           'NH' (CHTHUB).  IT NEVER ANSWERS THE TERMINAL ITSELF.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  MAP-GROUP         PIC X(8)   VALUE 'CHTMAP'.
       77  MAP-INPUT         PIC X(8)   VALUE 'CHTINP'.
       01  COBREENT-CODES    COPY ICOMSBS.
       LINKAGE SECTION.
       01  INPUT-MESSAGE     COPY ICOMINMG.
           04  FILLER            PIC X(100).
       01  SPA-ADDR          PIC X(4).
       01  SCT-ADDR          PIC X(4).
       01  ICOM-RETURN       PIC S9(7) COMP.
       01  DYNAMIC-WORK-SPACE COPY ICOMDWS.
      *      THE MESSAGE FOR CHTHUB; SAME FIELDS THERE
             04  OUT-KIND        PIC X.
             04  OUT-NAME        PIC X(8).
             04  OUT-TEXT        PIC X(60).
             04  FILLER          PIC X(1).
           02  SYMBOLIC-MAP.
      $$COPY CHTMAP
           02  MCW-WORD          PIC S9(7) COMP SYNC.
           02  MCW REDEFINES MCW-WORD PIC X(4).
           02  MCB-WORDS         PIC S9(7) COMP SYNC OCCURS 12 TIMES.
           02  RET-CODE          PIC XX.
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
      *    MAPIN FREES THE INPUT MESSAGE, DO NOT USE IT AFTERWARDS
           MOVE LOW-VALUES TO CHTINP.
           MOVE SPACES TO MCW.
           CALL 'COBREENT' USING MAPIN, MCB-WORDS (1), MAP-GROUP,
               MAP-INPUT, INPUT-MESSAGE, MCW, CHTINP.
           EXAMINE QNAME REPLACING ALL LOW-VALUE BY SPACE.
           EXAMINE QTEXT REPLACING ALL LOW-VALUE BY SPACE.
           MOVE QNAME TO OUT-NAME.
           MOVE QTEXT TO OUT-TEXT.
      *    S = SAY (OR JUST ENTER), L = LEAVE
           MOVE 'S' TO OUT-KIND.
           IF QAID = '3'
               MOVE 'L' TO OUT-KIND.
           MOVE 'N' TO OMSGH-RSCH.
           MOVE 'H' TO OMSGH-RSC.
           MOVE 'M' TO OMSGH-VMI.
           MOVE '2' TO OMSGH-QPR.
           MOVE 111 TO OMSGH-LENGTH.
           CALL 'COBREENT' USING COBPUT, OUTPUT-MESSAGE, RET-CODE.
           IF RET-CODE NOT = '00'
               MOVE 12 TO ICOM-RETURN.
           GOBACK.
./ ADD NAME=CHTHUB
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
./ ADD NAME=EXCFRONT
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
./ ADD NAME=EXCMATCH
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
./ ADD NAME=EXCPRICE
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
./ ADD NAME=ILINKSTK
 INCLUDE SYSLIB(ILBOIDB0)    DISPLAY TO BINARY
 INCLUDE SYSLIB(ILBOWTB0)    TABLE FOR 'IF ... NUMERIC'
./ ADD NAME=INSTALL
//INSTALL  JOB (1),'INTERCOMM SAMPLES',CLASS=A,MSGCLASS=A,
//  MSGLEVEL=(1,1),REGION=8192K,TIME=(5,0)
//* BUILDS THE SAMPLE APPLICATIONS FROM THE LIBRARY INT.SYMSTK.
//* INT.SYMSTK WITH DISP=SHR ONLY: AFTER RECEIVE THE TSO SESSION STILL
//* HOLDS IT
//* EVERY STEP SHOULD END WITH 0000 OR 0004.  INTERCOMM MUST BE DOWN.
//*
//* LOAD LIBRARY.  INTERCOMM'S OWN LIBRARIES STAY AS THEY ARE, EXCEPT
//* FOR THREE NEW MAPS IN INT.SYMMDF, INT.MODMDF AND INT.INTSTOR2
//DEL      EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE INT.MODSTK
  SET MAXCC = 0
/*
//ALLOC    EXEC PGM=IEFBR14
//MOD      DD DSN=INT.MODSTK,DISP=(,CATLG),UNIT=SYSDA,VOL=SER=INT001,
//            SPACE=(CYL,(6,2,10)),DCB=INT.MODREL
//* DEFINE AND LOAD THE KSDS: KEY = SYMBOL (8), DATA = NAME (40)
//DEFINE   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//INT001   DD UNIT=SYSDA,VOL=SER=INT001,DISP=SHR
//SYSIN    DD *
  DELETE INT.STOCKS CLUSTER PURGE
  SET MAXCC = 0
  DEFINE CLUSTER (NAME(INT.STOCKS) VOLUMES(INT001) UNIQUE -
         FILE(INT001) CYLINDERS(1 1) INDEXED KEYS(8 0) -
         RECORDSIZE(48 48) FREESPACE(10 10) SHAREOPTIONS(2 3)) -
       DATA (NAME(INT.STOCKS.DATA)) -
       INDEX (NAME(INT.STOCKS.INDEX))
/*
//CUT      EXEC PGM=IEBGENER,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//SYSUT2   DD DSN=&&STOCKS,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=48,BLKSIZE=4800)
//SYSIN    DD *
  GENERATE MAXFLDS=1
  RECORD FIELD=(48,1,,1)
/*
//SYSUT1   DD DSN=INT.SYMSTK(STOCKS),DISP=SHR
//LOAD     EXEC PGM=IDCAMS,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//IN       DD DSN=&&STOCKS,DISP=(OLD,DELETE)
//OUT      DD DSN=INT.STOCKS,DISP=OLD
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
  PRINT INDATASET(INT.STOCKS) CHARACTER COUNT(5)
  LISTCAT ENT(INT.STOCKS) ALL
/*
//* MAP: SOURCE -> LOAD MODULE -> COBOL COPY BOOK -> ON-LINE MAP FILE
//MAPSRC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DSN=INT.SYMSTK,DISP=SHR
//OUT      DD DSN=INT.SYMMDF,DISP=OLD
//SYSUT3   DD UNIT=SYSDA,SPACE=(TRK,(5,5))
//SYSUT4   DD UNIT=SYSDA,SPACE=(TRK,(5,5))
//SYSIN    DD *
  COPY OUTDD=OUT,INDD=IN
  SELECT MEMBER=((MAPSTK,STKMAP,R),(MAPCHT,CHTMAP,R),(MAPEXC,EXCMAP,R))
/*
//MAPLOAD  EXEC ASMPCL,Q=MDF,NAME=STKMAP,LMOD=STKMAP
//MAPCOPY  EXEC SYMGEN,Q=MDF,LANG=COB,NAME=STKMAP,OLIB='INT.SYMSTK'
//ASM.SYSPUNCH DD DISP=SHR
//CHTLOAD  EXEC ASMPCL,Q=MDF,NAME=CHTMAP,LMOD=CHTMAP
//CHTCOPY  EXEC SYMGEN,Q=MDF,LANG=COB,NAME=CHTMAP,OLIB='INT.SYMSTK'
//ASM.SYSPUNCH DD DISP=SHR
//EXCLOAD  EXEC ASMPCL,Q=MDF,NAME=EXCMAP,LMOD=EXCMAP
//EXCCOPY  EXEC SYMGEN,Q=MDF,LANG=COB,NAME=EXCMAP,OLIB='INT.SYMSTK'
//ASM.SYSPUNCH DD DISP=SHR
//LOADMAPS EXEC PGM=LOADMAPS,REGION=512K,COND=(4,LT)
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//SYSLIB   DD DSN=INT.MODMDF,DISP=SHR
//SYSPRINT DD SYSOUT=*,DCB=BLKSIZE=125
//INTSTOR2 DD DSN=INT.INTSTOR2,DISP=SHR,
//            DCB=(DSORG=DA,OPTCD=EF,LIMCT=3)
//* COPRE COPIES THE MAP INTO THE LINKAGE SECTION, THEN COMPILE + LINK
//COPRE1   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(STKMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB1,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(STKQRY),DISP=SHR
//STKQRY   EXEC COBUPCL,Q=STK,LMOD=STKQRY,COND.COB=(0,NE,COPRE1)
//COB.SYSIN DD DSN=&&COB1,DISP=(OLD,DELETE)
//COPRE2   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(CHTMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB2,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(CHTFRONT),DISP=SHR
//CHTFRONT EXEC COBUPCL,Q=STK,LMOD=CHTFRONT,COND.COB=(0,NE,COPRE2)
//COB.SYSIN DD DSN=&&COB2,DISP=(OLD,DELETE)
//COPRE3   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(CHTMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB3,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(CHTHUB),DISP=SHR
//CHTHUB   EXEC COBUPCL,Q=STK,LMOD=CHTHUB,COND.COB=(0,NE,COPRE3)
//COB.SYSIN DD DSN=&&COB3,DISP=(OLD,DELETE)
//COPRE4   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(EXCMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB4,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(EXCFRONT),DISP=SHR
//EXCFRONT EXEC COBUPCL,Q=STK,LMOD=EXCFRONT,COND.COB=(0,NE,COPRE4)
//COB.SYSIN DD DSN=&&COB4,DISP=(OLD,DELETE)
//COPRE5   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(EXCMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB5,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(EXCMATCH),DISP=SHR
//EXCMATCH EXEC COBUPCL,Q=STK,LMOD=EXCMATCH,COND.COB=(0,NE,COPRE5)
//COB.SYSIN DD DSN=&&COB5,DISP=(OLD,DELETE)
//COPRE6   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(EXCMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB6,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(EXCPRICE),DISP=SHR
//EXCPRICE EXEC COBUPCL,Q=STK,LMOD=EXCPRICE,COND.COB=(0,NE,COPRE6)
//COB.SYSIN DD DSN=&&COB6,DISP=(OLD,DELETE)
//* TABLES WITH OUR VERB AND SUBSYSTEM, THEN A NEW INTERCOMM MODULE
//* NETWORK TABLE AND START JOB: MADE FROM THOSE OF TK5.
//* RETURN CODE 8 = THEY LOOK DIFFERENT FROM WHAT WE EXPECT
//AWKVTT   EXEC PGM=MAWK,PARM='-f PROG IN'
//PROG     DD DSN=INT.SYMSTK(AWKVTT),DISP=SHR
//IN       DD DSN=INT.SYMUSR(VTTK4),DISP=SHR
//STDOUT   DD DSN=INT.SYMSTK(VTTK4),DISP=SHR
//STDERR   DD SYSOUT=*
//SYSIN    DD DUMMY
//AWKRUN   EXEC PGM=MAWK,PARM='-f PROG IN'
//PROG     DD DSN=INT.SYMSTK(AWKRUN),DISP=SHR
//IN       DD DSN=SYS2.PROCLIB(ICOMEXEC),DISP=SHR
//STDOUT   DD DSN=INT.SYMSTK(RUN),DISP=SHR
//STDERR   DD SYSOUT=*
//SYSIN    DD DUMMY
//INTSCT   EXEC ASMPCL,Q=STK,LMOD=INTSCT
//ASM.SYSIN DD DSN=INT.SYMREL(INTSCT),DISP=SHR
//BTVRBTB  EXEC ASMPCL,Q=STK,LMOD=BTVRBTB
//ASM.SYSIN DD DSN=INT.SYMREL(BTVRBTB),DISP=SHR
//VTTK4    EXEC ASMPCL,Q=STK,LMOD=VTTK4
//ASM.SYSIN DD DSN=INT.SYMSTK(VTTK4),DISP=SHR
//ICOMSTK  EXEC LKEDP,Q=STK,LMOD=ICOMSTK,REGION.LKED=1024K,
//         PARM.LKED='XREF,LIST,LET,NCAL,SIZE=(512K,256K)'
//LKED.SYSLIB DD
//         DD
//         DD
//         DD
//         DD DSN=SYS1.COBLIB,DISP=SHR
//         DD DSN=SYS1.PL1LIB,DISP=SHR
//* ILINKSTK: COBOL LIBRARY ROUTINES THAT OUR PROGRAMS CALL BUT TK5'S
//* LIST LACKS.  UNRESOLVED = PROGRAM CHECK AT ADDRESS 4 IN THE PROGRAM
//LKED.SYSLIN DD DSN=INT.SYMINCL(ILINKCR),DISP=SHR
//         DD DSN=INT.SYMSTK(ILINKSTK),DISP=SHR
./ ADD NAME=LICENSE
BSD 2-CLAUSE LICENSE
 
COPYRIGHT (C) 2026, MATHIAS MENZEL-NIELSEN <BONKZWONIL@GMAIL.COM>
 
REDISTRIBUTION AND USE IN SOURCE AND BINARY FORMS, WITH OR WITHOUT
MODIFICATION, ARE PERMITTED PROVIDED THAT THE FOLLOWING CONDITIONS ARE MET:
 
1. REDISTRIBUTIONS OF SOURCE CODE MUST RETAIN THE ABOVE COPYRIGHT NOTICE, THIS
   LIST OF CONDITIONS AND THE FOLLOWING DISCLAIMER.
 
2. REDISTRIBUTIONS IN BINARY FORM MUST REPRODUCE THE ABOVE COPYRIGHT NOTICE,
   THIS LIST OF CONDITIONS AND THE FOLLOWING DISCLAIMER IN THE DOCUMENTATION
   AND/OR OTHER MATERIALS PROVIDED WITH THE DISTRIBUTION.
 
THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
./ ADD NAME=MAPCHT
* COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
*        CHTMAP: THE CHAT SCREEN, STACKED FROM THREE MAPS
*        A NEW LINE ONLY SENDS CHTTOP AND CHTLOG (DATA ONLY) TO THE
*        OTHERS.  CHTINP IS NOT TOUCHED: NOBODY LOSES WHAT HE TYPES.
CHTMAP   MAPGROUP DEVICE=IBM3270,MODE=I/O
CHTTOP   MAP   SIZE=(2,80),START=(1,1)
         FIELD RELPOS=(1,2),INITIAL='CHAT',ATTRIB=PSNMDT
         FIELD RELPOS=(1,34),INITIAL='CHAT ROOM',ATTRIB=PSHSEL
TCOUNT   FIELD RELPOS=(1,58),FORMAT=(2),ATTRIB=PSN
         FIELD RELPOS=(1,61),INITIAL='HERE',ATTRIB=PSN
         FIELD RELPOS=(1,68),INITIAL='INTERCOMM',ATTRIB=PSN
CHTLOG   MAP   SIZE=(17,80),START=(3,1)
         SEGMENT OCCURS=17
LLINE    FIELD RELPOS=(1,2),FORMAT=(76),ATTRIB=PSN
CHTINP   MAP   SIZE=(4,80),START=(21,1)
QAID     FIELD RELPOS=AID
         FIELD RELPOS=(1,2),INITIAL='NAME ===>',ATTRIB=PSN
QNAME    FIELD RELPOS=(1,13),FORMAT=(8),ATTRIB=UANMDT
         FIELD RELPOS=(1,22),INITIAL=' ',ATTRIB=PSN
         FIELD RELPOS=(2,2),INITIAL='TEXT ===>',ATTRIB=PSN
QTEXT    FIELD RELPOS=(2,13),FORMAT=(60),ATTRIB=UANMDT
         FIELD RELPOS=(2,74),INITIAL=' ',ATTRIB=PSN
QMSG     FIELD RELPOS=(3,2),FORMAT=(60),ATTRIB=PSHSEL
         FIELD RELPOS=(4,2),INITIAL='ENTER=SEND PF3=LEAVE, THEN CLEAR',X
               ATTRIB=PSN
         ENDGROUP
         END
./ ADD NAME=MAPEXC
* COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
*        EXCMAP: THE EXCHANGE SCREEN, STACKED FROM THREE MAPS
*        EXCBRD = PRICES, EXCNOT = MESSAGES, EXCINP = THE ORDER.
*        A NEW PRICE ONLY SENDS THE FIELDS OF ONE ROW OF EXCBRD.
EXCMAP   MAPGROUP DEVICE=IBM3270,MODE=I/O
EXCBRD   MAP   SIZE=(11,80),START=(1,1)
         FIELD RELPOS=(1,2),INITIAL='EXCH',ATTRIB=PSNMDT
         FIELD RELPOS=(1,32),INITIAL='STOCK EXCHANGE',ATTRIB=PSHSEL
         FIELD RELPOS=(1,68),INITIAL='INTERCOMM',ATTRIB=PSN
         FIELD RELPOS=(2,2),INITIAL='SYMBOL        LAST',ATTRIB=PSN
         FIELD RELPOS=(2,24),INITIAL='BID QTY       BID',ATTRIB=PSN
         FIELD RELPOS=(2,46),INITIAL='ASK    ASK QTY    VOLUME',       X
               ATTRIB=PSN
         SEGMENT OCCURS=8
BSYM     FIELD RELPOS=(3,2),FORMAT=(8),ATTRIB=PSHSEL
BLAST    FIELD RELPOS=(3,12),FORMAT=(8),ATTRIB=PSHSEL
BBQTY    FIELD RELPOS=(3,24),FORMAT=(7),ATTRIB=PSN
BBID     FIELD RELPOS=(3,33),FORMAT=(8),ATTRIB=PSN
BASK     FIELD RELPOS=(3,42),FORMAT=(8),ATTRIB=PSN
BAQTY    FIELD RELPOS=(3,52),FORMAT=(7),ATTRIB=PSN
BVOL     FIELD RELPOS=(3,61),FORMAT=(9),ATTRIB=PSN
EXCNOT   MAP   SIZE=(6,80),START=(12,1)
         FIELD RELPOS=(1,2),INITIAL='YOUR MESSAGES',ATTRIB=PSN
         SEGMENT OCCURS=5
NLINE    FIELD RELPOS=(2,2),FORMAT=(60),ATTRIB=PSHSEL
EXCINP   MAP   SIZE=(6,80),START=(19,1)
QAID     FIELD RELPOS=AID
         FIELD RELPOS=(1,2),INITIAL='BUY/SELL',ATTRIB=PSN
QSIDE    FIELD RELPOS=(1,12),FORMAT=(1),ATTRIB=UANMDT
         FIELD RELPOS=(1,14),INITIAL='SYMBOL',ATTRIB=PSN
QSYM     FIELD RELPOS=(1,22),FORMAT=(8),ATTRIB=UANMDT
         FIELD RELPOS=(1,31),INITIAL='QUANTITY',ATTRIB=PSN
QQTY     FIELD RELPOS=(1,41),FORMAT=(5),ATTRIB=UANMDT
         FIELD RELPOS=(1,47),INITIAL='LIMIT',ATTRIB=PSN
QPRICE   FIELD RELPOS=(1,54),FORMAT=(8),ATTRIB=UANMDT
         FIELD RELPOS=(1,63),INITIAL=' ',ATTRIB=PSN
QMSG     FIELD RELPOS=(3,2),FORMAT=(70),ATTRIB=PSHSEL
         FIELD RELPOS=(5,2),ATTRIB=PSN,                                X
               INITIAL='ENTER=CHECK ORDER PF5=SEND ORDER PF6=CANCEL MY X
               ORDERS FOR SYMBOL'
         FIELD RELPOS=(6,2),ATTRIB=PSN,                                X
               INITIAL='PF4=WATCH OR UNWATCH SYMBOL PF3=LEAVE, THEN CLEX
               AR'
         ENDGROUP
         END
./ ADD NAME=MAPSTK
* COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
*        STKMAP: THE ONE AND ONLY SCREEN OF THE STOCK SEARCH (MMU MAP)
*        IN AND OUT USE THE SAME MAP.  THE VERB AND THE THREE SAVED
*        FIELDS CARRY MDT, SO THE TERMINAL SENDS THEM BACK EVERY TIME.
STKMAP   MAPGROUP DEVICE=IBM3270,MODE=I/O
STKSCR   MAP   SIZE=(24,80),START=(1,1)
QAID     FIELD RELPOS=AID
         FIELD RELPOS=(1,2),INITIAL='STKQ',ATTRIB=PSNMDT
         FIELD RELPOS=(1,30),INITIAL='STOCK SYMBOL SEARCH',            X
               ATTRIB=PSHSEL
         FIELD RELPOS=(1,68),INITIAL='INTERCOMM',ATTRIB=PSN
         FIELD RELPOS=(3,2),INITIAL='SEARCH ===>',ATTRIB=PSN
QTEXT    FIELD RELPOS=(3,15),FORMAT=(20),ATTRIB=UANMDT
         FIELD RELPOS=(3,36),INITIAL='SYMBOL OR PART OF THE NAME',     X
               ATTRIB=PSN
QPREV    FIELD RELPOS=(4,2),FORMAT=(20),ATTRIB=PSXMDT
QFROM    FIELD RELPOS=(4,23),FORMAT=(4),ATTRIB=PSXMDT
         FIELD RELPOS=(5,2),INITIAL='SYMBOL',ATTRIB=PSN
         FIELD RELPOS=(5,12),INITIAL='COMPANY',ATTRIB=PSN
         SEGMENT OCCURS=15
RSYM     FIELD RELPOS=(6,2),FORMAT=(8),ATTRIB=PSHSEL
RNAME    FIELD RELPOS=(6,12),FORMAT=(40),ATTRIB=PSN
         SEGMENT
QMSG     FIELD RELPOS=(22,2),FORMAT=(60),ATTRIB=PSHSEL
         FIELD RELPOS=(24,2),                                          X
               INITIAL='ENTER=SEARCH PF7=BACK PF8=FORWARD CLEAR=END',  X
               ATTRIB=PSN
         ENDGROUP
         END
./ ADD NAME=README
INTERCOMM SAMPLES
COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN
BSD 2-CLAUSE LICENSE, SEE MEMBER LICENSE
 
THREE SMALL APPLICATIONS FOR INTERCOMM 9.0 ON TK5 (MVS 3.8J):
STOCK SYMBOL SEARCH, CHAT, STOCK EXCHANGE.  COBOL, MMU MAPS, VSAM.
 
INSTALL   IN TSO, WITH A USER THAT MAY WRITE INT.* (HERC01, HERC02):
            SUBMIT 'INT.SYMSTK(INSTALL)'
          EVERY STEP SHOULD END WITH 0000 OR 0004
START     SUBMIT 'INT.SYMSTK(RUN)'
          READY WHEN THE CONSOLE SHOWS   INTERCOMM IS READY
USE       AT THE LOGON SCREEN:  LOGON APPLID=INTERCOM
          PRESS CLEAR, THEN TYPE ONE OF THESE, WITH THE COMMA:
            STKQ,    SEARCH
            CHAT,    CHAT, FOR SEVERAL TERMINALS
            EXCH,    STOCK EXCHANGE, FOR SEVERAL TERMINALS
STOP      ANSWER THE CONSOLE MESSAGE   NN INTVT034R   WITH
            R NN,NRCD
REMOVE    SUBMIT 'INT.SYMSTK(REMOVE)'
 
MEMBERS
  INSTALL REMOVE         JOBS
  RUN                    START JOB, MADE FROM TK5'S ICOMEXEC BY AWKRUN
  STKQRY                 SEARCH, COBOL
  CHTFRONT CHTHUB        CHAT, COBOL
  EXCFRONT EXCMATCH EXCPRICE   EXCHANGE, COBOL
  MAPSTK MAPCHT MAPEXC   SCREEN MAPS
  STKMAP CHTMAP EXCMAP   COPY BOOKS, MADE FROM THE MAPS BY INSTALL
  USRBTVRB USRSCTS       TABLES: VERBS, SUBSYSTEMS
  VTTK4                  NETWORK TABLE, MADE FROM TK5'S VTTK4 BY AWKVTT
  AWKRUN AWKVTT          THE CHANGES, FOR THE PROGRAM MAWK
  ILINKSTK               TWO COBOL ROUTINES FOR THE INTERCOMM MODULE
  STOCKS                 518 SYMBOLS AND COMPANY NAMES
./ ADD NAME=REMOVE
//REMOVE   JOB (1),'INTERCOMM SAMPLES',CLASS=A,MSGCLASS=A,
//  MSGLEVEL=(1,1)
//* DELETES EVERYTHING THAT INSTALL MADE, AND THE LIBRARY INT.SYMSTK.
//* INTERCOMM MUST BE DOWN.  THREE UNUSED MAPS STAY IN INT.INTSTOR2.
//DEL      EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//INT001   DD UNIT=SYSDA,VOL=SER=INT001,DISP=SHR
//SYSIN    DD *
  DELETE INT.STOCKS CLUSTER PURGE FILE(INT001)
  DELETE INT.MODSTK
  DELETE INT.SYMMDF(STKMAP)
  DELETE INT.SYMMDF(CHTMAP)
  DELETE INT.SYMMDF(EXCMAP)
  DELETE INT.MODMDF(STKMAP)
  DELETE INT.MODMDF(CHTMAP)
  DELETE INT.MODMDF(EXCMAP)
  DELETE INT.SYMSTK
/*
./ ADD NAME=STKQRY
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
./ ADD NAME=STOCKS
A       AGILENT TECHNOLOGIES
AAPL    APPLE INC.
ABBV    ABBVIE
ABNB    AIRBNB
ABT     ABBOTT LABORATORIES
ACGL    ARCH CAPITAL GROUP
ACN     ACCENTURE
ADBE    ADOBE INC.
ADI     ANALOG DEVICES
ADM     ARCHER DANIELS MIDLAND
ADP     AUTOMATIC DATA PROCESSING
ADSK    AUTODESK
AEE     AMEREN
AEP     AMERICAN ELECTRIC POWER
AFL     AFLAC
AIG     AMERICAN INTERNATIONAL GROUP
AIZ     ASSURANT
AJG     ARTHUR J. GALLAGHER & CO.
AKAM    AKAMAI TECHNOLOGIES
ALAB    ASTERA LABS
ALB     ALBEMARLE CORPORATION
ALGN    ALIGN TECHNOLOGY
ALL     ALLSTATE
ALLE    ALLEGION
AMAT    APPLIED MATERIALS
AMCR    AMCOR
AMD     ADVANCED MICRO DEVICES
AME     AMETEK
AMGN    AMGEN
AMP     AMERIPRISE FINANCIAL
AMT     AMERICAN TOWER
AMZN    AMAZON
ANET    ARISTA NETWORKS
ANT     ANTHROPIC
AON     AON PLC
AOS     A. O. SMITH
APA     APA CORPORATION
APD     AIR PRODUCTS
APH     AMPHENOL
APO     APOLLO GLOBAL MANAGEMENT
APP     APPLOVIN
APTV    APTIV
ARES    ARES MANAGEMENT
ARM     ARM HOLDINGS
ASML    ASML HOLDING
ATO     ATMOS ENERGY
AVGO    BROADCOM
AVY     AVERY DENNISON
AWK     AMERICAN WATER WORKS
AXON    AXON ENTERPRISE
AXP     AMERICAN EXPRESS
AZO     AUTOZONE
BA      BOEING
BAC     BANK OF AMERICA
BALL    BALL CORPORATION
BAX     BAXTER INTERNATIONAL
BBY     BEST BUY
BDX     BECTON DICKINSON
BE      BLOOM ENERGY
BEN     FRANKLIN RESOURCES
BF.B    BROWN-FORMAN
BG      BUNGE GLOBAL
BIIB    BIOGEN
BKNG    BOOKING HOLDINGS
BKR     BAKER HUGHES
BLK     BLACKROCK
BMY     BRISTOL MYERS SQUIBB
BNY     BNY MELLON
BR      BROADRIDGE FINANCIAL SOLUTIONS
BRK.B   BERKSHIRE HATHAWAY
BRO     BROWN & BROWN
BSX     BOSTON SCIENTIFIC
BX      BLACKSTONE INC.
BXP     BXP, INC.
C       CITIGROUP
CAH     CARDINAL HEALTH
CARR    CARRIER GLOBAL
CASY    CASEY'S
CAT     CATERPILLAR INC.
CB      CHUBB LIMITED
CBOE    CBOE GLOBAL MARKETS
CBRE    CBRE GROUP
CCEP    COCA-COLA EUROPACIFIC PARTNERS
CCI     CROWN CASTLE
CCL     CARNIVAL CORPORATION
CDNS    CADENCE DESIGN SYSTEMS
CDW     CDW CORPORATION
CEG     CONSTELLATION ENERGY
CF      CF INDUSTRIES
CFG     CITIZENS FINANCIAL GROUP
CHD     CHURCH & DWIGHT
CHRW    C.H. ROBINSON
CHTR    CHARTER COMMUNICATIONS
CI      CIGNA
CIEN    CIENA
CINF    CINCINNATI FINANCIAL
CL      COLGATE-PALMOLIVE
CLX     CLOROX
CMCSA   COMCAST
CME     CME GROUP
CMG     CHIPOTLE MEXICAN GRILL
CMI     CUMMINS
CMS     CMS ENERGY
CNC     CENTENE CORPORATION
CNP     CENTERPOINT ENERGY
COF     CAPITAL ONE
COHR    COHERENT CORP.
COIN    COINBASE
COO     COOPER COMPANIES (THE)
COP     CONOCOPHILLIPS
COR     CENCORA
COST    COSTCO
CPAY    CORPAY
CPRT    COPART
CPT     CAMDEN PROPERTY TRUST
CRH     CRH PLC
CRL     CHARLES RIVER LABORATORIES
CRM     SALESFORCE
CRWD    CROWDSTRIKE
CSCO    CISCO
CSGP    COSTAR GROUP
CSX     CSX CORPORATION
CTAS    CINTAS
CTSH    COGNIZANT
CVNA    CARVANA
CVS     CVS HEALTH
CVX     CHEVRON CORPORATION
D       DOMINION ENERGY
DAL     DELTA AIR LINES
DASH    DOORDASH
DD      DUPONT
DDOG    DATADOG
DE      DEERE & COMPANY
DECK    DECKERS BRANDS
DELL    DELL TECHNOLOGIES
DG      DOLLAR GENERAL
DGX     QUEST DIAGNOSTICS
DHI     D. R. HORTON
DHR     DANAHER CORPORATION
DIS     WALT DISNEY COMPANY (THE)
DLR     DIGITAL REALTY
DLTR    DOLLAR TREE
DOC     HEALTHPEAK PROPERTIES
DOV     DOVER CORPORATION
DOW     DOW INC.
DPZ     DOMINO'S
DRI     DARDEN RESTAURANTS
DTE     DTE ENERGY
DUK     DUKE ENERGY
DVA     DAVITA
DVN     DEVON ENERGY
DXCM    DEXCOM
EBAY    EBAY INC.
ECHO    ECHOSTAR
ECL     ECOLAB
ED      CONSOLIDATED EDISON
EFX     EQUIFAX
EG      EVEREST GROUP
EIX     EDISON INTERNATIONAL
EL      ESTEE LAUDER COMPANIES (THE)
ELV     ELEVANCE HEALTH
EME     EMCOR
EMR     EMERSON ELECTRIC
EOG     EOG RESOURCES
EQIX    EQUINIX
EQT     EQT CORPORATION
ERIE    ERIE INDEMNITY
ES      EVERSOURCE ENERGY
ESS     ESSEX PROPERTY TRUST
ETN     EATON CORPORATION
ETR     ENTERGY
EVRG    EVERGY
EW      EDWARDS LIFESCIENCES
EXC     EXELON
EXE     EXPAND ENERGY
EXPD    EXPEDITORS INTERNATIONAL
EXPE    EXPEDIA GROUP
EXR     EXTRA SPACE STORAGE
F       FORD MOTOR COMPANY
FANG    DIAMONDBACK ENERGY
FAST    FASTENAL
FCX     FREEPORT-MCMORAN
FDS     FACTSET
FDX     FEDEX
FDXF    FEDEX FREIGHT
FE      FIRSTENERGY
FER     FERROVIAL
FERG    FERGUSON ENTERPRISES
FFIV    F5, INC.
FICO    FAIR ISAAC
FIS     FIDELITY NATIONAL INFORMATION SERVICES
FISV    FISERV
FITB    FIFTH THIRD BANCORP
FIX     COMFORT SYSTEMS USA
FLEX    FLEX LTD.
FOX     FOX CORPORATION (CLASS B)
FOXA    FOX CORPORATION (CLASS A)
FRT     FEDERAL REALTY INVESTMENT TRUST
FSLR    FIRST SOLAR
FTNT    FORTINET
FTV     FORTIVE
GD      GENERAL DYNAMICS
GDDY    GODADDY
GE      GE AEROSPACE
GEHC    GE HEALTHCARE
GEN     GEN DIGITAL
GEV     GE VERNOVA
GILD    GILEAD SCIENCES
GIS     GENERAL MILLS
GL      GLOBE LIFE
GLW     CORNING INC.
GM      GENERAL MOTORS
GNRC    GENERAC
GOOG    ALPHABET INC. (CLASS C)
GOOGL   ALPHABET INC. (CLASS A)
GPC     GENUINE PARTS COMPANY
GPN     GLOBAL PAYMENTS
GRMN    GARMIN
GS      GOLDMAN SACHS
GWW     W. W. GRAINGER
HAL     HALLIBURTON
HAS     HASBRO
HBAN    HUNTINGTON BANCSHARES
HCA     HCA HEALTHCARE
HD      HOME DEPOT (THE)
HIG     HARTFORD (THE)
HII     HUNTINGTON INGALLS INDUSTRIES
HLT     HILTON WORLDWIDE
HON     HONEYWELL TECHNOLOGIES
HONA    HONEYWELL AEROSPACE
HOOD    ROBINHOOD MARKETS
HPE     HEWLETT PACKARD ENTERPRISE
HPQ     HP INC.
HRL     HORMEL FOODS
HSIC    HENRY SCHEIN
HST     HOST HOTELS & RESORTS
HSY     HERSHEY COMPANY (THE)
HUBB    HUBBELL INCORPORATED
HUM     HUMANA
HWM     HOWMET AEROSPACE
IBKR    INTERACTIVE BROKERS
IBM     IBM
ICE     INTERCONTINENTAL EXCHANGE
IDXX    IDEXX LABORATORIES
IEX     IDEX CORPORATION
IFF     INTERNATIONAL FLAVORS & FRAGRANCES
ILMN    ILLUMINA, INC.
INCY    INCYTE
INTC    INTEL
INTU    INTUIT
INVH    INVITATION HOMES
IP      INTERNATIONAL PAPER
IQV     IQVIA
IR      INGERSOLL RAND
IRM     IRON MOUNTAIN
ISRG    INTUITIVE SURGICAL
IT      GARTNER
ITW     ILLINOIS TOOL WORKS
IVZ     INVESCO
J       JACOBS SOLUTIONS
JBHT    J.B. HUNT
JBL     JABIL
JCI     JOHNSON CONTROLS
JKHY    JACK HENRY & ASSOCIATES
JNJ     JOHNSON & JOHNSON
JPM     JPMORGAN CHASE
KDP     KEURIG DR PEPPER
KEY     KEYCORP
KEYS    KEYSIGHT TECHNOLOGIES
KHC     KRAFT HEINZ
KIM     KIMCO REALTY
KKR     KKR & CO.
KLAC    KLA CORPORATION
KMB     KIMBERLY-CLARK
KMI     KINDER MORGAN
KO      COCA-COLA COMPANY (THE)
KR      KROGER
L       LOEWS CORPORATION
LDOS    LEIDOS
LEN     LENNAR
LH      LABCORP
LHX     L3HARRIS
LII     LENNOX INTERNATIONAL
LIN     LINDE PLC
LITE    LUMENTUM
LLY     LILLY (ELI)
LMT     LOCKHEED MARTIN
LNG     CHENIERE ENERGY
LNT     ALLIANT ENERGY
LOW     LOWE'S
LRCX    LAM RESEARCH
LULU    LULULEMON ATHLETICA
LUV     SOUTHWEST AIRLINES
LVS     LAS VEGAS SANDS
LYB     LYONDELLBASELL
LYV     LIVE NATION ENTERTAINMENT
MA      MASTERCARD
MAA     MID-AMERICA APARTMENT COMMUNITIES
MAR     MARRIOTT INTERNATIONAL
MAS     MASCO
MCD     MCDONALD'S
MCHP    MICROCHIP TECHNOLOGY
MCK     MCKESSON
MCO     MOODY'S CORPORATION
MDLN    MEDLINE INC.
MDLZ    MONDELEZ INTERNATIONAL
MDT     MEDTRONIC
MELI    MERCADO LIBRE
MET     METLIFE
META    META PLATFORMS
MGM     MGM RESORTS
MKC     MCCORMICK & COMPANY
MLM     MARTIN MARIETTA MATERIALS
MMM     3M
MNST    MONSTER BEVERAGE
MO      ALTRIA
MPC     MARATHON PETROLEUM
MPWR    MONOLITHIC POWER SYSTEMS
MRK     MERCK & CO.
MRNA    MODERNA
MRSH    MARSH MCLENNAN
MRVL    MARVELL TECHNOLOGY
MS      MORGAN STANLEY
MSCI    MSCI
MSFT    MICROSOFT
MSI     MOTOROLA SOLUTIONS
MSTR    MICROSTRATEGY
MTB     M&T BANK
MTD     METTLER TOLEDO
MU      MICRON TECHNOLOGY
NBIS    NEBIUS GROUP
NCLH    NORWEGIAN CRUISE LINE HOLDINGS
NDAQ    NASDAQ, INC.
NDSN    NORDSON CORPORATION
NEE     NEXTERA ENERGY
NEM     NEWMONT
NFLX    NETFLIX
NI      NISOURCE
NKE     NIKE, INC.
NOC     NORTHROP GRUMMAN
NOW     SERVICENOW
NRG     NRG ENERGY
NSC     NORFOLK SOUTHERN
NTAP    NETAPP
NTRS    NORTHERN TRUST
NUE     NUCOR
NVDA    NVIDIA
NVR     NVR, INC.
NWS     NEWS CORP (CLASS B)
NWSA    NEWS CORP (CLASS A)
NXPI    NXP SEMICONDUCTORS
O       REALTY INCOME
ODFL    OLD DOMINION
OKE     ONEOK
OKTA    OKTA, INC.
OMC     OMNICOM GROUP
ON      ON SEMICONDUCTOR
ORCL    ORACLE CORPORATION
ORLY    O'REILLY AUTOMOTIVE
OTIS    OTIS WORLDWIDE
OXY     OCCIDENTAL PETROLEUM
P       EVERPURE
PANW    PALO ALTO NETWORKS
PAYX    PAYCHEX
PCAR    PACCAR
PCG     PG&E CORPORATION
PDD     PDD HOLDINGS
PEG     PUBLIC SERVICE ENTERPRISE GROUP
PEP     PEPSICO
PFE     PFIZER
PFG     PRINCIPAL FINANCIAL GROUP
PG      PROCTER & GAMBLE
PGR     PROGRESSIVE CORPORATION
PH      PARKER HANNIFIN
PHM     PULTEGROUP
PKG     PACKAGING CORPORATION OF AMERICA
PLD     PROLOGIS
PLTR    PALANTIR TECHNOLOGIES
PM      PHILIP MORRIS INTERNATIONAL
PNC     PNC FINANCIAL SERVICES
PNR     PENTAIR
PNW     PINNACLE WEST CAPITAL
PODD    INSULET CORPORATION
PPG     PPG INDUSTRIES
PPL     PPL CORPORATION
PRU     PRUDENTIAL FINANCIAL
PSA     PUBLIC STORAGE
PSX     PHILLIPS 66
PTC     PTC INC.
PWR     QUANTA SERVICES
PYPL    PAYPAL
Q       QNITY ELECTRONICS
QCOM    QUALCOMM
RCL     ROYAL CARIBBEAN GROUP
RDDT    REDDIT
REG     REGENCY CENTERS
REGN    REGENERON PHARMACEUTICALS
RF      REGIONS FINANCIAL CORPORATION
RJF     RAYMOND JAMES FINANCIAL
RKLB    ROCKET LAB
RKT     ROCKET COMPANIES
RL      RALPH LAUREN CORPORATION
RMD     RESMED
ROIV    ROIVANT SCIENCES
ROK     ROCKWELL AUTOMATION
ROL     ROLLINS, INC.
ROP     ROPER TECHNOLOGIES
ROST    ROSS STORES
RSG     REPUBLIC SERVICES
RTX     RTX CORPORATION
RVTY    REVVITY
SBAC    SBA COMMUNICATIONS
SBUX    STARBUCKS
SCHW    CHARLES SCHWAB CORPORATION
SHOP    SHOPIFY
SHW     SHERWIN-WILLIAMS
SJM     J.M. SMUCKER COMPANY (THE)
SKYD    SKYDANCE
SLB     SCHLUMBERGER
SMCI    SUPERMICRO
SN      SHARKNINJA
SNA     SNAP-ON
SNDK    SANDISK
SNPS    SYNOPSYS
SO      SOUTHERN COMPANY
SOLV    SOLVENTUM
SPCX    SPACEX
SPG     SIMON PROPERTY GROUP
SPGI    S&P GLOBAL
SRE     SEMPRA
STE     STERIS
STLD    STEEL DYNAMICS
STT     STATE STREET CORPORATION
STX     SEAGATE TECHNOLOGY
STZ     CONSTELLATION BRANDS
SW      SMURFIT WESTROCK
SWK     STANLEY BLACK & DECKER
SWKS    SKYWORKS SOLUTIONS
SYF     SYNCHRONY FINANCIAL
SYK     STRYKER CORPORATION
SYY     SYSCO
T       AT&T
TDG     TRANSDIGM GROUP
TDY     TELEDYNE TECHNOLOGIES
TEL     TE CONNECTIVITY
TER     TERADYNE
TFC     TRUIST FINANCIAL
TGT     TARGET CORPORATION
TJX     TJX COMPANIES
TKO     TKO GROUP HOLDINGS
TMO     THERMO FISHER SCIENTIFIC
TMUS    T-MOBILE US
TPL     TEXAS PACIFIC LAND CORPORATION
TPR     TAPESTRY, INC.
TRGP    TARGA RESOURCES
TRI     THOMSON REUTERS
TRMB    TRIMBLE INC.
TROW    T. ROWE PRICE
TRV     TRAVELERS COMPANIES (THE)
TSCO    TRACTOR SUPPLY
TSLA    TESLA, INC.
TSN     TYSON FOODS
TT      TRANE TECHNOLOGIES
TTWO    TAKE-TWO INTERACTIVE
TWLO    TWILIO
TXN     TEXAS INSTRUMENTS
TXT     TEXTRON
TYL     TYLER TECHNOLOGIES
UAL     UNITED AIRLINES HOLDINGS
UBER    UBER
UDR     UDR, INC.
UHS     UNIVERSAL HEALTH SERVICES
ULTA    ULTA BEAUTY
UNH     UNITEDHEALTH GROUP
UNP     UNION PACIFIC CORPORATION
UPS     UNITED PARCEL SERVICE
URI     UNITED RENTALS
USB     U.S. BANCORP
V       VISA INC.
VEEV    VEEVA SYSTEMS
VICI    VICI PROPERTIES
VLO     VALERO ENERGY
VLTO    VERALTO
VMC     VULCAN MATERIALS COMPANY
VMRK    VIVMARK RESIDENTIAL
VRSK    VERISK ANALYTICS
VRSN    VERISIGN
VRT     VERTIV
VRTX    VERTEX PHARMACEUTICALS
VST     VISTRA CORP.
VTR     VENTAS
VTRS    VIATRIS
VYLR    VYLOR
VZ      VERIZON
WAB     WABTEC
WAT     WATERS CORPORATION
WDAY    WORKDAY, INC.
WDC     WESTERN DIGITAL
WEC     WEC ENERGY GROUP
WELL    WELLTOWER
WFC     WELLS FARGO
WM      WASTE MANAGEMENT
WMB     WILLIAMS COMPANIES
WMT     WALMART
WRB     W. R. BERKLEY CORPORATION
WSM     WILLIAMS-SONOMA, INC.
WST     WEST PHARMACEUTICAL SERVICES
WTW     WILLIS TOWERS WATSON
WY      WEYERHAEUSER
WYNN    WYNN RESORTS
XEL     XCEL ENERGY
XOM     EXXONMOBIL
XYL     XYLEM INC.
XYZ     BLOCK, INC.
YUM     YUM! BRANDS
ZBH     ZIMMER BIOMET
ZBRA    ZEBRA TECHNOLOGIES
ZTS     ZOETIS
./ ADD NAME=USRBTVRB
* COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
*        USRBTVRB: COPIED BY BTVRBTB.  VERB -> SUBSYSTEM
*        HDR3270=YES: THE PROGRAM WANTS TO KNOW THE KEY (PF3/7/8)
         BTVERB VERB=STKQ,SSCH=N,SSC=Q,HDR3270=YES,CONV=18000
         BTVERB VERB=CHAT,SSCH=N,SSC=C,HDR3270=YES,CONV=18000
         BTVERB VERB=EXCH,SSCH=N,SSC=X,HDR3270=YES,CONV=18000
./ ADD NAME=USRSCTS
* COPYRIGHT (C) 2026 MATHIAS MENZEL-NIELSEN, BSD 2-CLAUSE LICENSE
*        USRSCTS: COPIED BY INTSCT.  NQ = STOCK SEARCH, NC+NH = CHAT,
*        NX+NM+NP = EXCHANGE
NQ       SYCTTBL ECB=YES,WTO=NO,                                       X
               SUBH=N,SUBC=Q,      S/S CODES                           X
               LANG=RCOB,          REENTRANT COBOL                     X
               LOADNAM=STKQRY,     LOADED AT FIRST USE                 X
               GET=6000,           DYNAMIC WORK SPACE                  X
               TCTV=60,            TIMEOUT IN SECONDS                  X
               MNCL=4,             MAX. CONCURRENT THREADS             X
               NUMCL=10,           QUEUED MESSAGES (IN CORE)           X
               RESTART=NO
NC       SYCTTBL ECB=YES,WTO=NO,                                       X
               SUBH=N,SUBC=C,      CHAT: READS THE SCREEN              X
               LANG=RCOB,LOADNAM=CHTFRONT,GET=3000,TCTV=60,            X
               MNCL=4,NUMCL=10,RESTART=NO
NH       SYCTTBL ECB=YES,WTO=NO,                                       X
               SUBH=N,SUBC=H,      CHAT: DISTRIBUTOR                   X
               LANG=RCOB,LOADNAM=CHTHUB,GET=7000,TCTV=60,              X
               MNCL=1,             ONE AT A TIME: NO LOCKS NEEDED      X
               NUMCL=20,RESTART=NO
NX       SYCTTBL ECB=YES,WTO=NO,                                       X
               SUBH=N,SUBC=X,      EXCHANGE: SCREEN AND ORDER CHECK    X
               LANG=RCOB,LOADNAM=EXCFRONT,GET=5000,TCTV=60,            X
               MNCL=4,NUMCL=10,RESTART=NO
NM       SYCTTBL ECB=YES,WTO=NO,                                       X
               SUBH=N,SUBC=M,      EXCHANGE: MATCHING                  X
               LANG=RCOB,LOADNAM=EXCMATCH,GET=4000,TCTV=60,            X
               MNCL=1,NUMCL=20,    ONE ORDER AFTER THE OTHER           X
               DFLN=PMIQUE,PCEN=5, QUEUE FULL: GO ON ON DISK           X
               RESTART=NO
NP       SYCTTBL ECB=YES,WTO=NO,                                       X
               SUBH=N,SUBC=P,      EXCHANGE: PRICES AND NOTICES        X
               LANG=RCOB,LOADNAM=EXCPRICE,GET=10000,TCTV=60,           X
               MNCL=1,NUMCL=40,DFLN=PMIQUE,PCEN=5,RESTART=NO
         EJECT
./ ENDUP
@@
//* LOAD LIBRARY.  INTERCOMM'S OWN LIBRARIES STAY AS THEY ARE, EXCEPT
//* FOR THREE NEW MAPS IN INT.SYMMDF, INT.MODMDF AND INT.INTSTOR2
//DEL      EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE INT.MODSTK
  SET MAXCC = 0
/*
//ALLOC    EXEC PGM=IEFBR14
//MOD      DD DSN=INT.MODSTK,DISP=(,CATLG),UNIT=SYSDA,VOL=SER=INT001,
//            SPACE=(CYL,(6,2,10)),DCB=INT.MODREL
//* DEFINE AND LOAD THE KSDS: KEY = SYMBOL (8), DATA = NAME (40)
//DEFINE   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//INT001   DD UNIT=SYSDA,VOL=SER=INT001,DISP=SHR
//SYSIN    DD *
  DELETE INT.STOCKS CLUSTER PURGE
  SET MAXCC = 0
  DEFINE CLUSTER (NAME(INT.STOCKS) VOLUMES(INT001) UNIQUE -
         FILE(INT001) CYLINDERS(1 1) INDEXED KEYS(8 0) -
         RECORDSIZE(48 48) FREESPACE(10 10) SHAREOPTIONS(2 3)) -
       DATA (NAME(INT.STOCKS.DATA)) -
       INDEX (NAME(INT.STOCKS.INDEX))
/*
//CUT      EXEC PGM=IEBGENER,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//SYSUT2   DD DSN=&&STOCKS,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=48,BLKSIZE=4800)
//SYSIN    DD *
  GENERATE MAXFLDS=1
  RECORD FIELD=(48,1,,1)
/*
//SYSUT1   DD DSN=INT.SYMSTK(STOCKS),DISP=SHR
//LOAD     EXEC PGM=IDCAMS,COND=(0,NE)
//SYSPRINT DD SYSOUT=*
//IN       DD DSN=&&STOCKS,DISP=(OLD,DELETE)
//OUT      DD DSN=INT.STOCKS,DISP=OLD
//SYSIN    DD *
  REPRO INFILE(IN) OUTFILE(OUT)
  PRINT INDATASET(INT.STOCKS) CHARACTER COUNT(5)
  LISTCAT ENT(INT.STOCKS) ALL
/*
//* MAP: SOURCE -> LOAD MODULE -> COBOL COPY BOOK -> ON-LINE MAP FILE
//MAPSRC   EXEC PGM=IEBCOPY
//SYSPRINT DD SYSOUT=*
//IN       DD DSN=INT.SYMSTK,DISP=SHR
//OUT      DD DSN=INT.SYMMDF,DISP=OLD
//SYSUT3   DD UNIT=SYSDA,SPACE=(TRK,(5,5))
//SYSUT4   DD UNIT=SYSDA,SPACE=(TRK,(5,5))
//SYSIN    DD *
  COPY OUTDD=OUT,INDD=IN
  SELECT MEMBER=((MAPSTK,STKMAP,R),(MAPCHT,CHTMAP,R),(MAPEXC,EXCMAP,R))
/*
//MAPLOAD  EXEC ASMPCL,Q=MDF,NAME=STKMAP,LMOD=STKMAP
//MAPCOPY  EXEC SYMGEN,Q=MDF,LANG=COB,NAME=STKMAP,OLIB='INT.SYMSTK'
//ASM.SYSPUNCH DD DISP=SHR
//CHTLOAD  EXEC ASMPCL,Q=MDF,NAME=CHTMAP,LMOD=CHTMAP
//CHTCOPY  EXEC SYMGEN,Q=MDF,LANG=COB,NAME=CHTMAP,OLIB='INT.SYMSTK'
//ASM.SYSPUNCH DD DISP=SHR
//EXCLOAD  EXEC ASMPCL,Q=MDF,NAME=EXCMAP,LMOD=EXCMAP
//EXCCOPY  EXEC SYMGEN,Q=MDF,LANG=COB,NAME=EXCMAP,OLIB='INT.SYMSTK'
//ASM.SYSPUNCH DD DISP=SHR
//LOADMAPS EXEC PGM=LOADMAPS,REGION=512K,COND=(4,LT)
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//SYSLIB   DD DSN=INT.MODMDF,DISP=SHR
//SYSPRINT DD SYSOUT=*,DCB=BLKSIZE=125
//INTSTOR2 DD DSN=INT.INTSTOR2,DISP=SHR,
//            DCB=(DSORG=DA,OPTCD=EF,LIMCT=3)
//* COPRE COPIES THE MAP INTO THE LINKAGE SECTION, THEN COMPILE + LINK
//COPRE1   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(STKMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB1,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(STKQRY),DISP=SHR
//STKQRY   EXEC COBUPCL,Q=STK,LMOD=STKQRY,COND.COB=(0,NE,COPRE1)
//COB.SYSIN DD DSN=&&COB1,DISP=(OLD,DELETE)
//COPRE2   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(CHTMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB2,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(CHTFRONT),DISP=SHR
//CHTFRONT EXEC COBUPCL,Q=STK,LMOD=CHTFRONT,COND.COB=(0,NE,COPRE2)
//COB.SYSIN DD DSN=&&COB2,DISP=(OLD,DELETE)
//COPRE3   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(CHTMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB3,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(CHTHUB),DISP=SHR
//CHTHUB   EXEC COBUPCL,Q=STK,LMOD=CHTHUB,COND.COB=(0,NE,COPRE3)
//COB.SYSIN DD DSN=&&COB3,DISP=(OLD,DELETE)
//COPRE4   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(EXCMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB4,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(EXCFRONT),DISP=SHR
//EXCFRONT EXEC COBUPCL,Q=STK,LMOD=EXCFRONT,COND.COB=(0,NE,COPRE4)
//COB.SYSIN DD DSN=&&COB4,DISP=(OLD,DELETE)
//COPRE5   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(EXCMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB5,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(EXCMATCH),DISP=SHR
//EXCMATCH EXEC COBUPCL,Q=STK,LMOD=EXCMATCH,COND.COB=(0,NE,COPRE5)
//COB.SYSIN DD DSN=&&COB5,DISP=(OLD,DELETE)
//COPRE6   EXEC PGM=COPRE
//STEPLIB  DD DSN=INT.MODREL,DISP=SHR
//PDSDD    DD DSN=INT.SYMSTK(EXCMAP),DISP=SHR
//SYSPUNCH DD DSN=&&COB6,DISP=(,PASS),UNIT=SYSDA,SPACE=(TRK,(5,5)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=80)
//SYSIN    DD DSN=INT.SYMSTK(EXCPRICE),DISP=SHR
//EXCPRICE EXEC COBUPCL,Q=STK,LMOD=EXCPRICE,COND.COB=(0,NE,COPRE6)
//COB.SYSIN DD DSN=&&COB6,DISP=(OLD,DELETE)
//* TABLES WITH OUR VERB AND SUBSYSTEM, THEN A NEW INTERCOMM MODULE
//* NETWORK TABLE AND START JOB: MADE FROM THOSE OF TK5.
//* RETURN CODE 8 = THEY LOOK DIFFERENT FROM WHAT WE EXPECT
//AWKVTT   EXEC PGM=MAWK,PARM='-f PROG IN'
//PROG     DD DSN=INT.SYMSTK(AWKVTT),DISP=SHR
//IN       DD DSN=INT.SYMUSR(VTTK4),DISP=SHR
//STDOUT   DD DSN=INT.SYMSTK(VTTK4),DISP=SHR
//STDERR   DD SYSOUT=*
//SYSIN    DD DUMMY
//AWKRUN   EXEC PGM=MAWK,PARM='-f PROG IN'
//PROG     DD DSN=INT.SYMSTK(AWKRUN),DISP=SHR
//IN       DD DSN=SYS2.PROCLIB(ICOMEXEC),DISP=SHR
//STDOUT   DD DSN=INT.SYMSTK(RUN),DISP=SHR
//STDERR   DD SYSOUT=*
//SYSIN    DD DUMMY
//INTSCT   EXEC ASMPCL,Q=STK,LMOD=INTSCT
//ASM.SYSIN DD DSN=INT.SYMREL(INTSCT),DISP=SHR
//BTVRBTB  EXEC ASMPCL,Q=STK,LMOD=BTVRBTB
//ASM.SYSIN DD DSN=INT.SYMREL(BTVRBTB),DISP=SHR
//VTTK4    EXEC ASMPCL,Q=STK,LMOD=VTTK4
//ASM.SYSIN DD DSN=INT.SYMSTK(VTTK4),DISP=SHR
//ICOMSTK  EXEC LKEDP,Q=STK,LMOD=ICOMSTK,REGION.LKED=1024K,
//         PARM.LKED='XREF,LIST,LET,NCAL,SIZE=(512K,256K)'
//LKED.SYSLIB DD
//         DD
//         DD
//         DD
//         DD DSN=SYS1.COBLIB,DISP=SHR
//         DD DSN=SYS1.PL1LIB,DISP=SHR
//* ILINKSTK: COBOL LIBRARY ROUTINES THAT OUR PROGRAMS CALL BUT TK5'S
//* LIST LACKS.  UNRESOLVED = PROGRAM CHECK AT ADDRESS 4 IN THE PROGRAM
//LKED.SYSLIN DD DSN=INT.SYMINCL(ILINKCR),DISP=SHR
//         DD DSN=INT.SYMSTK(ILINKSTK),DISP=SHR
