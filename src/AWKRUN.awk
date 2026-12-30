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
