#!/bin/bash
# crlf-tab-formatter hook (PostToolUse on Write|Edit|MultiEdit)
#
# Verify-only: reads the edited Unity source file and blocks when it violates
# the spec (CRLF line endings, tab indentation). It never writes any file.
# Prints nothing when the file is fine, skipped, or on any error; always exits 0.

extract_file_path() {
  local input="$1" path=""
  if command -v jq >/dev/null 2>&1; then
    # -j avoids the trailing newline; native Windows jq may still emit CR, so strip it
    path=$(printf '%s' "$input" | jq -j '.tool_input.file_path // .tool_input.filePath // empty' 2>/dev/null)
    path="${path//$'\r'/}"
  fi
  if [ -z "$path" ]; then
    # Fallback without jq: the first "file_path" key is the tool_input one.
    # Pure bash on purpose: every extra process costs ~0.1-0.3 s under Git Bash.
    [[ $input =~ \"file_?[pP]ath\"[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\.)*)\" ]] || return 0
    path="${BASH_REMATCH[1]}"
    path="${path//\\\\/$'\x01'}"
    path="${path//\\\"/\"}"
    path="${path//\\\//\/}"
    # Any escape left over (\n, \uXXXX, ...) cannot be decoded safely, so give up
    case "$path" in *\\*) return 0 ;; esac
    path="${path//$'\x01'/\\}"
  fi
  # Backslashes work as separators only on Windows; forward slashes work everywhere
  printf '%s' "${path//\\//}"
}

is_checked_extension() {
  local base="${1##*/}"
  [[ "$base" == *.* ]] || return 1
  case "${base##*.}" in
    [cC][sS]|[sS][hH][aA][dD][eE][rR]|[hH][lL][sS][lL]|[cC][gG][iI][nN][cC]|[cC][oO][mM][pP][uU][tT][eE]) return 0 ;;
  esac
  return 1
}

# One read-only awk pass. Prints "SKIP" for UTF-16 (BOM) or binary files (NUL in the
# first 64 KB), otherwise "<lf_count>|<lf_examples>|<indent_count>|<indent_examples>"
# with at most 8 comma-joined example line numbers per kind.
scan_file() {
  LC_ALL=C awk -v BINMODE=3 '
    function note(kind, n) {
      cnt[kind]++
      if (cnt[kind] <= 8) ex[kind] = ex[kind] (cnt[kind] > 1 ? ", " : "") n
      else if (cnt[kind] == 9) ex[kind] = ex[kind] ", ..."
    }
    BEGIN { nul = sprintf("%c", 0) }
    {
      if (NR == 1) {
        two = substr($0, 1, 2)
        if (two == "\377\376" || two == "\376\377") { skip = 1; exit }
      }
      if (seen < 65536) {
        if (index($0, nul) > 0) { skip = 1; exit }
        seen += length($0) + 1
      }
      line = $0
      if (NR == 1 && substr(line, 1, 3) == "\357\273\277") line = substr(line, 4)
      if (line ~ /^[\t ]*    /) note("i", NR)
      if ($0 !~ /\r$/) bare[NR] = 1
      last_rt = RT
    }
    END {
      if (skip) { print "SKIP"; exit }
      for (n = 1; n <= NR; n++) {
        if (!(n in bare)) continue
        if (n == NR && last_rt == "") continue
        note("l", n)
      }
      print cnt["l"] + 0 "|" ex["l"] "|" cnt["i"] + 0 "|" ex["i"]
    }' "$1"
}

build_message() {
  local file="$1" result="$2" lf lfex ind index msg parts=""
  IFS='|' read -r lf lfex ind index <<< "$result"
  [ "$lf" -gt 0 ] && parts="$lf lines with LF endings (e.g. lines $lfex)"
  if [ "$ind" -gt 0 ]; then
    [ -n "$parts" ] && parts="$parts; "
    parts="${parts}$ind lines indented with spaces (e.g. lines $index)"
  fi
  [ -z "$parts" ] && return 1
  msg="$file: CRLF/tab spec violation: $parts. Convert the WHOLE file (always in scope, even if the violations predate your edit): CRLF line endings, e.g. \`unix2dos <file>\` (Edit keeps existing line endings), and tabs for indentation. Never convert CRLF to LF. If a flagged line is inside a multi-line string literal, leave it and say so."
  msg="${msg//\\/\\\\}"
  msg="${msg//\"/\\\"}"
  printf '{"decision":"block","reason":"%s"}\n' "$msg"
}

main() {
  local input file_path result
  # read returns non-zero at EOF (no NUL terminator), which is expected
  IFS= read -r -d '' input
  file_path=$(extract_file_path "$input")
  [ -n "$file_path" ] && [ -f "$file_path" ] || return 0
  is_checked_extension "$file_path" || return 0
  result=$(scan_file "$file_path") || return 0
  [ "$result" = SKIP ] && return 0
  build_message "$file_path" "$result"
}

main 2>/dev/null
exit 0
