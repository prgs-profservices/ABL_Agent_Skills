/*
 * Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
 * SPDX-License-Identifier: Apache-2.0
 */

/*------------------------------------------------------------------------
    File        : get-index-definitions.p
    Purpose     : Print the index definitions of the named tables, read from
                  the metaschema of every connected database.
    Syntax      : _progres <connect parameters> -b -p get-index-definitions.p
                  -param "table1,table2"
    Description : Reads _File, _Index, _Index-field and _Field with NO-LOCK.
                  Changes nothing.
------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE VARIABLE cTables AS CHARACTER NO-UNDO.
DEFINE VARIABLE cFound  AS CHARACTER NO-UNDO.
DEFINE VARIABLE iDb     AS INTEGER   NO-UNDO.
DEFINE VARIABLE iTable  AS INTEGER   NO-UNDO.

cTables = SESSION:PARAMETER.

IF NUM-DBS = 0 THEN
    PUT UNFORMATTED "ERROR no database connected" SKIP.
ELSE DO:
    DO iDb = 1 TO NUM-DBS:
        IF DBTYPE(iDb) <> "PROGRESS" THEN
            PUT UNFORMATTED "SKIPPED database " LDBNAME(iDb) " type " DBTYPE(iDb) SKIP.
        ELSE DO iTable = 1 TO NUM-ENTRIES(cTables):
            RUN ShowTable(LDBNAME(iDb), ENTRY(iTable, cTables)).
        END.
    END.

    DO iTable = 1 TO NUM-ENTRIES(cTables):
        IF LOOKUP(ENTRY(iTable, cTables), cFound) = 0 THEN
            PUT UNFORMATTED "NOT-FOUND table " ENTRY(iTable, cTables) SKIP.
    END.
END.

PUT UNFORMATTED "END-OF-SCHEMA" SKIP.

CATCH oError AS Progress.Lang.Error:
    PUT UNFORMATTED "ERROR " oError:GetMessage(1) SKIP.
END CATCH.

PROCEDURE ShowTable:
    DEFINE INPUT PARAMETER pcDb    AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER pcTable AS CHARACTER NO-UNDO.

    DEFINE VARIABLE hFile  AS HANDLE NO-UNDO.
    DEFINE VARIABLE hIndex AS HANDLE NO-UNDO.
    DEFINE VARIABLE hQuery AS HANDLE NO-UNDO.

    CREATE BUFFER hFile FOR TABLE pcDb + "._File".
    CREATE BUFFER hIndex FOR TABLE pcDb + "._Index".

    /* _Tbl-type "T" is an application table */
    hFile:FIND-FIRST(SUBSTITUTE("WHERE _File._File-name = &1 AND _File._Tbl-type = 'T'",
                                QUOTER(pcTable)), NO-LOCK) NO-ERROR.

    IF hFile:AVAILABLE THEN DO:
        cFound = cFound + (IF cFound = "" THEN "" ELSE ",") + pcTable.
        PUT UNFORMATTED SKIP(1)
            "TABLE " pcDb "." hFile::_File-name SKIP.

        /* by name: definition order does not affect database tables */
        CREATE QUERY hQuery.
        hQuery:SET-BUFFERS(hIndex).
        hQuery:QUERY-PREPARE(SUBSTITUTE("FOR EACH _Index NO-LOCK WHERE _Index._File-recid = &1 BY _Index._Index-name",
                                        STRING(hFile:RECID))).
        hQuery:QUERY-OPEN().

        DO WHILE hQuery:GET-NEXT():
            PUT UNFORMATTED
                "  INDEX " STRING(hIndex::_Index-name)
                (IF hFile::_Prime-Index = hIndex:RECID THEN " PRIMARY" ELSE "")
                (IF hIndex::_Unique THEN " UNIQUE" ELSE "")
                (IF hIndex::_Wordidx > 0 THEN " WORD" ELSE "")
                (IF hIndex::_Active THEN "" ELSE " INACTIVE") SKIP.
            RUN ShowFields(pcDb, hIndex:RECID).
        END.

        hQuery:QUERY-CLOSE().
        DELETE OBJECT hQuery.
    END.

    FINALLY:
        DELETE OBJECT hIndex NO-ERROR.
        DELETE OBJECT hFile NO-ERROR.
    END FINALLY.
END PROCEDURE.

PROCEDURE ShowFields:
    DEFINE INPUT PARAMETER pcDb    AS CHARACTER NO-UNDO.
    DEFINE INPUT PARAMETER piIndex AS RECID     NO-UNDO.

    DEFINE VARIABLE hIndexField AS HANDLE NO-UNDO.
    DEFINE VARIABLE hField      AS HANDLE NO-UNDO.
    DEFINE VARIABLE hQuery      AS HANDLE NO-UNDO.

    CREATE BUFFER hIndexField FOR TABLE pcDb + "._Index-field".
    CREATE BUFFER hField FOR TABLE pcDb + "._Field".

    CREATE QUERY hQuery.
    hQuery:SET-BUFFERS(hIndexField).
    hQuery:QUERY-PREPARE(SUBSTITUTE("FOR EACH _Index-field NO-LOCK WHERE _Index-field._Index-recid = &1 BY _Index-field._Index-seq",
                                    STRING(piIndex))).
    hQuery:QUERY-OPEN().

    DO WHILE hQuery:GET-NEXT():
        hField:FIND-FIRST("WHERE RECID(_Field) = " + STRING(hIndexField::_Field-recid), NO-LOCK).
        PUT UNFORMATTED
            "    INDEX-FIELD " STRING(hField::_Field-name)
            (IF hIndexField::_Ascending THEN " ASCENDING" ELSE " DESCENDING")
            (IF hIndexField::_Abbreviate THEN " ABBREVIATED" ELSE "")
            (IF hField::_Fld-case THEN " CASE-SENSITIVE" ELSE "") SKIP.
    END.

    hQuery:QUERY-CLOSE().
    DELETE OBJECT hQuery.

    FINALLY:
        DELETE OBJECT hField NO-ERROR.
        DELETE OBJECT hIndexField NO-ERROR.
    END FINALLY.
END PROCEDURE.
