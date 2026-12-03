# ADM2 object specifics (and ADM1 notes)

Continues `adm2.md` (object types, `adm-create-objects`, properties, overrides).

## 5. SDO specifics

- Query metadata lives in `_QUERY-BLOCK QUERY Query-Main` (`Query rebuild information for SmartDataObject Query-Main`) — format in `queries-browse.md` (SDO column order). Preprocessors: `QUERY-NAME`, `INTERNAL-TABLES`, `ENABLED-FIELDS`, `ENABLED-FIELDS-IN-<table>`, `DATA-FIELDS`, `DATA-FIELDS-IN-<table>`, `MANDATORY-FIELDS`, `ASSIGN-LIST`, `APPLICATION-SERVICE`, `DATA-FIELD-DEFS`, `OPEN-QUERY-Query-Main`, `TABLES-IN-QUERY-Query-Main`.
- `DB-REQUIRED`: DB-access code is wrapped in `{&DB-REQUIRED-START}` … `{&DB-REQUIRED-END}` so the client-side `.r` (compiled without DB) excludes it. Procedures/functions that touch the DB carry the `_DB-REQUIRED` tag in their block header. Keep this when adding server-side logic.
- **Calculated fields**: defined in the SDO column editor; their formulas are generated in `PROCEDURE DATA.CALCULATE` (special `DATA.CALCULATE`). Do not hand-edit it. If the formula is too complex for the column editor, call a user function from the calculated-field expression (a `_FUNCTION` block in the SDO) instead.
- **Validation hooks** (define them as internal procedures in the SDO or its Data Logic Procedure):
  - Field level: `PROCEDURE <fieldName>Validate : DEFINE INPUT PARAMETER pcValue AS CHARACTER NO-UNDO.` — return a non-empty string (`RETURN "message".`) to signal an error.
  - Row level (client side, on RowObject): `rowObjectValidate`.
  - Transaction level (server side, within/around the DB transaction): `preTransactionValidate`, `beginTransactionValidate`, `endTransactionValidate`, `postTransactionValidate`; and per action `createPreTransValidate`, `writePreTransValidate`, `deletePreTransValidate`, `createBeginTransValidate`, `writeBeginTransValidate`, `deleteBeginTransValidate`, `writeEndTransValidate`, `writePostTransValidate`, etc.
  - Return an error message (or `RETURN ERROR "msg"`) to reject; messages reach the UI via `addMessage`/`showDataMessages`.
- **Data Logic Procedure** (`<sdo>_cl.p` / logic procedure): optional `.p` holding validation/business logic so it can run on client and server; referenced by the SDO property `DataLogicProcedure`.
- SDO instance properties commonly set in `constructObject`: `AppService`, `ASUsePrompt`, `ASInfo`, `ForeignFields` (`child.field,parent.field` pairs), `RowsToBatch`, `CheckCurrentChanged`, `RebuildOnRepos`, `ServerOperatingMode`, `DestroyStateless`, `DisconnectAppServer`, `ObjectName`, `OpenOnInit`, `PromptColumns`, `PromptOnDelete`.

## 6. SmartDataViewer specifics

- Widgets are `RowObject.<field>` placed in `DEFINE FRAME F-Main` (frame option `USE-DICT-EXPS`, `NO-AUTO-VALIDATE`). Labels/formats come from RowObject unless overridden.
- Preprocessors: `ENABLED-FIELDS`, `DISPLAYED-FIELDS`, `ENABLED-TABLES`/`FIRST-ENABLED-TABLE` = `RowObject`, `ENABLED-OBJECTS`/`DISPLAYED-OBJECTS` for non-field widgets, and the first custom list renamed `ADM-ASSIGN-FIELDS` (fields assigned but not enabled).
- Non-RowObject widgets (local variables, buttons) behave as in any window: enable/disable them in `enableFields`/`disableFields` overrides.
- To add a field: it must exist in the SDO (`RowObject`) first → re-save SDO (regenerates the `.i`) → add `RowObject.<field>` to the viewer frame, to `ENABLED-FIELDS`/`DISPLAYED-FIELDS` (and Runtime Attributes flags if not enabled) → recompile.
- SmartDataFields (lookups, dynamic combos) are SmartObject instances inside the viewer created in its own `adm-create-objects`, with `FieldName`, `DisplayedField`, `KeyField`, `QueryTables`, `BaseQueryString`… instance properties; they map to a RowObject field.
- Field-level triggers use `ON LEAVE OF RowObject.<field> IN FRAME F-Main`.

## 7. SmartDataBrowser specifics

- Browse `br_table` over `RowObject`, with `_DISPLAY-FIELDS br_table bTable _STRUCTURED` (generated from `_FldNameList`, `Temp-Tables.RowObject.<field>`) and frame `F-Main`.
- Typical triggers on `br_table` (`ROW-ENTRY`, `ROW-LEAVE`, `VALUE-CHANGED`, `DEFAULT-ACTION`, `START-SEARCH`, `OFF-END`, `OFF-HOME`) include standard ADM2 includes such as `{src/adm2/brschnge.i}`, `{src/adm2/brsentry.i}`, `{src/adm2/brsleave.i}`, `{src/adm2/brsscrol.i}`, `{src/adm2/brsoffnd.i}`, `{src/adm2/brsoffhm.i}`. Keep these includes when adding code to those triggers.

## 8. Toolbars and panels

`adm2/dyntoolbar.w` (SmartToolbar) uses `ActionGroups` (`Tableio,Navigation`…), `TableIOType` (`Save`/`Update`), `SupportedLinks`, `Menu`, `Toolbar`, `FlatButtons`. Navigation link → SDO; TableIo link → viewer/browser. Custom actions are defined through the toolbar's action definitions or by publishing events from custom buttons in the container.

## 9. ADM1 (legacy) quick notes

- Version header `… GUI ADM1`; includes under `src/adm/method/*.i` and `src/adm/template/*.i` (`windowmn.i`, `dialogmn.i`, `row-head.i`, `row-end.i`, `snd-head.i`, `snd-end.i`…).
- `adm-create-objects` uses `RUN init-object IN THIS-PROCEDURE (INPUT 'file.w':U, INPUT FRAME f:HANDLE, INPUT 'Attr = value,…':U, OUTPUT h_x).`, `RUN set-position IN h_x (row, col)`, `RUN set-size IN h_x (h, w)`, `RUN add-link IN adm-broker-hdl (h_src, 'Record':U, h_tgt).`, `RUN adjust-tab-order IN adm-broker-hdl (…)`, pages via `RUN get-attribute IN THIS-PROCEDURE ('Current-Page':U)`.
- Methods are dispatched: `RUN dispatch IN THIS-PROCEDURE ('initialize':U).` Overrides are `local-<method>` procedures that call `RUN dispatch IN THIS-PROCEDURE ('<method>':U).` for the standard behaviour (e.g. `local-initialize`, `local-enable`, `local-assign-record`, `local-display-fields`, `local-destroy`).
- Generated procedures `adm-row-available` (`_ADM-ROW-AVAILABLE`) and `send-records` (`_ADM-SEND-RECORDS`) handle External Tables (`EXTERNAL-TABLES`, `Record` links). Attributes via `get-attribute`/`set-attribute-list`.
