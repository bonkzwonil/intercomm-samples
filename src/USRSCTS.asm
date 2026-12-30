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
