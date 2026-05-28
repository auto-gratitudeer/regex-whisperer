#!/usr/bin/env bash
set -euo pipefail

# Regex Whisperer - Generate regex from sample text and description
# Usage: regex-generate.sh '<sample_text>' '<description>' '<target_part>'
# Output: JSON with analysis of the sample

SAMPLE_TEXT="${1:-}"
DESCRIPTION="${2:-}"
TARGET_PART="${3:-}"

if [[ -z "$SAMPLE_TEXT" ]]; then
  echo '{"error": "No sample text provided"}' >&2
  exit 1
fi

# Try to find the target in the sample and show context
if [[ -n "$TARGET_PART" ]]; then
  # Escape special chars for grep
  ESCAPED=$(echo "$TARGET_PART" | sed 's/[[\.*^$()+?{|]/\\&/g')
  MATCH_LINE=$(echo "$SAMPLE_TEXT" | grep -n "$ESCAPED" 2>/dev/null | head -1 || true)
  if [[ -n "$MATCH_LINE" ]]; then
    LINE_NUM=$(echo "$MATCH_LINE" | cut -d: -f1)
    CONTENT=$(echo "$MATCH_LINE" | cut -d: -f2-)
    echo "{\"found\": true, \"line\": $LINE_NUM, \"content\": \"$CONTENT\", \"target\": \"$TARGET_PART\", \"description\": \"$DESCRIPTION\"}"
  else
    echo "{\"found\": false, \"target\": \"$TARGET_PART\", \"sample\": \"$SAMPLE_TEXT\", \"description\": \"$DESCRIPTION\"}"
  fi
else
  # Just analyze the sample text
  echo "{\"sample\": \"$SAMPLE_TEXT\", \"description\": \"$DESCRIPTION\", \"hint\": \"Provide a target_part to generate regex for extraction\"}"
fi
