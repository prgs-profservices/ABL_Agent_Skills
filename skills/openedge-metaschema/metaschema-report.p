/*
 * Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
 * SPDX-License-Identifier: Apache-2.0
 */

/*------------------------------------------------------------------------
    File        : metaschema-report.p
    Purpose     : Print one report about the database that the DICTDB alias
                  points to. Run by get-metaschema.p.
    Description : Reads the metaschema and virtual system tables with
                  NO-LOCK. Changes nothing.
------------------------------------------------------------------------*/

BLOCK-LEVEL ON ERROR UNDO, THROW.

DEFINE INPUT        PARAMETER pcReport AS CHARACTER NO-UNDO.
DEFINE INPUT        PARAMETER pcTables AS CHARACTER NO-UNDO.
DEFINE INPUT-OUTPUT PARAMETER pcFound  AS CHARACTER NO-UNDO.

/* values of _StorageObject._Object-type */
&SCOPED-DEFINE TableObject 1
&SCOPED-DEFINE IndexObject 2
&SCOPED-DEFINE LobObject   3

FUNCTION AreaNames RETURNS CHARACTER (piType AS INTEGER, piNumber AS INTEGER) FORWARD.

/* the connected database itself, not a schema it holds for a DataServer */
FIND DICTDB._Db NO-LOCK WHERE DICTDB._Db._Db-local.

PUT UNFORMATTED SKIP(1) "DATABASE " LDBNAME("DICTDB") SKIP.

CASE pcReport:
    WHEN "database"  THEN RUN ShowDatabase.
    WHEN "areas"     THEN RUN ShowAreas.
    WHEN "sequences" THEN RUN ShowSequences.
    WHEN "tables"    THEN RUN ShowTables.
    WHEN "table"     THEN RUN ShowNamedTables.
    OTHERWISE
        PUT UNFORMATTED "ERROR unknown report " pcReport SKIP.
END CASE.

PROCEDURE ShowDatabase:
    FOR FIRST DICTDB._DbStatus NO-LOCK:
        PUT UNFORMATTED
            "  RELEASE " DICTDB._DbStatus._DbStatus-OEVersion SKIP
            "  BLOCKSIZE " DICTDB._DbStatus._DbStatus-DbBlkSize SKIP
            "  CODEPAGE " DICTDB._DbStatus._DbStatus-Codepage SKIP
            "  COLLATION " DICTDB._DbStatus._DbStatus-Collation SKIP.
    END.

    /* _DBFeature_Enabled is a CHARACTER holding "0" or "1" */
    FOR EACH DICTDB._Database-Feature NO-LOCK
        WHERE DICTDB._Database-Feature._DBFeature_Enabled = "1":
        PUT UNFORMATTED "  FEATURE " DICTDB._Database-Feature._DBFeature_Name SKIP.
    END.
END PROCEDURE.

PROCEDURE ShowAreas:
    FOR EACH DICTDB._Area NO-LOCK:
        PUT UNFORMATTED
            "  AREA " DICTDB._Area._Area-number " " QUOTER(DICTDB._Area._Area-name)
            " TYPE " DICTDB._Area._Area-type
            " BLOCKSIZE " DICTDB._Area._Area-blocksize
            " RECORDS-PER-BLOCK " (IF DICTDB._Area._Area-recbits > 0 THEN INTEGER(EXP(2, DICTDB._Area._Area-recbits)) ELSE 0)
            " CLUSTERSIZE " DICTDB._Area._Area-clustersize SKIP.

        FOR EACH DICTDB._AreaExtent NO-LOCK
            WHERE DICTDB._AreaExtent._Area-number = DICTDB._Area._Area-number:
            PUT UNFORMATTED
                "    EXTENT " DICTDB._AreaExtent._Extent-number
                " " DICTDB._AreaExtent._Extent-path SKIP.
        END.
    END.
END PROCEDURE.

PROCEDURE ShowSequences:
    FOR EACH DICTDB._Sequence NO-LOCK
        WHERE DICTDB._Sequence._Db-recid = RECID(DICTDB._Db):
        PUT UNFORMATTED
            "  SEQUENCE " DICTDB._Sequence._Seq-Name
            " CURRENT " DYNAMIC-CURRENT-VALUE(DICTDB._Sequence._Seq-Name, LDBNAME("DICTDB"))
            " INITIAL " DICTDB._Sequence._Seq-Init
            " INCREMENT " DICTDB._Sequence._Seq-Incr
            " MIN " DICTDB._Sequence._Seq-Min
            " MAX " DICTDB._Sequence._Seq-Max
            (IF DICTDB._Sequence._Cycle-Ok THEN " CYCLE" ELSE "") SKIP.
    END.
END PROCEDURE.

PROCEDURE ShowTables:
    DEFINE VARIABLE iIndexes AS INTEGER NO-UNDO.

    /* _Tbl-Type "T" is an application table */
    FOR EACH DICTDB._File NO-LOCK
        WHERE DICTDB._File._Db-recid = RECID(DICTDB._Db)
          AND DICTDB._File._Tbl-Type = "T"
          AND DICTDB._File._Hidden = FALSE:

        iIndexes = 0.
        FOR EACH DICTDB._Index OF DICTDB._File NO-LOCK:
            iIndexes = iIndexes + 1.
        END.

        /* _numfld is one more than the number of fields */
        PUT UNFORMATTED
            "  TABLE " DICTDB._File._File-Name
            " FIELDS " DICTDB._File._numfld - 1
            " INDEXES " iIndexes
            " AREA " AreaNames({&TableObject}, DICTDB._File._File-Number) SKIP.
    END.
