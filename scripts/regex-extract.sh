#!/usr/bin/env bash
set -euo pipefail

# Regex Whisperer - Extract regex patterns from source code
# Usage: regex-extract.sh '<file_path>' '[language]'
# Output: JSON array of found regex patterns

FILE_PATH="${1:-}"
LANGUAGE="${2:-auto}"

if [[ -z "$FILE_PATH" ]]; then
  echo '{"error": "No file path provided"}' >&2
  exit 1
fi

if [[ ! -f "$FILE_PATH" ]]; then
  echo "{\"error\": \"File not found: $FILE_PATH\"}" >&2
  exit 1
fi

# Auto-detect language from extension if not specified
if [[ "$LANGUAGE" == "auto" ]]; then
  EXT="${FILE_PATH##*.}"
  case "$EXT" in
    js|jsx|mjs|cjs) LANGUAGE="javascript" ;;
    ts|tsx|mts|cts) LANGUAGE="typescript" ;;
    py|pyw) LANGUAGE="python" ;;
    go) LANGUAGE="go" ;;
    rs) LANGUAGE="rust" ;;
    java) LANGUAGE="java" ;;
    rb) LANGUAGE="ruby" ;;
    php) LANGUAGE="php" ;;
    *) LANGUAGE="unknown" ;;
  esac
fi

# Use grep to find lines that likely contain regex patterns
# This is a heuristic approach - Claude will do the final analysis
PATTERNS_FOUND=()

case "$LANGUAGE" in
  javascript|typescript)
    # JS/TS regex patterns: /pattern/flags
    while IFS= read -r line; do
      if [[ -n "$line" ]]; then
        PATTERNS_FOUND+=("$line")
      fi
    done < <(grep -nE '(=new RegExp\(|/\^|/\$|/\.\*|/\.\+|/\[|/\(|/\?|\bmatch\b|\btest\b|\breplace\b|\bsplit\b|/[^/]{3,}/[gimsuy]*)' "$FILE_PATH" 2>/dev/null || true)
    ;;
  python)
    # Python regex patterns: re.compile(), re.match(), re.search(), re.findall()
    while IFS= read -r line; do
      if [[ -n "$line" ]]; then
        PATTERNS_FOUND+=("$line")
      fi
    done < <(grep -nE "(re\.(compile|match|search|findall|sub|split|fullmatch)\()" "$FILE_PATH" 2>/dev/null || true)
    ;;
  go)
    # Go regex patterns: regexp.Compile(), regexp.MustCompile()
    while IFS= read -r line; do
      if [[ -n "$line" ]]; then
        PATTERNS_FOUND+=("$line")
      fi
    done < <(grep -nE "(regexp\.(Compile|MustCompile)\()" "$FILE_PATH" 2>/dev/null || true)
    ;;
  rust)
    # Rust regex patterns: Regex::new(), regex!()
    while IFS= read -r line; do
      if [[ -n "$line" ]]; then
        PATTERNS_FOUND+=("$line")
      fi
    done < <(grep -nE "(Regex::new\()" "$FILE_PATH" 2>/dev/null || true)
    ;;
  *)
    # Generic: try to find common regex-related patterns
    while IFS= read -r line; do
      if [[ -n "$line" ]]; then
        PATTERNS_FOUND+=("$line")
      fi
    done < <(grep -nE "(regex|regexp|RegExp|re\.(compile|match|search)|Pattern|/[^/\n]{5,}/)" "$FILE_PATH" 2>/dev/null || true)
    ;;
esac

# Output as JSON
echo "["
first=true
for pattern in "${PATTERNS_FOUND[@]+"${PATTERNS_FOUND[@]}"}"; do
  $first || echo ","
  first=false
  # Escape the line for JSON
  escaped=$(echo "$pattern" | sed 's/\\/\\\\/g; s/"/\\"/g')
  echo "  \"$escaped\""
done
echo ""
echo "]"
