/*
 * Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
 * SPDX-License-Identifier: Apache-2.0
 */

/*------------------------------------------------------------------------
    File        : check-abl-names.p
    Purpose     : Find out whether names are safe to use for variables,
                  parameters, temp-table fields, methods, class data members
                  and properties.
    Syntax      : _progres -b -p check-abl-names.p -param "name1,name2"
                  Run it in an empty folder: it writes probe files there.
    Description : Compiles a small probe for each name and position. Where
                  the name holds a value (variable, class data member and
                  property) the probe is also run, to check that reading
                  the name gives back the value put in it.
------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE cName     AS CHARACTER NO-UNDO.
DEFINE VARIABLE cFailed   AS CHARACTER NO-UNDO.
DEFINE VARIABLE cShadowed AS CHARACTER NO-UNDO.
DEFINE VARIABLE cKeyword  AS CHARACTER NO-UNDO.
DEFINE VARIABLE iName     AS INTEGER   NO-UNDO.

DEFINE STREAM sProbe.

FUNCTION IsIdentifier RETURNS LOGICAL (pcName AS CHARACTER) FORWARD.
FUNCTION Compiles RETURNS LOGICAL (pcFile AS CHARACTER, pcCode AS CHARACTER) FORWARD.
FUNCTION ReadValue RETURNS CHARACTER () FORWARD.

DO iName = 1 TO NUM-ENTRIES(SESSION:PARAMETER):
    ASSIGN
        cName     = ENTRY(iName, SESSION:PARAMETER)
        cFailed   = ""
        cShadowed = ""
        .

    /* the name goes into source code, so accept identifier characters only */
    IF LENGTH(cName) > 32 OR NOT IsIdentifier(cName) THEN DO:
        PUT UNFORMATTED "ERROR not a valid identifier" SKIP.
        NEXT.
    END.

    RUN CheckVariable.

    IF NOT Compiles("zzprobe.p",
        SUBSTITUTE("PROCEDURE zzProbe: DEFINE INPUT PARAMETER &1 AS INTEGER NO-UNDO. MESSAGE &1. END PROCEDURE.", cName)) THEN
        RUN AddFailure("parameter").

    IF NOT Compiles("zzprobe.p",
        SUBSTITUTE("DEFINE TEMP-TABLE zzProbeTable NO-UNDO FIELD &1 AS INTEGER. CREATE zzProbeTable. zzProbeTable.&1 = 1.", cName)) THEN
        RUN AddFailure("field").

    IF NOT Compiles("ZzProbeMethod.cls",
        SUBSTITUTE("CLASS ZzProbeMethod: METHOD PUBLIC VOID &1(): END METHOD. METHOD PUBLIC VOID zzCaller(): &1(). END METHOD. END CLASS.", cName)) THEN
        RUN AddFailure("method").

    RUN CheckClassValue("member", "DEFINE PRIVATE VARIABLE &1 AS CHARACTER NO-UNDO.").
    RUN CheckClassValue("property", "DEFINE PUBLIC PROPERTY &1 AS CHARACTER NO-UNDO GET. SET.").

    /* KEYWORD returns the full keyword for a reserved word or its abbreviation */
    cKeyword = KEYWORD(cName).

    IF cFailed <> "" THEN
        PUT UNFORMATTED "REJECTED " cName " as " cFailed
            (IF cKeyword = ? THEN ""
             ELSE IF cKeyword = cName THEN " (reserved keyword)"
             ELSE " (reserved: abbreviates " + cKeyword + ")") SKIP.

    IF cShadowed <> "" THEN
        PUT UNFORMATTED "SHADOWED " cName " as " cShadowed " (compiles, but does not read back its own value)" SKIP.

    IF cFailed = "" AND cShadowed = "" THEN
        PUT UNFORMATTED "OK " cName SKIP.
END.

PUT UNFORMATTED "END-OF-CHECK" SKIP.

CATCH oError AS Progress.Lang.Error:
    PUT UNFORMATTED "ERROR " oError:GetMessage(1) SKIP.
END CATCH.

PROCEDURE AddFailure:
    DEFINE INPUT PARAMETER pcPosition AS CHARACTER NO-UNDO.

    cFailed = TRIM(cFailed + " " + pcPosition).
