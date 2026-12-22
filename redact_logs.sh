#!/bin/bash
# Replace password values in the downloaded log data with <redacted>, before the report reads it.
# This cleans the local files only; the events stored in CloudWatch are not changed.
set -euo pipefail

files=("$@")
[ ${#files[@]} -gt 0 ] || files=(log_run*.json)

perl -pi -e '
  # quoted values:  "pwd":"x"   \"password\": \"x\"   pwd=%27x%27
  s/((?:pwd|password)(?:\\*["\x27])?\s*(?:=|:|%3D)\s*)(\\*["\x27]|%27)(?!<redacted>)(.*?)\2/$1$2<redacted>$2/gi;
  # bare values:  pwd=x
  s/((?:pwd|password)\s*(?:=|%3D)\s*)(?!<redacted>|%27)[^&\s"\x27\\,}]+/$1<redacted>/gi;
' "${files[@]}"
