#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

[ -n "${DT_API_KEY:-}" ] || fail "api-key is empty. Add your DomainTrips key as a repository secret. Create one at https://domaintrips.com/api-keys"
echo "::add-mask::$DT_API_KEY"
[[ "${DT_TOOL:-}" =~ ^[a-z0-9-]+$ ]] || fail "tool must be a tool name such as ssl-checker."
printf '%s' "${DT_INPUT:-}" | jq -e 'type == "object"' >/dev/null 2>&1 || fail 'input must be a JSON object, for example {"host":"example.com"}.'

body=$(mktemp)
trap 'rm -f "$body"' EXIT

status=$(curl -sS -o "$body" -w '%{http_code}' --max-time 180 -X POST "${DT_API_URL%/}/tools/$DT_TOOL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $DT_API_KEY" \
  -H "User-Agent: domaintrips-action/1" \
  --data "$DT_INPUT") || fail "Could not reach the DomainTrips API."

if [ "$status" != "200" ]; then
  msg=$(jq -r '.error // empty' "$body" 2>/dev/null || true)
  fail "DomainTrips returned HTTP $status${msg:+: $msg}"
fi

grade=$(jq -r '.data.grade // empty' "$body")
score=$(jq -r '.data.score // empty' "$body")
delim="DT_EOF_${RANDOM}${RANDOM}"
{
  echo "result<<$delim"
  jq -c '.data' "$body"
  echo "$delim"
  echo "grade=$grade"
  echo "score=$score"
} >> "$GITHUB_OUTPUT"

{
  echo "### DomainTrips: $DT_TOOL"
  if [ -n "$grade" ]; then echo "- Grade: **$grade**"; fi
  if [ -n "$score" ]; then echo "- Score: **$score**"; fi
  echo
  echo "<details><summary>Full result</summary>"
  echo
  echo '```json'
  jq '.data' "$body"
  echo '```'
  echo "</details>"
} >> "$GITHUB_STEP_SUMMARY"

grades=(A+ A A- B+ B B- C+ C C- D+ D D- F)
rank() {
  local i
  for i in "${!grades[@]}"; do
    if [ "${grades[$i]}" = "$1" ]; then
      echo "$i"
      return
    fi
  done
  echo -1
}

if [ -n "${DT_MIN_GRADE:-}" ]; then
  want=$(rank "$DT_MIN_GRADE")
  [ "$want" -ge 0 ] || fail "min-grade must be one of: ${grades[*]}"
  [ -n "$grade" ] || fail "$DT_TOOL does not return a grade, so min-grade cannot be used with it."
  got=$(rank "$grade")
  if [ "$got" -lt 0 ] || [ "$got" -gt "$want" ]; then
    fail "Grade $grade is below the minimum $DT_MIN_GRADE."
  fi
fi

if [ -n "${DT_MIN_SCORE:-}" ]; then
  [[ "$DT_MIN_SCORE" =~ ^[0-9]+$ ]] || fail "min-score must be a whole number from 0 to 100."
  [ -n "$score" ] || fail "$DT_TOOL does not return a score, so min-score cannot be used with it."
  if ! awk -v a="$score" -v b="$DT_MIN_SCORE" 'BEGIN { exit !(a + 0 >= b + 0) }'; then
    fail "Score $score is below the minimum $DT_MIN_SCORE."
  fi
fi

echo "DomainTrips $DT_TOOL passed${grade:+ with grade $grade}."
