---
name: abl-pitfalls
description: Traps in OpenEdge ABL that catch people and agents who know other languages, including code that compiles but does the wrong thing, and a script that checks whether a name is safe to use. Use before writing or changing ABL code, when choosing variable, field or method names, and when ABL behaves unexpectedly or gives a puzzling compile error.
license: Apache-2.0
allowed-tools: Read, Grep, Glob, Write, Bash, PowerShell
compatibility: The reference applies on any platform; the name check needs Windows, PowerShell 5.1+, OpenEdge DLC
---

<!--
abl-pitfalls: Common traps when writing OpenEdge ABL, and a check for unsafe names.

Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
SPDX-License-Identifier: Apache-2.0
-->

# ABL pitfalls

Everything here was observed on OpenEdge 12.8.12, Windows. It is not quoted from Progress documentation. On another release, test before relying on it.

## Check names before using them

Many ordinary words are reserved in ABL, as are many of their abbreviations (`col` is `COLUMNS`). A few other built-in words compile, but reading your variable, parameter, class data member or property then returns the built-in value instead of yours.

Do not rely on memory or a word list. Check the names you intend to use, especially single English words:

```powershell
powershell.exe -NoProfile -File <skill-dir>\check-abl-names.ps1 -Name rowIndex,time,guid -Dlc <DLC>
```

`<skill-dir>` is the folder containing this SKILL.md. Determine DLC with the **get-project-dlc** skill. The script needs no database. It writes the names into small probe programs, which it compiles and runs in a new temporary folder that it then removes. It accepts only identifier characters in a name. It runs only on Windows; on other platforms, prefer the compound names described below.

| Output | Meaning |
|---|---|
| `OK name` | Safe as a variable, parameter, temp-table field, method, class data member and property |
| `REJECTED name as ...` | Will not compile in the positions listed (`member` is a class data member) |
| `SHADOWED name as ...` | **Compiles in the positions listed, but reading it does not give back your value.** A parameter behaves like a variable. Rename it |

Exit code 0 means every name is safe, 1 means at least one is not, 2 means invalid input and 3 means the check did not run properly. If PowerShell refuses to run the script because of the execution policy, tell the user. Do not override the policy yourself.

Examples: `mtime`, `guid` and `timezone` are shadowed. `time` and `text` are rejected. `error` and `stop` are accepted as variables but rejected as method names. One name can get both results: `terminal` is rejected as a variable and shadowed as a property.

When a name is unsafe, use a compound one: `rowIndex`, `elapsedTime`, `messageText`.

A method can also take the name of a built-in function. It then replaces the function inside its own class: with a method `length`, `length("abcd")` in that class calls the method. The script does not report this, so avoid naming methods after built-in functions.

## Errors can be lost

Put `BLOCK-LEVEL ON ERROR UNDO, THROW.` at the top of every new class and procedure, after any `USING` statements. Without it, in a class method, a `.p` file run with `RUN`, an internal procedure or a user-defined function:

| In the called code | Without `BLOCK-LEVEL` | With it |
|---|---|---|
| `UNDO, THROW NEW ...` | The message is printed and the **caller carries on as if the call succeeded** | The caller catches it |
| `UNDO, THROW` inside a `DO TRANSACTION` block | The message is printed and the code carries on after the block | The caller catches it |
| A run-time error, such as `INTEGER("abc")` | The message is printed and the rest of the routine is skipped, so the caller carries on. Inside a `DO TRANSACTION` or `REPEAT` block, only the rest of the block is skipped | The caller catches it |

Without `BLOCK-LEVEL`, a user-defined function returns `?` when the error is in its body, and its normal value when the error is inside a `DO TRANSACTION` block.

The statement must be in the file that raises the error: having it in the caller does not help. Adding it to existing code changes how errors travel, so ask before doing that.

## Compiles, but surprises

| Code | Result | If you need otherwise |
|---|---|---|
| `"abc" = "ABC"` | `yes`: comparison ignores case | `COMPARE(a, "EQ", b, "RAW")`, or a `CASE-SENSITIVE` variable |
| `"a " = "a"`, `" " = ""` | `yes`: trailing blanks are ignored | `COMPARE(..., "RAW")`, or test `LENGTH` |
| `"Name: " + cName` when `cName` is `?` | `?`: one unknown value makes the whole string unknown | Test for `?` first. `SUBSTITUTE` writes `?` in place instead |
| `iHalf = 7 / 2` with an `INTEGER` variable | `4`: rounded, not truncated | `TRUNCATE(7 / 2, 0)` gives 3. There is no `DIV` operator; the remainder is `MODULO` |
| `DO i = 1 TO n:` | `n` is evaluated again on every pass | Copy it to a variable the loop does not change |
| `"a~ob"` | `"aob"`: `~` is the escape character | Write `~~` for a tilde |
| `SUBSTITUTE("A && B", ...)` | `A & B`. A single `&` followed by a space raises error 2920 | Write `&&` for each `&` you want |
| `x MATCHES "a[0-9]"` | No character classes | `.` is any one character and `*` is any run of characters. For a literal dot write `"~~."` in a string |

A `CHARACTER` value cannot exceed 32000 bytes: concatenating past it raises error 11678. Use `LONGCHAR` for anything that grows with the data.

## Puzzling compile errors

| Cause | Error | Fix |
|---|---|---|
| `{` in a string literal is read as an include reference, for example `"{x}"` | `"x" was not found. (293)` | Write `~{` |
| `/*` inside a comment, for example `src/*.p`: comments nest | `An open comment string (/*) was found, but no closing string. (134)` | Reword, or use a `//` comment |
| `*/` inside a comment, even between quotes, ends the comment | Various, on a later line | Reword |
| A `LONGCHAR` temp-table field | `Temp-tables and workfiles do not support the LONGCHAR data type. (11406)` | Use `CLOB` and `COPY-LOB` |

## ABLUnit

For ABLUnit traps, such as legacy annotation names and inherited `@Test` methods, see the **create-ablunit-tests** skill (`annotations-reference.md`).

## Script integrity

Verify the bundled scripts before first use: `Get-FileHash <file> -Algorithm SHA256` and compare to the values below. If a hash does not match, stop and review the file before executing.

| File | SHA-256 |
|---|---|
| `check-abl-names.p` | `2ACC6910C115EAC4578D84B2BF9DF0A2BB5E1A85615B4DADD97C7EBC49D555C3` |
| `check-abl-names.ps1` | `CD75E5D2C2AEA50972F803296E525AE22F10125BAF98F456A9156EDD74CEE495` |