END PROCEDURE.

PROCEDURE ShowNamedTables:
    DEFINE VARIABLE iTable AS INTEGER   NO-UNDO.
    DEFINE VARIABLE cTable AS CHARACTER NO-UNDO.

    DO iTable = 1 TO NUM-ENTRIES(pcTables):
        cTable = ENTRY(iTable, pcTables).

        FIND DICTDB._File NO-LOCK
            WHERE DICTDB._File._Db-recid = RECID(DICTDB._Db)
              AND DICTDB._File._File-Name = cTable
              AND DICTDB._File._Owner = "PUB" NO-ERROR.
        IF NOT AVAILABLE DICTDB._File THEN
            NEXT.

        pcFound = pcFound + (IF pcFound = "" THEN "" ELSE ",") + cTable.
        PUT UNFORMATTED
            "  TABLE " DICTDB._File._File-Name
            " NUMBER " DICTDB._File._File-Number
            " CRC " DICTDB._File._CRC
            " DUMP-NAME " DICTDB._File._Dump-name
            " AREA " AreaNames({&TableObject}, DICTDB._File._File-Number) SKIP.

        RUN ShowFields.
        RUN ShowIndexes.
        RUN ShowTriggers.
    END.
END PROCEDURE.

PROCEDURE ShowFields:
    FOR EACH DICTDB._Field OF DICTDB._File NO-LOCK
        BY DICTDB._Field._Order:
        PUT UNFORMATTED
            "    FIELD " DICTDB._Field._Field-Name " " DICTDB._Field._Data-Type
            (IF DICTDB._Field._Extent > 0 THEN " EXTENT " + STRING(DICTDB._Field._Extent) ELSE "")
            (IF DICTDB._Field._Mandatory THEN " MANDATORY" ELSE "")
            (IF DICTDB._Field._Fld-case THEN " CASE-SENSITIVE" ELSE "")
            /* for a LOB, _Fld-stlen is its storage object number */
            (IF DICTDB._Field._Data-Type = "blob" OR DICTDB._Field._Data-Type = "clob"
             THEN " LOB-AREA " + AreaNames({&LobObject}, DICTDB._Field._Fld-stlen)
             ELSE "") SKIP.
    END.
END PROCEDURE.

PROCEDURE ShowIndexes:
    FOR EACH DICTDB._Index OF DICTDB._File NO-LOCK
        BY DICTDB._Index._Index-Name:
        /* _Wordidx is unknown, not 0, for an index that is not a word index */
        PUT UNFORMATTED
            "    INDEX " DICTDB._Index._Index-Name
            (IF DICTDB._File._Prime-Index = RECID(DICTDB._Index) THEN " PRIMARY" ELSE "")
            (IF DICTDB._Index._Unique THEN " UNIQUE" ELSE "")
            (IF DICTDB._Index._Wordidx = 1 THEN " WORD" ELSE "")
            (IF DICTDB._Index._Active THEN "" ELSE " INACTIVE")
            " AREA " AreaNames({&IndexObject}, DICTDB._Index._idx-num) SKIP.

        /* the "default" index of an unindexed table has no real components */
        IF DICTDB._Index._num-comp = 0 THEN
            NEXT.

        FOR EACH DICTDB._Index-Field OF DICTDB._Index NO-LOCK,
            FIRST DICTDB._Field OF DICTDB._Index-Field NO-LOCK
            BY DICTDB._Index-Field._Index-Seq:
            PUT UNFORMATTED
                "      INDEX-FIELD " DICTDB._Field._Field-Name
                (IF DICTDB._Index-Field._Ascending THEN " ASCENDING" ELSE " DESCENDING")
                (IF DICTDB._Index-Field._Abbreviate THEN " ABBREVIATED" ELSE "") SKIP.
        END.
    END.
END PROCEDURE.

PROCEDURE ShowTriggers:
    FOR EACH DICTDB._File-Trig OF DICTDB._File NO-LOCK:
        PUT UNFORMATTED
            "    TRIGGER " DICTDB._File-Trig._Event " " DICTDB._File-Trig._Proc-Name
            (IF DICTDB._File-Trig._Override THEN " OVERRIDE" ELSE "") SKIP.
    END.
END PROCEDURE.

FUNCTION AreaNames RETURNS CHARACTER (piType AS INTEGER, piNumber AS INTEGER):
    DEFINE VARIABLE cNames AS CHARACTER NO-UNDO.

    /* FOR EACH, not FIND: there can be a row for each partition */
    FOR EACH DICTDB._StorageObject NO-LOCK
        WHERE DICTDB._StorageObject._Db-recid = RECID(DICTDB._Db)
          AND DICTDB._StorageObject._Object-type = piType
          AND DICTDB._StorageObject._Object-number = piNumber,
        FIRST DICTDB._Area NO-LOCK
        WHERE DICTDB._Area._Area-number = DICTDB._StorageObject._Area-number:
        IF LOOKUP(QUOTER(DICTDB._Area._Area-name), cNames) = 0 THEN
            cNames = cNames + (IF cNames = "" THEN "" ELSE ",") + QUOTER(DICTDB._Area._Area-name).
    END.

    RETURN (IF cNames = "" THEN "?" ELSE cNames).
END FUNCTION.
