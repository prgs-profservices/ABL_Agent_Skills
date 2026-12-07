/*
 * Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
 * SPDX-License-Identifier: Apache-2.0
 */

/*------------------------------------------------------------------------
    File        : get-metaschema.p
    Purpose     : Run metaschema-report.p against every connected OpenEdge
                  database.
    Syntax      : _progres <connect parameters> -b -p get-metaschema.p
                  -param "report|table1,table2"
    Description : report is database, areas, sequences, tables or table.
                  Table names are used by the table report only.
                  Changes nothing.
------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE cReport AS CHARACTER NO-UNDO.
DEFINE VARIABLE cTables AS CHARACTER NO-UNDO.
DEFINE VARIABLE cFound  AS CHARACTER NO-UNDO.
DEFINE VARIABLE cFolder AS CHARACTER NO-UNDO.
DEFINE VARIABLE iDb     AS INTEGER   NO-UNDO.
DEFINE VARIABLE iTable  AS INTEGER   NO-UNDO.

ASSIGN
    cReport = ENTRY(1, SESSION:PARAMETER, "|")
    cTables = (IF NUM-ENTRIES(SESSION:PARAMETER, "|") > 1 THEN ENTRY(2, SESSION:PARAMETER, "|") ELSE "")
    cFolder = REPLACE(THIS-PROCEDURE:FILE-NAME, "~\", "/")
    cFolder = SUBSTRING(cFolder, 1, R-INDEX(cFolder, "/"))
    .

/* PROPATH rather than a full path in RUN, so a folder with spaces works */
IF cFolder <> "" THEN
    PROPATH = cFolder + "," + PROPATH.

IF NUM-DBS = 0 THEN
    PUT UNFORMATTED "ERROR no database connected" SKIP.
ELSE DO:
    DO iDb = 1 TO NUM-DBS:
        IF DBTYPE(iDb) <> "PROGRESS" THEN
            PUT UNFORMATTED "SKIPPED database " LDBNAME(iDb) " type " DBTYPE(iDb) SKIP.
        ELSE DO:
            /* the report is compiled now, against whatever DICTDB points to */
            CREATE ALIAS DICTDB FOR DATABASE VALUE(LDBNAME(iDb)).
            RUN metaschema-report.p (cReport, cTables, INPUT-OUTPUT cFound).
        END.
    END.

    IF cReport = "table" THEN
        DO iTable = 1 TO NUM-ENTRIES(cTables):
            IF LOOKUP(ENTRY(iTable, cTables), cFound) = 0 THEN
                PUT UNFORMATTED "NOT-FOUND table " ENTRY(iTable, cTables) SKIP.
        END.
END.

PUT UNFORMATTED "END-OF-REPORT" SKIP.

CATCH oError AS Progress.Lang.Error:
    PUT UNFORMATTED "ERROR " oError:GetMessage(1) SKIP.
END CATCH.
