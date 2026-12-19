>>SOURCE FORMAT IS FREE
*> ===================================================================
*>  PROFILE.CBL renders the pictures on github.com/iladin.
*>
*>  Every night a GitHub Action asks the API for each project's numbers
*>  (tools/fetch-stats.sh), and this program, compiled with GnuCOBOL,
*>  turns them into SVG:
*>
*>    dist/hero.svg       a 3270 terminal: ISPF EDIT types a COBOL
*>                        program, submits it, shows the option menu
*>    dist/card-*.svg     one punched card per project, punched in
*>                        IBM 029 code, column by column
*>    dist/joblog.svg     a JES2 job log on green-bar paper, one job
*>                        step per project, CI result as the return code
*>    dist/map.svg        the flowchart of how the projects fit together
*>
*>  Inputs: data/projects.dat, build/stats.dat, art/*, fonts/*.
*>  Yes, a README is now a batch job. It was always going to come to this.
*> ===================================================================
IDENTIFICATION DIVISION.
PROGRAM-ID. PROFILE.
*> AUTHOR. ILADIN.   (cobc calls the AUTHOR paragraph obsolete. Rude.)

ENVIRONMENT DIVISION.
INPUT-OUTPUT SECTION.
FILE-CONTROL.
    SELECT IN-FILE  ASSIGN TO WS-IN-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-IN-STATUS.
    SELECT TPL-FILE ASSIGN TO WS-TPL-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-TPL-STATUS.
    SELECT OUT-FILE ASSIGN TO WS-OUT-PATH
        ORGANIZATION IS LINE SEQUENTIAL
        FILE STATUS IS WS-OUT-STATUS.

DATA DIVISION.
FILE SECTION.
FD  IN-FILE
    RECORD VARYING IN SIZE FROM 0 TO 4000 CHARACTERS
    DEPENDING ON WS-IN-LEN.
01  IN-REC                  PIC X(4000).
FD  TPL-FILE
    RECORD VARYING IN SIZE FROM 0 TO 4000 CHARACTERS
    DEPENDING ON WS-TPL-LEN.
01  TPL-REC                 PIC X(4000).
FD  OUT-FILE.
01  OUT-REC                 PIC X(16000).

WORKING-STORAGE SECTION.
*> ---- files ----------------------------------------------------------
01  WS-IN-PATH              PIC X(100).
01  WS-TPL-PATH             PIC X(100).
01  WS-OUT-PATH             PIC X(100).
01  WS-IN-STATUS            PIC XX.
01  WS-TPL-STATUS           PIC XX.
01  WS-OUT-STATUS           PIC XX.
01  WS-IN-LEN               PIC 9(5) COMP.
01  WS-TPL-LEN              PIC 9(5) COMP.
01  WS-EOF                  PIC X.
    88  AT-EOF              VALUE "Y".
01  WS-TPL-EOF              PIC X.
    88  TPL-AT-EOF          VALUE "Y".
01  WS-FILES-WRITTEN        PIC 99 VALUE 0.

*> ---- the output line, built with STRING ... WITH POINTER ---------------
01  WS-LINE                 PIC X(16000).
01  WS-LP                   PIC 9(5) COMP.

*> ---- the font, base64, for @font-face ---------------------------------
01  WS-FONT                 PIC X(12000).
01  WS-FONT-LEN             PIC 9(5) COMP VALUE 0.

*> ---- projects ----------------------------------------------------------
01  WS-PCOUNT               PIC 99 VALUE 0.
01  WS-PROJECTS.
    05  PRJ OCCURS 20 TIMES.
        10  P-REPO          PIC X(20).
        10  P-STEP          PIC X(8).
        10  P-COLOR         PIC X(7).
        10  P-SITE          PIC X(40).
        10  P-TEXT          PIC X(65).
        10  P-TEXT-LEN      PIC 9(3).
        10  P-STARS         PIC 9(7).
        10  P-COMMITS       PIC 9(7).
        10  P-PUSHED        PIC X(10).
        10  P-LANG          PIC X(12).
        10  P-CI            PIC X(10).
        10  P-KB            PIC 9(7).
        10  P-HAS-STATS     PIC X.
01  WS-I                    PIC 99.
01  WS-J                    PIC 99.
01  WS-FIELD                PIC X(200).
01  WS-F-REPO               PIC X(40).
01  WS-F-STARS              PIC X(10).
01  WS-F-COMMITS            PIC X(10).
01  WS-F-PUSHED             PIC X(12).
01  WS-F-LANG               PIC X(20).
01  WS-F-CI                 PIC X(12).
01  WS-F-KB                 PIC X(10).
01  WS-F-TEXT               PIC X(200).
01  WS-F-TEXT-LEN           PIC 9(3).

*> ---- totals, and the tokens that templates can use ---------------------
01  WS-TOT-COMMITS          PIC 9(9) VALUE 0.
01  WS-TOT-STARS            PIC 9(9) VALUE 0.
01  WS-TOT-KB               PIC 9(9) VALUE 0.
01  WS-TOT-GREEN            PIC 99 VALUE 0.
01  WS-MAX-RC               PIC 99 VALUE 0.
01  WS-NOW                  PIC X(21).
01  WS-YEAR                 PIC 9(4).
01  WS-AGE                  PIC 9(3).
01  WS-KV-COUNT             PIC 99 VALUE 0.
01  WS-KV-TABLE.
    05  KV OCCURS 30 TIMES.
        10  KV-NAME         PIC X(12).
        10  KV-VAL          PIC X(60).
        10  KV-LEN          PIC 99.
01  WS-KN                   PIC X(12).
01  WS-KVAL                 PIC X(60).

*> ---- text scratch: substitution, escaping, number formatting ----------
01  WS-S                    PIC X(4000).
01  WS-SL                   PIC 9(5) COMP.
01  WS-R                    PIC X(4000).
01  WS-RL                   PIC 9(5) COMP.
01  WS-E                    PIC X(4000).
01  WS-EL                   PIC 9(5) COMP.
01  WS-K                    PIC 9(5) COMP.
01  WS-K2                   PIC 9(5) COMP.
01  WS-NAME-LEN             PIC 9(5) COMP.
01  WS-FOUND                PIC X.
01  WS-D                    PIC S9(6)V999.
01  WS-DE                   PIC -(6)9.999.
01  WS-N                    PIC S9(9).
01  WS-NE                   PIC -(9)9.
01  WS-NC                   PIC ZZZ,ZZZ,ZZ9.
01  WS-F                    PIC X(20).
01  WS-FL                   PIC 99.

*> ---- the 3270 screen -----------------------------------------------------
*> 80 columns of 8.64 (the font's advance at 16px), rows 20 apart.
01  WS-SCENE                PIC X.
01  WS-CUR-SCENE            PIC X VALUE SPACE.
01  WS-ROW                  PIC 99.
01  WS-COL                  PIC 99.
01  WS-CLR                  PIC X.
01  WS-MODE                 PIC X.
01  WS-CURSOR-MS            PIC 9(6) VALUE 0.
01  WS-SCENE-MS             PIC 9(6) VALUE 0.
01  WS-MS                   PIC 9(6).
01  WS-X                    PIC 9(4)V999.
01  WS-Y                    PIC 9(4)V999.
01  WS-W                    PIC 9(4)V999.
01  CHAR-W                  PIC 9V99 VALUE 8.64.
01  TYPE-MS                 PIC 999 VALUE 19.

*> ---- punched cards: IBM 029 code ------------------------------------------
*> Rows, top to bottom, are 12, 11, 0, 1 ... 9. WS-PUNCH has a "1" for
*> each row punched in one column.
01  WS-CARD                 PIC X(80).
01  WS-SEQ                  PIC 9(6).
01  WS-CARDNO               PIC 99.
01  WS-C                    PIC 99.
01  WS-ROWX                 PIC 99.
01  WS-CH                   PIC X.
01  WS-ORD                  PIC 999.
01  WS-DIGIT                PIC 9.
01  WS-PUNCH                PIC X(12).
01  WS-CX                   PIC 9(4)V999.
01  WS-CY                   PIC 9(4)V999.
*> Characters that are not letters or digits: the character, its zone
*> punch (C = 12, D = 11, 0, - none), its digit punch (- none) and
*> whether row 8 is punched too.
01  SPECIAL-CODES.
    05  FILLER PIC X(4) VALUE "&C--".
    05  FILLER PIC X(4) VALUE "-D--".
    05  FILLER PIC X(4) VALUE "/01-".
    05  FILLER PIC X(4) VALUE ".C38".
    05  FILLER PIC X(4) VALUE "<C48".
    05  FILLER PIC X(4) VALUE "(C58".
    05  FILLER PIC X(4) VALUE "+C68".
    05  FILLER PIC X(4) VALUE "|C78".
    05  FILLER PIC X(4) VALUE "!D28".
    05  FILLER PIC X(4) VALUE "$D38".
    05  FILLER PIC X(4) VALUE "*D48".
    05  FILLER PIC X(4) VALUE ")D58".
    05  FILLER PIC X(4) VALUE ";D68".
    05  FILLER PIC X(4) VALUE ",038".
    05  FILLER PIC X(4) VALUE "%048".
    05  FILLER PIC X(4) VALUE "_058".
    05  FILLER PIC X(4) VALUE ">068".
    05  FILLER PIC X(4) VALUE "?078".
    05  FILLER PIC X(4) VALUE ":-28".
    05  FILLER PIC X(4) VALUE "#-38".
    05  FILLER PIC X(4) VALUE "@-48".
    05  FILLER PIC X(4) VALUE "'-58".
    05  FILLER PIC X(4) VALUE "=-68".
    05  FILLER PIC X(4) VALUE '"-78'.
01  SPECIAL-TABLE REDEFINES SPECIAL-CODES.
    05  SPC OCCURS 24 TIMES.
        10  SPC-CHAR        PIC X.
        10  SPC-ZONE        PIC X.
        10  SPC-DIGIT       PIC X.
        10  SPC-EIGHT       PIC X.
01  WS-SP                   PIC 99.

*> ---- the job log: a report, the thing COBOL was made for -----------------
01  WS-JL-COUNT             PIC 99 VALUE 0.
01  WS-JOBLOG.
    05  JL OCCURS 50 TIMES.
        10  JL-TXT          PIC X(132).
        10  JL-INK          PIC X.
01  WS-INK                  PIC X.
01  WS-TXT                  PIC X(132).
01  WS-HMS                  PIC X(8).
01  WS-PFX                  PIC X(19).
01  WS-DOW                  PIC 9.
01  WS-DAY-NAMES            PIC X(63) VALUE
    "MONDAY   TUESDAY  WEDNESDAYTHURSDAY FRIDAY   SATURDAY SUNDAY   ".
01  WS-MONTHS               PIC X(36) VALUE
    "JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC".
01  WS-MON                  PIC 99.
01  WS-DATE-TXT             PIC X(11).
01  WS-DATE-NUM             PIC 9(8).
01  WS-DAYNUM               PIC 9(7).
01  WS-RC-TXT               PIC X(7).
01  STEP-HEADER.
    05  FILLER              PIC X(11) VALUE "-STEPNAME".
    05  FILLER              PIC X(11) VALUE "LANGUAGE".
    05  FILLER              PIC X(7)  VALUE "RC".
    05  FILLER              PIC X(7)  VALUE "COMMITS".
    05  FILLER              PIC X(2)  VALUE SPACES.
    05  FILLER              PIC X(6)  VALUE " STARS".
    05  FILLER              PIC X(2)  VALUE SPACES.
    05  FILLER              PIC X(9)  VALUE "SOURCE KB".
    05  FILLER              PIC X(3)  VALUE SPACES.
    05  FILLER              PIC X(12) VALUE "LAST PUSH".
    05  FILLER              PIC X(30) VALUE "SYSOUT".
01  STEP-LINE.
    05  FILLER              PIC X     VALUE "-".
    05  SL-STEP             PIC X(10).
    05  SL-LANG             PIC X(11).
    05  SL-RC               PIC X(7).
    05  SL-COMMITS          PIC ZZZ,ZZ9.
    05  FILLER              PIC X(2)  VALUE SPACES.
    05  SL-STARS            PIC ZZ,ZZ9.
    05  FILLER              PIC X(2)  VALUE SPACES.
    05  SL-KB               PIC Z,ZZZ,ZZ9.
    05  FILLER              PIC X(3)  VALUE SPACES.
    05  SL-PUSH             PIC X(12).
    05  SL-SYSOUT           PIC X(40).
01  STAT-LINE.
    05  ST-NUM              PIC ZZZ,ZZZ,ZZ9.
    05  FILLER              PIC X     VALUE SPACE.
    05  ST-TXT              PIC X(60).
01  WS-PH                   PIC 9(5).
01  WS-BAND                 PIC 99.
01  WS-HOLE                 PIC 999.

PROCEDURE DIVISION.
MAIN-LINE.
    MOVE FUNCTION CURRENT-DATE TO WS-NOW
    PERFORM LOAD-FONT
    PERFORM LOAD-PROJECTS
    PERFORM LOAD-STATS
    PERFORM SET-TOKENS

    MOVE "art/hero.svg.in" TO WS-TPL-PATH
    MOVE "dist/hero.svg" TO WS-OUT-PATH
    PERFORM COPY-TEMPLATE

    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-PCOUNT
        PERFORM RENDER-CARD
    END-PERFORM

    PERFORM BUILD-JOBLOG
    MOVE "art/joblog.svg.in" TO WS-TPL-PATH
    MOVE "dist/joblog.svg" TO WS-OUT-PATH
    PERFORM COPY-TEMPLATE

    MOVE "art/map.svg.in" TO WS-TPL-PATH
    MOVE "dist/map.svg" TO WS-OUT-PATH
    PERFORM COPY-TEMPLATE

    DISPLAY "profile: wrote " WS-FILES-WRITTEN " files to dist/ ("
        FUNCTION TRIM(KV-VAL(3)) " commits, "
        WS-TOT-GREEN " of " WS-PCOUNT " CI green). RC=0000"
    MOVE 0 TO RETURN-CODE
    STOP RUN.

*> ===================================================================
*>  Input
*> ===================================================================
OPEN-INPUT.
    OPEN INPUT IN-FILE
    IF WS-IN-STATUS NOT = "00"
        DISPLAY "profile: cannot open " FUNCTION TRIM(WS-IN-PATH)
            " (file status " WS-IN-STATUS "). Run it from the repository root;"
            " build/stats.dat comes from tools/fetch-stats.sh (OFFLINE=1 works"
            " without a network)." UPON SYSERR
        MOVE 8 TO RETURN-CODE
        STOP RUN
    END-IF
    MOVE "N" TO WS-EOF.

READ-INPUT.
    READ IN-FILE
        AT END MOVE "Y" TO WS-EOF
    END-READ.

LOAD-FONT.
    MOVE "fonts/3270.woff2.b64" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    MOVE 1 TO WS-K
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN > 0
            STRING IN-REC(1:WS-IN-LEN) DELIMITED BY SIZE
                INTO WS-FONT WITH POINTER WS-K
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    CLOSE IN-FILE
    COMPUTE WS-FONT-LEN = WS-K - 1.

LOAD-PROJECTS.
    MOVE "data/projects.dat" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN > 0 AND IN-REC(1:1) NOT = "*"
            ADD 1 TO WS-PCOUNT
            MOVE SPACES TO PRJ(WS-PCOUNT)
            MOVE SPACES TO WS-F-TEXT
            UNSTRING IN-REC(1:WS-IN-LEN) DELIMITED BY "|"
                INTO P-REPO(WS-PCOUNT) P-STEP(WS-PCOUNT)
                     P-COLOR(WS-PCOUNT) P-SITE(WS-PCOUNT)
                     WS-F-TEXT COUNT IN WS-F-TEXT-LEN
            END-UNSTRING
            IF WS-F-TEXT-LEN > 65
                DISPLAY "profile: the card text for "
                    FUNCTION TRIM(P-REPO(WS-PCOUNT)) " is " WS-F-TEXT-LEN
                    " characters; columns 8-72 hold 65. Shorten it in"
                    " data/projects.dat." UPON SYSERR
                MOVE 12 TO RETURN-CODE
                STOP RUN
            END-IF
            MOVE WS-F-TEXT TO P-TEXT(WS-PCOUNT)
            MOVE WS-F-TEXT-LEN TO P-TEXT-LEN(WS-PCOUNT)
            MOVE 0 TO P-STARS(WS-PCOUNT) P-COMMITS(WS-PCOUNT) P-KB(WS-PCOUNT)
            MOVE "N" TO P-HAS-STATS(WS-PCOUNT)
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    CLOSE IN-FILE.

LOAD-STATS.
    MOVE "build/stats.dat" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN > 0
            MOVE SPACES TO WS-F-REPO WS-F-STARS WS-F-COMMITS WS-F-PUSHED
                           WS-F-LANG WS-F-CI WS-F-KB
            UNSTRING IN-REC(1:WS-IN-LEN) DELIMITED BY "|"
                INTO WS-F-REPO WS-F-STARS WS-F-COMMITS WS-F-PUSHED
                     WS-F-LANG WS-F-CI WS-F-KB
            END-UNSTRING
            PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-PCOUNT
                IF P-REPO(WS-J) = WS-F-REPO
                    MOVE "Y" TO P-HAS-STATS(WS-J)
                    COMPUTE P-STARS(WS-J) = FUNCTION NUMVAL(WS-F-STARS)
                    COMPUTE P-COMMITS(WS-J) = FUNCTION NUMVAL(WS-F-COMMITS)
                    COMPUTE P-KB(WS-J) = FUNCTION NUMVAL(WS-F-KB)
                    MOVE WS-F-PUSHED TO P-PUSHED(WS-J)
                    MOVE FUNCTION UPPER-CASE(WS-F-LANG) TO P-LANG(WS-J)
                    MOVE WS-F-CI TO P-CI(WS-J)
                END-IF
            END-PERFORM
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    CLOSE IN-FILE
    PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-PCOUNT
        IF P-HAS-STATS(WS-J) NOT = "Y"
            DISPLAY "profile: build/stats.dat has no line for "
                FUNCTION TRIM(P-REPO(WS-J)) ". Run tools/fetch-stats.sh again."
                UPON SYSERR
            MOVE 8 TO RETURN-CODE
            STOP RUN
        END-IF
        ADD P-COMMITS(WS-J) TO WS-TOT-COMMITS
        ADD P-STARS(WS-J) TO WS-TOT-STARS
        ADD P-KB(WS-J) TO WS-TOT-KB
        IF P-CI(WS-J) = "success"
            ADD 1 TO WS-TOT-GREEN
        END-IF
    END-PERFORM.

*> ===================================================================
*>  Tokens: @@NAME@@ in a template or in hero.scr
*> ===================================================================
SET-TOKENS.
    MOVE WS-NOW(1:4) TO WS-YEAR
    *> CODASYL met in 1959. Next year this says one more.
    COMPUTE WS-AGE = WS-YEAR - 1959
    MOVE "DATE" TO WS-KN
    STRING WS-NOW(1:4) "-" WS-NOW(5:2) "-" WS-NOW(7:2)
        DELIMITED BY SIZE INTO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "TIME" TO WS-KN
    MOVE SPACES TO WS-KVAL
    STRING WS-NOW(9:2) ":" WS-NOW(11:2) DELIMITED BY SIZE INTO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "COMMITS" TO WS-KN
    MOVE WS-TOT-COMMITS TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "KB" TO WS-KN
    MOVE WS-TOT-KB TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "STARS" TO WS-KN
    MOVE WS-TOT-STARS TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "REPOS" TO WS-KN
    MOVE WS-PCOUNT TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "GREEN" TO WS-KN
    MOVE WS-TOT-GREEN TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN
    MOVE "AGE" TO WS-KN
    MOVE WS-AGE TO WS-NC
    MOVE FUNCTION TRIM(WS-NC) TO WS-KVAL
    PERFORM ADD-TOKEN.

ADD-TOKEN.
    ADD 1 TO WS-KV-COUNT
    MOVE WS-KN TO KV-NAME(WS-KV-COUNT)
    MOVE WS-KVAL TO KV-VAL(WS-KV-COUNT)
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-KVAL TRAILING))
        TO KV-LEN(WS-KV-COUNT)
    MOVE SPACES TO WS-KVAL.

*> WS-S(1:WS-SL) -> WS-R(1:WS-RL), with every @@NAME@@ replaced.
SUBSTITUTE.
    MOVE 0 TO WS-RL
    MOVE 1 TO WS-K
    PERFORM UNTIL WS-K > WS-SL
        MOVE "N" TO WS-FOUND
        IF WS-K < WS-SL AND WS-S(WS-K:2) = "@@"
            *> look for the closing @@
            COMPUTE WS-K2 = WS-K + 2
            PERFORM UNTIL WS-K2 >= WS-SL OR WS-S(WS-K2:2) = "@@"
                ADD 1 TO WS-K2
            END-PERFORM
            IF WS-K2 < WS-SL
                COMPUTE WS-NAME-LEN = WS-K2 - WS-K - 2
                IF WS-NAME-LEN > 0 AND WS-NAME-LEN <= 12
                    MOVE WS-S(WS-K + 2:WS-NAME-LEN) TO WS-KN
                    PERFORM VARYING WS-J FROM 1 BY 1
                            UNTIL WS-J > WS-KV-COUNT OR WS-FOUND = "Y"
                        IF KV-NAME(WS-J) = WS-KN
                            MOVE "Y" TO WS-FOUND
                            MOVE KV-VAL(WS-J)(1:KV-LEN(WS-J))
                                TO WS-R(WS-RL + 1:KV-LEN(WS-J))
                            ADD KV-LEN(WS-J) TO WS-RL
                            COMPUTE WS-K = WS-K2 + 2
                        END-IF
                    END-PERFORM
                END-IF
            END-IF
            IF WS-FOUND NOT = "Y"
                DISPLAY "profile: unknown token in a template: "
                    WS-S(WS-K:20) UPON SYSERR
                MOVE 12 TO RETURN-CODE
                STOP RUN
            END-IF
        END-IF
        IF WS-FOUND NOT = "Y"
            ADD 1 TO WS-RL
            MOVE WS-S(WS-K:1) TO WS-R(WS-RL:1)
            ADD 1 TO WS-K
        END-IF
    END-PERFORM.

*> WS-R(1:WS-RL) -> WS-E(1:WS-EL), safe for XML text.
ESCAPE-XML.
    MOVE 0 TO WS-EL
    PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-RL
        EVALUATE WS-R(WS-K:1)
            WHEN "&"
                MOVE "&amp;" TO WS-E(WS-EL + 1:5)
                ADD 5 TO WS-EL
            WHEN "<"
                MOVE "&lt;" TO WS-E(WS-EL + 1:4)
                ADD 4 TO WS-EL
            WHEN ">"
                MOVE "&gt;" TO WS-E(WS-EL + 1:4)
                ADD 4 TO WS-EL
            WHEN OTHER
                ADD 1 TO WS-EL
                MOVE WS-R(WS-K:1) TO WS-E(WS-EL:1)
        END-EVALUATE
    END-PERFORM.

*> ===================================================================
*>  Output
*> ===================================================================
OPEN-OUTPUT.
    OPEN OUTPUT OUT-FILE
    IF WS-OUT-STATUS NOT = "00"
        DISPLAY "profile: cannot write " FUNCTION TRIM(WS-OUT-PATH)
            " (file status " WS-OUT-STATUS "). Does dist/ exist? (make does that.)"
            UPON SYSERR
        MOVE 8 TO RETURN-CODE
        STOP RUN
    END-IF
    ADD 1 TO WS-FILES-WRITTEN
    MOVE SPACES TO WS-LINE
    MOVE 1 TO WS-LP.

FLUSH-LINE.
    IF WS-LP > 1
        WRITE OUT-REC FROM WS-LINE(1:WS-LP - 1)
    ELSE
        MOVE SPACES TO OUT-REC
        WRITE OUT-REC
    END-IF
    MOVE SPACES TO WS-LINE(1:WS-LP)
    MOVE 1 TO WS-LP.

*> WS-D -> WS-F(1:WS-FL), the shortest decimal: 25.100 is "25.1".
FMT-DEC.
    MOVE WS-D TO WS-DE
    MOVE FUNCTION TRIM(WS-DE) TO WS-F
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-DE)) TO WS-FL
    PERFORM UNTIL WS-F(WS-FL:1) NOT = "0"
        MOVE SPACE TO WS-F(WS-FL:1)
        SUBTRACT 1 FROM WS-FL
    END-PERFORM
    IF WS-F(WS-FL:1) = "."
        MOVE SPACE TO WS-F(WS-FL:1)
        SUBTRACT 1 FROM WS-FL
    END-IF.

FMT-INT.
    MOVE WS-N TO WS-NE
    MOVE FUNCTION TRIM(WS-NE) TO WS-F
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-NE)) TO WS-FL.

*> Milliseconds in WS-MS -> "1.234s" appended to the line.
PUT-SECONDS.
    COMPUTE WS-D = WS-MS / 1000
    PERFORM FMT-DEC
    STRING WS-F(1:WS-FL) "s" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

PUT-DEC.
    PERFORM FMT-DEC
    STRING WS-F(1:WS-FL) DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

PUT-FONT-FACE.
    STRING "@font-face{font-family:i3270;src:url(data:font/woff2;base64,"
           WS-FONT(1:WS-FONT-LEN) ') format("woff2")}'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE.

*> Copy WS-TPL-PATH to WS-OUT-PATH. A line that is only @@FONT@@,
*> @@SCREEN@@, @@PAPER@@ or @@LINES@@ is generated; tokens elsewhere
*> are substituted.
COPY-TEMPLATE.
    OPEN INPUT TPL-FILE
    IF WS-TPL-STATUS NOT = "00"
        DISPLAY "profile: cannot open template " FUNCTION TRIM(WS-TPL-PATH)
            " (file status " WS-TPL-STATUS ")." UPON SYSERR
        MOVE 8 TO RETURN-CODE
        STOP RUN
    END-IF
    PERFORM OPEN-OUTPUT
    MOVE "N" TO WS-TPL-EOF
    READ TPL-FILE AT END MOVE "Y" TO WS-TPL-EOF END-READ
    PERFORM UNTIL TPL-AT-EOF
        EVALUATE TRUE
            WHEN WS-TPL-LEN = 8 AND TPL-REC(1:8) = "@@FONT@@"
                PERFORM PUT-FONT-FACE
            WHEN WS-TPL-LEN = 10 AND TPL-REC(1:10) = "@@SCREEN@@"
                PERFORM RENDER-SCREEN
            WHEN WS-TPL-LEN = 9 AND TPL-REC(1:9) = "@@PAPER@@"
                PERFORM RENDER-PAPER
            WHEN WS-TPL-LEN = 9 AND TPL-REC(1:9) = "@@LINES@@"
                PERFORM RENDER-JOBLOG-LINES
            WHEN OTHER
                MOVE TPL-REC(1:WS-TPL-LEN) TO WS-S
                MOVE WS-TPL-LEN TO WS-SL
                PERFORM SUBSTITUTE
                IF WS-RL > 0
                    STRING WS-R(1:WS-RL) DELIMITED BY SIZE
                        INTO WS-LINE WITH POINTER WS-LP
                END-IF
                PERFORM FLUSH-LINE
        END-EVALUATE
        READ TPL-FILE AT END MOVE "Y" TO WS-TPL-EOF END-READ
    END-PERFORM
    CLOSE TPL-FILE
    CLOSE OUT-FILE.

*> ===================================================================
*>  The 3270 screen (art/hero.scr). Typed text is drawn whole and
*>  hidden under a rectangle of screen colour that shrinks one character
*>  at a time: CSS steps(), no script, so it plays inside an <img>.
*> ===================================================================
RENDER-SCREEN.
    MOVE "art/hero.scr" TO WS-IN-PATH
    PERFORM OPEN-INPUT
    MOVE SPACE TO WS-CUR-SCENE
    PERFORM READ-INPUT
    PERFORM UNTIL AT-EOF
        IF WS-IN-LEN >= 8 AND IN-REC(1:1) NOT = "*"
            PERFORM SCREEN-ENTRY
        END-IF
        PERFORM READ-INPUT
    END-PERFORM
    IF WS-CUR-SCENE NOT = SPACE AND WS-CUR-SCENE NOT = "0"
        STRING "</g>" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-IF
    CLOSE IN-FILE.

SCREEN-ENTRY.
    MOVE IN-REC(1:1) TO WS-SCENE
    MOVE IN-REC(2:2) TO WS-ROW
    MOVE IN-REC(4:2) TO WS-COL
    MOVE IN-REC(6:1) TO WS-CLR
    MOVE IN-REC(7:1) TO WS-MODE
    *> a new scene: close the old group, open one that appears on cue
    IF WS-SCENE NOT = WS-CUR-SCENE
        IF WS-CUR-SCENE NOT = SPACE AND WS-CUR-SCENE NOT = "0"
            STRING "</g>" DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
        END-IF
        IF WS-SCENE NOT = "0"
            IF WS-SCENE = "1"
                MOVE 500 TO WS-SCENE-MS
            ELSE
                COMPUTE WS-SCENE-MS = WS-CURSOR-MS + 1100
            END-IF
            MOVE WS-SCENE-MS TO WS-CURSOR-MS WS-MS
            STRING '<g class="sc" style="animation-delay:'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM PUT-SECONDS
            STRING '">' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
            STRING '<rect x="36" y="34" width="728" height="499" fill="#061008"/>'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
        END-IF
        MOVE WS-SCENE TO WS-CUR-SCENE
    END-IF

    MOVE 0 TO WS-SL
    IF WS-IN-LEN > 8
        COMPUTE WS-SL = WS-IN-LEN - 8
        MOVE IN-REC(9:WS-SL) TO WS-S
    END-IF
    PERFORM SUBSTITUTE
    PERFORM ESCAPE-XML

    COMPUTE WS-X = 54.4 + (WS-COL - 1) * CHAR-W
    COMPUTE WS-Y = 52 + (WS-ROW - 1) * 20 + 15
    IF WS-ROW = 25
        ADD 6 TO WS-Y
    END-IF
    COMPUTE WS-W = WS-RL * CHAR-W

    IF WS-MODE = "C"
        STRING '<rect class="cu" x="' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-X TO WS-D
        PERFORM PUT-DEC
        STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-Y - 14
        PERFORM PUT-DEC
        STRING '" width="8.64" height="17"/>' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-IF

    IF WS-RL > 0 AND WS-MODE NOT = "C"
        STRING '<text class="' WS-CLR DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        EVALUATE TRUE
            WHEN WS-MODE = "Q"
                MOVE WS-CURSOR-MS TO WS-MS
                STRING ' ap" style="animation-delay:' DELIMITED BY SIZE
                    INTO WS-LINE WITH POINTER WS-LP
                PERFORM PUT-SECONDS
            WHEN WS-MODE = "S" AND WS-SCENE > "1"
                COMPUTE WS-MS = WS-SCENE-MS + WS-ROW * 45
                STRING ' ap" style="animation-delay:' DELIMITED BY SIZE
                    INTO WS-LINE WITH POINTER WS-LP
                PERFORM PUT-SECONDS
        END-EVALUATE
        STRING '" x="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-X TO WS-D
        PERFORM PUT-DEC
        STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-Y TO WS-D
        PERFORM PUT-DEC
        STRING '" textLength="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-W TO WS-D
        PERFORM PUT-DEC
        STRING '">' WS-E(1:WS-EL) '</text>' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-IF

    IF WS-RL > 0 AND WS-MODE = "T"
        *> the cover: shrinks to the right in WS-RL steps
        STRING '<rect class="cv" x="' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-X - 1
        PERFORM PUT-DEC
        STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-Y - 16
        PERFORM PUT-DEC
        STRING '" width="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = WS-W + 4
        PERFORM PUT-DEC
        STRING '" height="21" style="animation-duration:' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-MS = WS-RL * TYPE-MS
        PERFORM PUT-SECONDS
        STRING ';animation-delay:' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-CURSOR-MS TO WS-MS
        PERFORM PUT-SECONDS
        MOVE WS-RL TO WS-N
        PERFORM FMT-INT
        STRING ';animation-timing-function:steps(' WS-F(1:WS-FL) ')"/>'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
        COMPUTE WS-CURSOR-MS = WS-CURSOR-MS + WS-RL * TYPE-MS + 110
    END-IF.

*> ===================================================================
*>  Punched cards. Columns 1-6 are a sequence number, 7 is "*", 8-72
*>  the text, 73-80 the deck's name: stack the cards in order and they
*>  are a valid fixed-format COBOL comment block.
*> ===================================================================
RENDER-CARD.
    MOVE SPACES TO WS-CARD
    COMPUTE WS-SEQ = WS-I * 100
    MOVE WS-SEQ TO WS-CARD(1:6)
    MOVE "*" TO WS-CARD(7:1)
    MOVE P-TEXT(WS-I) TO WS-CARD(8:65)
    MOVE WS-I TO WS-CARDNO
    STRING "ILADIN" WS-CARDNO DELIMITED BY SIZE INTO WS-CARD(73:8)

    MOVE SPACES TO WS-OUT-PATH
    STRING "dist/card-" FUNCTION LOWER-CASE(FUNCTION TRIM(P-REPO(WS-I)))
        ".svg" DELIMITED BY SIZE INTO WS-OUT-PATH
    PERFORM OPEN-OUTPUT

    STRING '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 760 346" '
           'width="760" height="346" xml:space="preserve" role="img" '
           'aria-label="A punched card for ' FUNCTION TRIM(P-REPO(WS-I)) ': '
           FUNCTION TRIM(P-TEXT(WS-I)) '">'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    STRING '<title>' FUNCTION TRIM(P-REPO(WS-I)) ', on a punched card</title>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    STRING '<!-- Punched by src/profile.cbl in IBM 029 code. -->'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    STRING '<defs><style>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    PERFORM PUT-FONT-FACE
    STRING 'text{font-family:"IBM Plex Mono",Consolas,"Liberation Mono",monospace}'
           '.d{font-size:7px;fill:#8b6f47;text-anchor:middle}'
           '.n{font-size:3.9px;fill:#8b6f47;text-anchor:middle}'
           '.p{font-size:9px;fill:#1f1a14;font-weight:600;text-anchor:middle}'
           '.l{font-size:5px;fill:#8b6f47;letter-spacing:.6px}'
           '.h{fill:#15181d}'
           '.k{animation:on 1ms linear both}'
           '@keyframes on{from{opacity:0}to{opacity:1}}'
           '.st{transform-box:fill-box;transform-origin:center;'
           'animation:stamp .22s cubic-bezier(.3,.7,.4,1.5) both}'
           '@keyframes stamp{from{opacity:0;transform:scale(1.9)}to{opacity:.9;transform:scale(1)}}'
           '.sr{fill:none;stroke:#b3261e;stroke-width:3.5}'
           '.sn{font-family:i3270,monospace;font-size:44px;fill:#b3261e;stroke:#b3261e;stroke-width:1.4;text-anchor:middle}'
           '.s2{font-family:i3270,monospace;font-size:14px;fill:#b3261e;stroke:#b3261e;stroke-width:.5;text-anchor:middle}'
           '@media (prefers-reduced-motion:reduce){.k,.st{animation-delay:0s!important}}'
           '</style>'
           '<filter id="inky"><feTurbulence type="fractalNoise" baseFrequency=".8" numOctaves="2" seed="'
           WS-CARDNO '" result="n"/>'
           '<feColorMatrix in="n" type="matrix" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -1.4 1.55" result="m"/>'
           '<feComposite in="SourceGraphic" in2="m" operator="in"/></filter>'
           '<filter id="s" x="-4%" y="-6%" width="108%" height="116%">'
           '<feDropShadow dx="0" dy="4" stdDeviation="4" flood-opacity=".3"/></filter>'
           '</defs>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    STRING '<g transform="translate(11 8)">' DELIMITED BY SIZE
        INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    *> the card, with its corner cut so a deck can't go in backwards
    STRING '<path d="M18 0H737.5V325H0V18Z" fill="' FUNCTION TRIM(P-COLOR(WS-I))
           '" stroke="#000" stroke-opacity=".14" filter="url(#s)"/>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    *> printed field lines of a COBOL coding card: sequence | indicator |
    *> area A | area B ... | identification
    STRING '<path d="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE 6 TO WS-C
    PERFORM PUT-FIELD-LINE
    MOVE 7 TO WS-C
    PERFORM PUT-FIELD-LINE
    MOVE 11 TO WS-C
    PERFORM PUT-FIELD-LINE
    MOVE 72 TO WS-C
    PERFORM PUT-FIELD-LINE
    STRING '" stroke="#8b6f47" stroke-opacity=".55" stroke-width=".7"/>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    STRING '<text class="l" x="27" y="321">SEQUENCE</text>'
           '<text class="l" x="78" y="321">A</text>'
           '<text class="l" x="112" y="321">B</text>'
           '<text class="l" x="330" y="321">COBOL STATEMENT</text>'
           '<text class="l" x="657" y="321">IDENTIFICATION</text>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    *> rows 0-9 have their digit printed in every column
    PERFORM VARYING WS-ROWX FROM 3 BY 1 UNTIL WS-ROWX > 12
        STRING '<text class="d" y="' DELIMITED BY SIZE
            INTO WS-LINE WITH POINTER WS-LP
        COMPUTE WS-D = 25 + (WS-ROWX - 1) * 25 + 2.5
        PERFORM PUT-DEC
        STRING '" x="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM PUT-X-LIST
        COMPUTE WS-DIGIT = WS-ROWX - 3
        STRING '">' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM 80 TIMES
            STRING WS-DIGIT DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        END-PERFORM
        STRING '</text>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
    END-PERFORM
    *> column numbers, under row 0 and under row 9
    STRING '<g class="n">' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > 80
        COMPUTE WS-CX = 25.1 + (WS-C - 1) * 8.7
        MOVE WS-C TO WS-N
        PERFORM FMT-INT
        STRING '<text x="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        MOVE WS-CX TO WS-D
        PERFORM PUT-DEC
        STRING '" y="84.5">' WS-F(1:WS-FL) '</text><text x="'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM PUT-DEC
        STRING '" y="311">' WS-F(1:WS-FL) '</text>'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    END-PERFORM
    STRING '</g>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    *> the punching: one column at a time, the way a keypunch does it,
    *> printing each character above its column as it goes
    PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > 80
        MOVE WS-CARD(WS-C:1) TO WS-CH
        PERFORM PUNCH-CODE
        IF WS-PUNCH NOT = ALL "0"
            COMPUTE WS-CX = 25.1 + (WS-C - 1) * 8.7
            STRING '<g class="k" style="animation-delay:' DELIMITED BY SIZE
                INTO WS-LINE WITH POINTER WS-LP
            COMPUTE WS-MS = 400 + (WS-C - 1) * 32
            PERFORM PUT-SECONDS
            STRING '">' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            PERFORM VARYING WS-ROWX FROM 1 BY 1 UNTIL WS-ROWX > 12
                IF WS-PUNCH(WS-ROWX:1) = "1"
                    STRING '<rect class="h" x="' DELIMITED BY SIZE
                        INTO WS-LINE WITH POINTER WS-LP
                    COMPUTE WS-D = WS-CX - 2.75
                    PERFORM PUT-DEC
                    STRING '" y="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
                    COMPUTE WS-D = 25 + (WS-ROWX - 1) * 25 - 6.25
                    PERFORM PUT-DEC
                    STRING '" width="5.5" height="12.5" rx=".8"/>' DELIMITED BY SIZE
                        INTO WS-LINE WITH POINTER WS-LP
                END-IF
            END-PERFORM
            STRING '<text class="p" x="' DELIMITED BY SIZE
                INTO WS-LINE WITH POINTER WS-LP
            MOVE WS-CX TO WS-D
            PERFORM PUT-DEC
            MOVE WS-CH TO WS-R
            MOVE 1 TO WS-RL
            PERFORM ESCAPE-XML
            STRING '" y="12">' WS-E(1:WS-EL) '</text></g>' DELIMITED BY SIZE
                INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
        END-IF
    END-PERFORM
    PERFORM PUT-STAMP
    STRING '</g></svg>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    CLOSE OUT-FILE.

*> The rubber stamp: the project's name, big enough to read at half
*> width, and tonight's numbers. It lands once the keypunch is done.
PUT-STAMP.
    MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-REPO(WS-I))) TO WS-R
    MOVE FUNCTION LENGTH(FUNCTION TRIM(P-REPO(WS-I))) TO WS-RL
    MOVE SPACES TO WS-TXT
    MOVE P-COMMITS(WS-I) TO WS-N
    PERFORM FMT-INT
    EVALUATE P-CI(WS-I)
        WHEN "success" MOVE "00" TO WS-RC-TXT
        WHEN "failure" MOVE "08" TO WS-RC-TXT
        WHEN OTHER     MOVE "--" TO WS-RC-TXT
    END-EVALUATE
    STRING FUNCTION TRIM(P-LANG(WS-I)) "   " WS-F(1:WS-FL) " COMMITS   CI RC="
        FUNCTION TRIM(WS-RC-TXT) DELIMITED BY SIZE INTO WS-TXT
    MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-TXT TRAILING)) TO WS-K2
    *> the font's advance is 0.54 em: 23.76 at 44px, 7.56 at 14px
    COMPUTE WS-W = WS-RL * 23.76
    IF WS-K2 * 7.56 > WS-W
        COMPUTE WS-W = WS-K2 * 7.56
    END-IF
    ADD 40 TO WS-W
    STRING '<g transform="translate(470 190) rotate(-5)" filter="url(#inky)">'
           '<g class="st" style="animation-delay:'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    COMPUTE WS-MS = 400 + 80 * 32 + 250
    PERFORM PUT-SECONDS
    STRING '"><rect x="-' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    COMPUTE WS-D = WS-W / 2
    PERFORM PUT-DEC
    STRING '" y="-50" width="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-W TO WS-D
    PERFORM PUT-DEC
    STRING '" height="92" rx="9" class="sr"/><rect x="-' DELIMITED BY SIZE
        INTO WS-LINE WITH POINTER WS-LP
    COMPUTE WS-D = WS-W / 2 - 6
    PERFORM PUT-DEC
    STRING '" y="-44" width="' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    COMPUTE WS-D = WS-W - 12
    PERFORM PUT-DEC
    STRING '" height="80" rx="5" class="sr" style="stroke-width:1.3"/>'
           '<text class="sn" y="4">' WS-R(1:WS-RL) '</text>'
           '<text class="s2" y="29">' WS-TXT(1:WS-K2) '</text></g></g>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE.

PUT-FIELD-LINE.
    *> a vertical line between column WS-C and the next
    STRING 'M' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    COMPUTE WS-D = 25.1 + (WS-C - 1) * 8.7 + 4.35
    PERFORM PUT-DEC
    STRING ' 16V316' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP.

PUT-X-LIST.
    PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > 80
        COMPUTE WS-D = 25.1 + (WS-C - 1) * 8.7
        PERFORM PUT-DEC
        IF WS-C < 80
            STRING ' ' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        END-IF
    END-PERFORM.

*> WS-CH -> WS-PUNCH, IBM 029 card code. Index 1 is row 12, 2 is row 11,
*> 3 is row 0, and 4-12 are rows 1-9.
PUNCH-CODE.
    MOVE ALL "0" TO WS-PUNCH
    COMPUTE WS-ORD = FUNCTION ORD(WS-CH)
    EVALUATE TRUE
        WHEN WS-CH = SPACE
            CONTINUE
        WHEN WS-CH >= "0" AND WS-CH <= "9"
            COMPUTE WS-DIGIT = WS-ORD - FUNCTION ORD("0")
            PERFORM PUNCH-DIGIT
        WHEN WS-CH >= "A" AND WS-CH <= "I"
            MOVE "1" TO WS-PUNCH(1:1)
            COMPUTE WS-DIGIT = WS-ORD - FUNCTION ORD("A") + 1
            PERFORM PUNCH-DIGIT
        WHEN WS-CH >= "J" AND WS-CH <= "R"
            MOVE "1" TO WS-PUNCH(2:1)
            COMPUTE WS-DIGIT = WS-ORD - FUNCTION ORD("J") + 1
            PERFORM PUNCH-DIGIT
        WHEN WS-CH >= "S" AND WS-CH <= "Z"
            MOVE "1" TO WS-PUNCH(3:1)
            COMPUTE WS-DIGIT = WS-ORD - FUNCTION ORD("S") + 2
            PERFORM PUNCH-DIGIT
        WHEN OTHER
            MOVE 0 TO WS-J
            PERFORM VARYING WS-SP FROM 1 BY 1 UNTIL WS-SP > 24
                IF SPC-CHAR(WS-SP) = WS-CH
                    MOVE WS-SP TO WS-J
                END-IF
            END-PERFORM
            IF WS-J = 0
                DISPLAY "profile: '" WS-CH "' has no IBM 029 punch code"
                    " (card " WS-I " of data/projects.dat). Use upper case,"
                    " digits and . , - / ( ) + * $ = ' : ; & % < > ? @ # _ !"
                    UPON SYSERR
                MOVE 12 TO RETURN-CODE
                STOP RUN
            END-IF
            EVALUATE SPC-ZONE(WS-J)
                WHEN "C" MOVE "1" TO WS-PUNCH(1:1)
                WHEN "D" MOVE "1" TO WS-PUNCH(2:1)
                WHEN "0" MOVE "1" TO WS-PUNCH(3:1)
            END-EVALUATE
            IF SPC-DIGIT(WS-J) NOT = "-"
                MOVE SPC-DIGIT(WS-J) TO WS-DIGIT
                PERFORM PUNCH-DIGIT
            END-IF
            IF SPC-EIGHT(WS-J) = "8"
                MOVE "1" TO WS-PUNCH(11:1)
            END-IF
    END-EVALUATE.

PUNCH-DIGIT.
    IF WS-DIGIT = 0
        MOVE "1" TO WS-PUNCH(3:1)
    ELSE
        MOVE "1" TO WS-PUNCH(WS-DIGIT + 3:1)
    END-IF.

*> ===================================================================
*>  The job log: a report with edited pictures (ZZZ,ZZ9), which is
*>  what COBOL was for before anyone asked it to draw SVG.
*> ===================================================================
BUILD-JOBLOG.
    STRING WS-NOW(9:2) "." WS-NOW(11:2) "." WS-NOW(13:2)
        DELIMITED BY SIZE INTO WS-HMS
    MOVE SPACES TO WS-PFX
    STRING WS-HMS " JOB00042  " DELIMITED BY SIZE INTO WS-PFX
    MOVE WS-NOW(1:8) TO WS-DATE-NUM
    COMPUTE WS-DAYNUM = FUNCTION INTEGER-OF-DATE(WS-DATE-NUM)
    *> day 1 of the Gregorian count, 1601-01-01, was a Monday
    COMPUTE WS-DOW = FUNCTION MOD(WS-DAYNUM - 1, 7) + 1
    MOVE WS-NOW(5:2) TO WS-MON
    MOVE SPACES TO WS-DATE-TXT
    STRING WS-NOW(7:2) " " WS-MONTHS((WS-MON - 1) * 3 + 1:3) " " WS-NOW(1:4)
        DELIMITED BY SIZE INTO WS-DATE-TXT

    MOVE "H" TO WS-INK
    MOVE "                 J E S 2   J O B   L O G   --   S Y S T E M   G I T H   --   N O D E   I L A D I N"
        TO WS-TXT
    PERFORM ADD-JL
    MOVE "K" TO WS-INK
    MOVE SPACES TO WS-TXT
    PERFORM ADD-JL
    STRING WS-PFX "---- " FUNCTION TRIM(WS-DAY-NAMES((WS-DOW - 1) * 9 + 1:9))
        ",  " WS-DATE-TXT " ----" DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    STRING WS-PFX "IRR010I  USERID ILADIN   IS ASSIGNED TO THIS JOB."
        DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    STRING WS-PFX "ICH70001I ILADIN   LAST ACCESS AT " WS-HMS " ON "
        FUNCTION TRIM(WS-DAY-NAMES((WS-DOW - 1) * 9 + 1:9)) ", "
        WS-DATE-TXT DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    STRING WS-PFX "$HASP373 PROFILE  STARTED - INIT 1    - CLASS A        - SYS GITH"
        DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    STRING WS-PFX "IEF403I PROFILE - STARTED - TIME=" WS-HMS
        DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    MOVE "H" TO WS-INK
    STRING WS-PFX STEP-HEADER DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL

    PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-PCOUNT
        MOVE "K" TO WS-INK
        EVALUATE P-CI(WS-J)
            WHEN "success"
                MOVE "00" TO WS-RC-TXT
            WHEN "failure"
                MOVE "08" TO WS-RC-TXT
                MOVE "R" TO WS-INK
                IF WS-MAX-RC < 8
                    MOVE 8 TO WS-MAX-RC
                END-IF
            WHEN OTHER
                MOVE "FLUSH" TO WS-RC-TXT
        END-EVALUATE
        MOVE P-STEP(WS-J) TO SL-STEP
        MOVE P-LANG(WS-J) TO SL-LANG
        MOVE WS-RC-TXT TO SL-RC
        MOVE P-COMMITS(WS-J) TO SL-COMMITS
        MOVE P-STARS(WS-J) TO SL-STARS
        MOVE P-KB(WS-J) TO SL-KB
        MOVE P-PUSHED(WS-J) TO SL-PUSH
        MOVE FUNCTION UPPER-CASE(P-SITE(WS-J)) TO SL-SYSOUT
        STRING WS-PFX STEP-LINE DELIMITED BY SIZE INTO WS-TXT
        PERFORM ADD-JL
    END-PERFORM

    MOVE "K" TO WS-INK
    STRING WS-PFX "IEF404I PROFILE - ENDED - TIME=" WS-HMS
        DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    IF WS-MAX-RC > 0
        MOVE "R" TO WS-INK
    END-IF
    MOVE WS-MAX-RC TO WS-N
    STRING WS-PFX "$HASP395 PROFILE  ENDED - RC=00" WS-MAX-RC
        DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    MOVE "K" TO WS-INK
    MOVE SPACES TO WS-TXT
    PERFORM ADD-JL
    MOVE "H" TO WS-INK
    MOVE "------ JES2 JOB STATISTICS ------" TO WS-TXT
    PERFORM ADD-JL
    MOVE "K" TO WS-INK
    MOVE SPACES TO WS-TXT
    STRING "  " WS-DATE-TXT " JOB EXECUTION DATE" DELIMITED BY SIZE INTO WS-TXT
    PERFORM ADD-JL
    MOVE WS-PCOUNT TO ST-NUM
    MOVE SPACES TO ST-TXT
    MOVE WS-TOT-GREEN TO WS-N
    PERFORM FMT-INT
    STRING "COBOL PROJECTS, " WS-F(1:WS-FL) " WITH GREEN CI"
        DELIMITED BY SIZE INTO ST-TXT
    PERFORM ADD-STAT
    MOVE WS-TOT-COMMITS TO ST-NUM
    MOVE "COMMITS" TO ST-TXT
    PERFORM ADD-STAT
    MOVE WS-TOT-KB TO ST-NUM
    MOVE "KILOBYTES OF SOURCE" TO ST-TXT
    PERFORM ADD-STAT
    MOVE WS-TOT-STARS TO ST-NUM
    IF WS-TOT-STARS = 1
        MOVE "STAR (THERE IS ROOM FOR MORE)" TO ST-TXT
    ELSE
        MOVE "STARS" TO ST-TXT
    END-IF
    PERFORM ADD-STAT
    MOVE WS-AGE TO ST-NUM
    MOVE "YEARS SINCE CODASYL MET TO DESIGN COBOL" TO ST-TXT
    PERFORM ADD-STAT
    MOVE 0 TO ST-NUM
    MOVE "LINES OF JAVASCRIPT IN THESE PICTURES (IT IS ALL CSS)" TO ST-TXT
    PERFORM ADD-STAT.

ADD-STAT.
    MOVE STAT-LINE TO WS-TXT
    PERFORM ADD-JL.

ADD-JL.
    ADD 1 TO WS-JL-COUNT
    MOVE WS-TXT TO JL-TXT(WS-JL-COUNT)
    MOVE WS-INK TO JL-INK(WS-JL-COUNT)
    MOVE SPACES TO WS-TXT
    *> the paper grows with the report: 46 px of top margin, 17 per line
    COMPUTE WS-PH = 46 + WS-JL-COUNT * 17 + 40
    MOVE "PH" TO WS-KN
    PERFORM SET-SIZE-TOKEN
    MOVE "H" TO WS-KN
    ADD 12 TO WS-PH
    PERFORM SET-SIZE-TOKEN
    SUBTRACT 12 FROM WS-PH.

SET-SIZE-TOKEN.
    MOVE WS-PH TO WS-N
    PERFORM FMT-INT
    MOVE "N" TO WS-FOUND
    PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-KV-COUNT
        IF KV-NAME(WS-K) = WS-KN
            MOVE WS-F TO KV-VAL(WS-K)
            MOVE WS-FL TO KV-LEN(WS-K)
            MOVE "Y" TO WS-FOUND
        END-IF
    END-PERFORM
    IF WS-FOUND = "N"
        MOVE WS-F TO WS-KVAL
        PERFORM ADD-TOKEN
    END-IF.

*> Green bars every three lines, tractor holes every half inch (cut out
*> with a mask, so whatever is behind the page shows through them).
RENDER-PAPER.
    STRING '<mask id="holes"><rect x="0" y="0" width="920" height="'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-PH TO WS-N
    ADD 20 TO WS-N
    PERFORM FMT-INT
    STRING WS-F(1:WS-FL) '" fill="#fff"/>' DELIMITED BY SIZE
        INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    MOVE 0 TO WS-HOLE
    PERFORM UNTIL 22 + WS-HOLE * 25 > WS-PH
        COMPUTE WS-N = 22 + WS-HOLE * 25
        PERFORM FMT-INT
        STRING '<circle cx="27" cy="' WS-F(1:WS-FL) '" r="6"/><circle cx="893" cy="'
            WS-F(1:WS-FL) '" r="6"/>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
        ADD 1 TO WS-HOLE
    END-PERFORM
    STRING '</mask>' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    STRING '<g filter="url(#shadow)"><g mask="url(#holes)"><rect x="6" y="4" width="908" height="'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-PH TO WS-N
    PERFORM FMT-INT
    STRING WS-F(1:WS-FL) '" fill="#fbfbf4"/>' DELIMITED BY SIZE
        INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE
    MOVE 0 TO WS-BAND
    PERFORM UNTIL 46 + WS-BAND * 51 > WS-PH - 30
        COMPUTE WS-N = 46 + WS-BAND * 51 - 5
        PERFORM FMT-INT
        STRING '<rect x="52" y="' WS-F(1:WS-FL)
            '" width="816" height="51" fill="#d8ecd4"/>'
            DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
        PERFORM FLUSH-LINE
        ADD 2 TO WS-BAND
    END-PERFORM
    STRING '<path d="M50 4V' DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    MOVE WS-PH TO WS-N
    ADD 4 TO WS-N
    PERFORM FMT-INT
    STRING WS-F(1:WS-FL) 'M870 4V' WS-F(1:WS-FL)
        '" stroke="#b9bfb0" stroke-dasharray="2 3" fill="none"/></g></g>'
        DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
    PERFORM FLUSH-LINE.

RENDER-JOBLOG-LINES.
    PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-JL-COUNT
        MOVE JL-TXT(WS-J) TO WS-R
        MOVE FUNCTION LENGTH(FUNCTION TRIM(JL-TXT(WS-J) TRAILING)) TO WS-RL
        IF JL-TXT(WS-J) NOT = SPACES
            PERFORM ESCAPE-XML
            STRING '<text class="ln ' JL-INK(WS-J) '" x="62" y="'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            COMPUTE WS-N = 46 + (WS-J - 1) * 17 + 12
            PERFORM FMT-INT
            STRING WS-F(1:WS-FL) '" style="animation-delay:'
                DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-LP
            COMPUTE WS-MS = 300 + (WS-J - 1) * 110
            PERFORM PUT-SECONDS
            STRING '">' WS-E(1:WS-EL) '</text>' DELIMITED BY SIZE
                INTO WS-LINE WITH POINTER WS-LP
            PERFORM FLUSH-LINE
        END-IF
    END-PERFORM.
