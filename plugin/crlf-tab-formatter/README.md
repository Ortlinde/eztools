# crlf-tab-formatter

A verify-only Claude Code plugin. After every `Write`, `Edit` or `MultiEdit` it checks the edited file
against a hard spec and asks Claude to fix violations. It never writes or rewrites any file.

## Spec

- Line endings are CRLF. A line ending in a bare LF is a violation.
- Indentation uses tabs. A line whose leading whitespace contains a run of 4 or more spaces is a violation.
  Spaces after the first non-whitespace character (alignment before a trailing comment) and 1-3 leading
  spaces (such as ` * ` in block comments) are ignored.

## Scope

Only `.cs` `.shader` `.hlsl` `.cginc` `.compute` (extension matched case-insensitively).
Every other file type is ignored silently, as are missing files, directories, UTF-16 files (BOM)
and binary files (NUL byte in the first 64 KB).

## Output

No violation: the hook prints nothing. Violation: it prints a PostToolUse `{"decision":"block","reason":...}`
message with the violation counts and up to 8 example line numbers per kind. The hook always exits 0.

The message tells Claude to convert the WHOLE file, even if the violations predate the current edit
(whole-file conversion is always in scope): CRLF line endings, for example with `unix2dos <file>`
(`Edit` keeps existing line endings), and tabs for indentation. CRLF must never be converted to LF.

## Known false positive

Leading spaces inside a multi-line string literal (for example a C# verbatim `@"..."` string) are flagged
too, because the hook does not parse the language. Leave those lines alone and say so.

## File path lookup

The path is read with `jq` when available, otherwise with a `grep`/`sed` fallback that handles
JSON-escaped backslashes and quotes.

## Install

```bash
/plugin marketplace add Ortlinde/eztools
/plugin install crlf-tab-formatter@ortlinde-tools
```

## License

MIT
