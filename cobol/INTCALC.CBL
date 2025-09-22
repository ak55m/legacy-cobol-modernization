      *================================================================*
      * PROGRAM: INTCALC - INTEREST CALCULATION PROGRAM               *
      * PURPOSE: CALCULATE SIMPLE AND COMPOUND INTEREST FOR BANKING   *
      * AUTHOR:  MAINFRAME MODERNIZATION DEMO                         *
      * DATE:    2025-09-19                                            *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. INTCALC.
       AUTHOR. MAINFRAME-MODERNIZATION-DEMO.
       DATE-WRITTEN. 19-SEP-2025.
       
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-MAINFRAME.
       OBJECT-COMPUTER. KUBERNETES-CONTAINER.
       
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       
      *----------------------------------------------------------------*
      * INPUT PARAMETERS                                               *
      *----------------------------------------------------------------*
       01  WS-INPUT-PARAMS.
           05  WS-PRINCIPAL           PIC 9(10)V99 VALUE ZEROS.
           05  WS-RATE               PIC 9(3)V99 VALUE ZEROS.
           05  WS-TIME-YEARS         PIC 9(3) VALUE ZEROS.
           05  WS-COMPOUND-FREQ      PIC 9(2) VALUE ZEROS.
           05  WS-CALC-TYPE          PIC X(1) VALUE SPACE.
      
      *----------------------------------------------------------------*
      * CALCULATION VARIABLES                                          *
      *----------------------------------------------------------------*
       01  WS-CALCULATIONS.
           05  WS-SIMPLE-INTEREST    PIC 9(12)V99 VALUE ZEROS.
           05  WS-COMPOUND-INTEREST  PIC 9(12)V99 VALUE ZEROS.
           05  WS-FINAL-AMOUNT       PIC 9(12)V99 VALUE ZEROS.
           05  WS-TEMP-CALC          PIC 9(12)V99 VALUE ZEROS.
           05  WS-RATE-DECIMAL       PIC 9V9999 VALUE ZEROS.
           05  WS-COMPOUND-FACTOR    PIC 9V9999 VALUE ZEROS.
           05  WS-POWER-RESULT       PIC 9(12)V99 VALUE ZEROS.
       
      *----------------------------------------------------------------*
      * OUTPUT FORMATTING                                              *
      *----------------------------------------------------------------*
       01  WS-OUTPUT-LINE.
           05  FILLER                PIC X(20) VALUE 'PRINCIPAL: $'.
           05  WS-OUT-PRINCIPAL      PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER                PIC X(15) VALUE ' | RATE: '.
           05  WS-OUT-RATE           PIC ZZ9.99.
           05  FILLER                PIC X(15) VALUE '% | YEARS: '.
           05  WS-OUT-YEARS          PIC ZZ9.
       
       01  WS-RESULT-LINE.
           05  FILLER                PIC X(20) VALUE 'INTEREST: $'.
           05  WS-OUT-INTEREST       PIC ZZZ,ZZZ,ZZ9.99.
           05  FILLER                PIC X(15) VALUE ' | TOTAL: $'.
           05  WS-OUT-TOTAL          PIC ZZZ,ZZZ,ZZ9.99.
       
      *----------------------------------------------------------------*
      * LINKAGE SECTION FOR PARAMETER PASSING                         *
      *----------------------------------------------------------------*
       LINKAGE SECTION.
       01  LS-PARM-AREA.
           05  LS-PRINCIPAL          PIC 9(10)V99.
           05  LS-RATE              PIC 9(3)V99.
           05  LS-TIME-YEARS        PIC 9(3).
           05  LS-COMPOUND-FREQ     PIC 9(2).
           05  LS-CALC-TYPE         PIC X(1).
           05  LS-RESULT-INTEREST   PIC 9(12)V99.
           05  LS-RESULT-TOTAL      PIC 9(12)V99.
       
       PROCEDURE DIVISION USING LS-PARM-AREA.
       
      *================================================================*
      * MAIN PROCESSING LOGIC                                          *
      *================================================================*
       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE-PROGRAM
           PERFORM 2000-CALCULATE-INTEREST
           PERFORM 3000-FORMAT-OUTPUT
           PERFORM 9000-PROGRAM-EXIT
           .
       
      *----------------------------------------------------------------*
      * INITIALIZE PROGRAM VARIABLES                                   *
      *----------------------------------------------------------------*
       1000-INITIALIZE-PROGRAM.
           MOVE LS-PRINCIPAL TO WS-PRINCIPAL
           MOVE LS-RATE TO WS-RATE
           MOVE LS-TIME-YEARS TO WS-TIME-YEARS
           MOVE LS-COMPOUND-FREQ TO WS-COMPOUND-FREQ
           MOVE LS-CALC-TYPE TO WS-CALC-TYPE
           
           DISPLAY 'COBOL INTEREST CALCULATOR STARTING...'
           DISPLAY 'PRINCIPAL: ' WS-PRINCIPAL
           DISPLAY 'RATE: ' WS-RATE '%'
           DISPLAY 'TIME: ' WS-TIME-YEARS ' YEARS'
           DISPLAY 'CALCULATION TYPE: ' WS-CALC-TYPE
           .
       
      *----------------------------------------------------------------*
      * PERFORM INTEREST CALCULATIONS                                  *
      *----------------------------------------------------------------*
       2000-CALCULATE-INTEREST.
           COMPUTE WS-RATE-DECIMAL = WS-RATE / 100
           
           IF WS-CALC-TYPE = 'S' OR WS-CALC-TYPE = 's'
               PERFORM 2100-SIMPLE-INTEREST
           ELSE
               PERFORM 2200-COMPOUND-INTEREST
           END-IF
           .
       
      *----------------------------------------------------------------*
      * SIMPLE INTEREST CALCULATION: I = P * R * T                    *
      *----------------------------------------------------------------*
       2100-SIMPLE-INTEREST.
           COMPUTE WS-SIMPLE-INTEREST = 
               WS-PRINCIPAL * WS-RATE-DECIMAL * WS-TIME-YEARS
           
           COMPUTE WS-FINAL-AMOUNT = 
               WS-PRINCIPAL + WS-SIMPLE-INTEREST
           
           MOVE WS-SIMPLE-INTEREST TO LS-RESULT-INTEREST
           MOVE WS-FINAL-AMOUNT TO LS-RESULT-TOTAL
           
           DISPLAY 'SIMPLE INTEREST CALCULATED: $' WS-SIMPLE-INTEREST
           .
       
      *----------------------------------------------------------------*
      * COMPOUND INTEREST CALCULATION: A = P(1 + r/n)^(nt)            *
      *----------------------------------------------------------------*
       2200-COMPOUND-INTEREST.
           IF WS-COMPOUND-FREQ = ZEROS
               MOVE 1 TO WS-COMPOUND-FREQ
           END-IF
           
           COMPUTE WS-COMPOUND-FACTOR = 
               1 + (WS-RATE-DECIMAL / WS-COMPOUND-FREQ)
           
      *    SIMPLIFIED COMPOUND CALCULATION FOR DEMO
           COMPUTE WS-TEMP-CALC = 
               WS-COMPOUND-FACTOR ** (WS-COMPOUND-FREQ * WS-TIME-YEARS)
           
           COMPUTE WS-FINAL-AMOUNT = WS-PRINCIPAL * WS-TEMP-CALC
           COMPUTE WS-COMPOUND-INTEREST = WS-FINAL-AMOUNT - WS-PRINCIPAL
           
           MOVE WS-COMPOUND-INTEREST TO LS-RESULT-INTEREST
           MOVE WS-FINAL-AMOUNT TO LS-RESULT-TOTAL
           
           DISPLAY 'COMPOUND INTEREST CALCULATED: $' WS-COMPOUND-INTEREST
           .
       
      *----------------------------------------------------------------*
      * FORMAT AND DISPLAY RESULTS                                     *
      *----------------------------------------------------------------*
       3000-FORMAT-OUTPUT.
           MOVE WS-PRINCIPAL TO WS-OUT-PRINCIPAL
           MOVE WS-RATE TO WS-OUT-RATE
           MOVE WS-TIME-YEARS TO WS-OUT-YEARS
           
           DISPLAY WS-OUTPUT-LINE
           
           IF WS-CALC-TYPE = 'S' OR WS-CALC-TYPE = 's'
               MOVE WS-SIMPLE-INTEREST TO WS-OUT-INTEREST
               MOVE WS-FINAL-AMOUNT TO WS-OUT-TOTAL
           ELSE
               MOVE WS-COMPOUND-INTEREST TO WS-OUT-INTEREST
               MOVE WS-FINAL-AMOUNT TO WS-OUT-TOTAL
           END-IF
           
           DISPLAY WS-RESULT-LINE
           DISPLAY 'CALCULATION COMPLETED SUCCESSFULLY'
           .
       
      *----------------------------------------------------------------*
      * PROGRAM EXIT POINT                                             *
      *----------------------------------------------------------------*
       9000-PROGRAM-EXIT.
           DISPLAY 'COBOL INTEREST CALCULATOR TERMINATED'
           GOBACK
           .
       
       END PROGRAM INTCALC.
