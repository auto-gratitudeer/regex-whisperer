#!/usr/bin/env bash
set -euo pipefail

# Regex Whisperer - Regex test runner
# Usage: regex-test.sh '<pattern>' '<test_string>' '[flags]'
# Output: JSON with match result

PATTERN="${1:-}"
TEST_STRING="${2:-}"
FLAGS="${3:-}"

if [[ -z "$PATTERN" ]]; then
  echo '{"error": "No pattern provided"}' >&2
  exit 1
fi

if [[ -z "$TEST_STRING" ]]; then
  echo '{"error": "No test string provided"}' >&2
  exit 1
fi

# Try Node.js first
if command -v node &>/dev/null; then
  node -e "
    const pattern = process.argv[1];
    const testStr = process.argv[2];
    const flags = process.argv[3] || '';
    try {
      const re = new RegExp(pattern, flags);
      const match = re.exec(testStr);
      if (match) {
        const groups = {};
        match.forEach((g, i) => {
          if (i > 0 && g !== undefined) groups['group' + i] = g;
        });
        const result = {
          matched: true,
          fullMatch: match[0],
          index: match.index,
          groups: Object.keys(groups).length > 0 ? groups : undefined,
          input: testStr,
          pattern: pattern,
          flags: flags
        };
        console.log(JSON.stringify(result, null, 2));
      } else {
        console.log(JSON.stringify({
          matched: false,
          input: testStr,
          pattern: pattern,
          flags: flags
        }, null, 2));
      }
    } catch (e) {
      console.log(JSON.stringify({ error: e.message, pattern: pattern }, null, 2));
      process.exit(1);
    }
  " "$PATTERN" "$TEST_STRING" "$FLAGS"
elif command -v python3 &>/dev/null || command -v python &>/dev/null; then
  # Fallback to Python
  PYTHON_CMD=$(command -v python3 2>/dev/null || command -v python)
  $PYTHON_CMD -c "
import re, json, sys
pattern = sys.argv[1]
test_str = sys.argv[2]
flags_str = sys.argv[3] if len(sys.argv) > 3 else ''
flags = 0
if 'i' in flags_str: flags |= re.IGNORECASE
if 'm' in flags_str: flags |= re.MULTILINE
if 's' in flags_str: flags |= re.DOTALL
try:
    m = re.search(pattern, test_str, flags)
    if m:
        result = {'matched': True, 'fullMatch': m.group(), 'index': m.start(), 'input': test_str, 'pattern': pattern, 'flags': flags_str}
        groups = {f'group{i}': g for i, g in enumerate(m.groups(), 1) if g is not None}
        if groups: result['groups'] = groups
        print(json.dumps(result, indent=2))
    else:
        print(json.dumps({'matched': False, 'input': test_str, 'pattern': pattern, 'flags': flags_str}, indent=2))
except re.error as e:
    print(json.dumps({'error': str(e), 'pattern': pattern}, indent=2))
    sys.exit(1)
" "$PATTERN" "$TEST_STRING" "$FLAGS"
else
  echo '{"error": "Neither Node.js nor Python is available"}' >&2
  exit 1
fi