END PROCEDURE.

PROCEDURE AddShadow:
    DEFINE INPUT PARAMETER pcPosition AS CHARACTER NO-UNDO.

    cShadowed = TRIM(cShadowed + " " + pcPosition).
END PROCEDURE.

PROCEDURE CheckVariable:
    /* a new file name each time, so that no earlier r-code can be run instead */
    DEFINE VARIABLE cFile AS CHARACTER NO-UNDO.

    cFile = SUBSTITUTE("zzread&1.p", iName).
    IF NOT Compiles(cFile,
        SUBSTITUTE("DEFINE VARIABLE &1 AS CHARACTER NO-UNDO. &1 = 'zzOwn'. OUTPUT TO 'zzread.txt'. PUT UNFORMATTED STRING(&1) SKIP. OUTPUT CLOSE.", cName)) THEN DO:
        RUN AddFailure("variable").
        RETURN.
    END.

    OS-DELETE "zzread.txt".
    RUN VALUE(cFile).
    IF ReadValue() <> "zzOwn" THEN
        RUN AddShadow("variable").

    CATCH oRunError AS Progress.Lang.Error:
        RUN AddShadow("variable").
    END CATCH.
END PROCEDURE.

PROCEDURE CheckClassValue:
    DEFINE INPUT PARAMETER pcPosition    AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER pcDeclaration AS CHARACTER NO-UNDO.

    DEFINE VARIABLE cClass AS CHARACTER            NO-UNDO.
    DEFINE VARIABLE oProbe AS Progress.Lang.Object NO-UNDO.

    cClass = SUBSTITUTE("ZzRead&1&2", pcPosition, iName).
    IF NOT Compiles(cClass + ".cls",
        "CLASS " + cClass + ": " + SUBSTITUTE(pcDeclaration, cName) +
        SUBSTITUTE(" METHOD PUBLIC VOID zzGo(): &1 = 'zzOwn'. OUTPUT TO 'zzread.txt'. PUT UNFORMATTED STRING(&1) SKIP. OUTPUT CLOSE. END METHOD. END CLASS.", cName)) THEN DO:
        RUN AddFailure(pcPosition).
        RETURN.
    END.

    OS-DELETE "zzread.txt".
    oProbe = DYNAMIC-NEW cClass ().
    DYNAMIC-INVOKE(oProbe, "zzGo").
    IF ReadValue() <> "zzOwn" THEN
        RUN AddShadow(pcPosition).

    CATCH oRunError AS Progress.Lang.Error:
        RUN AddShadow(pcPosition).
    END CATCH.
    FINALLY:
        DELETE OBJECT oProbe NO-ERROR.
    END FINALLY.
END PROCEDURE.

FUNCTION IsIdentifier RETURNS LOGICAL (pcName AS CHARACTER):
    DEFINE VARIABLE iChar AS INTEGER NO-UNDO.

    IF pcName = "" OR INDEX("abcdefghijklmnopqrstuvwxyz", SUBSTRING(pcName, 1, 1)) = 0 THEN
        RETURN FALSE.

    DO iChar = 2 TO LENGTH(pcName):
        IF INDEX("abcdefghijklmnopqrstuvwxyz0123456789_-", SUBSTRING(pcName, iChar, 1)) = 0 THEN
            RETURN FALSE.
    END.

    RETURN TRUE.
END FUNCTION.

FUNCTION Compiles RETURNS LOGICAL (pcFile AS CHARACTER, pcCode AS CHARACTER):
    OUTPUT STREAM sProbe TO VALUE(pcFile).
    PUT STREAM sProbe UNFORMATTED pcCode SKIP.
    OUTPUT STREAM sProbe CLOSE.

    COMPILE VALUE(pcFile) NO-ERROR.

    RETURN NOT (COMPILER:ERROR OR ERROR-STATUS:ERROR).
END FUNCTION.

FUNCTION ReadValue RETURNS CHARACTER ():
    DEFINE VARIABLE cRead AS CHARACTER NO-UNDO.

    IF SEARCH("zzread.txt") = ? THEN
        RETURN ?.

    INPUT FROM "zzread.txt".
    IMPORT UNFORMATTED cRead.
    INPUT CLOSE.

    RETURN cRead.
END FUNCTION.
