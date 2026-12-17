#!/usr/bin/env bash
# Run from anywhere; tests plan-images.sh against the repo's manifests.
set -uo pipefail
cd "$(dirname "$0")/../.."
plan=.github/scripts/plan-images.sh
fail=0
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT

# check <label> <expected sorted tags> <plan args...>; changed paths come from $CHANGED (newline-separated)
check() {
  local label="$1" want="$2"; shift 2
  printf '%s' "${CHANGED:-}" >"$tmp"
  local got
  got="$(bash "$plan" "$@" 2>&1 | jq -r '[.[].tag] | sort | join(" ")' 2>&1)"
  if [[ "$got" == "$want" ]]; then echo "PASS $label"; else echo "FAIL $label: want [$want] got [$got]"; fail=1; fi
}

ALL="debian debian-12 java-25 java-lts mono-latest postgresql python-3 python-3.11 python-3.12 python-3.13 python-3.14 python-3.15 redis ubuntu ubuntu-24.04 wine-11-stable wine-common wine-devel wine-stable wine-staging"
WINE4="wine-11-stable wine-devel wine-stable wine-staging"

check "no --changed -> all" "$ALL" images.json
CHANGED=$'README.md\n'                          check "README.md" "" images.json --changed "$tmp"
CHANGED=$'java/Dockerfile\n'                    check "java/Dockerfile" "java-25 java-lts" images.json --changed "$tmp"
CHANGED=$'wine/Dockerfile\n'                    check "wine/Dockerfile" "$WINE4" images.json --changed "$tmp"
CHANGED=$'scripts/wine/get-wine-debs.sh\n'      check "scripts/wine" "wine-11-stable wine-common wine-devel wine-stable wine-staging" images.json --changed "$tmp"
CHANGED=$'base/Dockerfile\n'                    check "base/Dockerfile" "$ALL" images.json --changed "$tmp"
CHANGED=$'images.json\n'                        check "images.json" "$ALL" images.json --changed "$tmp"
CHANGED=$'scripts/base/ampstart.sh\n'           check "scripts/base" "$ALL" images.json --changed "$tmp"
CHANGED=$'scripts/apps/redis/ampstart-hook.sh\n' check "redis script" "redis" images.json --changed "$tmp"
CHANGED=$'amp3/base/Dockerfile\n'               check "amp3 path on root manifest" "" images.json --changed "$tmp"
CHANGED=$'amp3/base/Dockerfile\n'               check "amp3 path on amp3 manifest" "$(bash "$plan" amp3/images.json | jq -r '[.[].tag]|sort|join(" ")')" amp3/images.json --changed "$tmp"
CHANGED=""                                      check "named tag redis" "redis" images.json redis
CHANGED=$'base/Dockerfile\n'                    check "named tag wins over changes" "redis" images.json --changed "$tmp" redis

bash "$plan" images.json nosuchtag >/dev/null 2>&1 && { echo "FAIL unknown tag accepted"; fail=1; } || echo "PASS unknown tag rejected"
bash "$plan" missing.json >/dev/null 2>&1 && { echo "FAIL missing manifest accepted"; fail=1; } || echo "PASS missing manifest rejected"

# amp3 equivalence: live-run the workflow's original inline jq (embedded) and compare minus .name
legacy="$(jq -c --argjson only '[]' '
  .repository as $repo
  | (reduce .images[] as $i ({}; .[$i.tag] = (if ($i.from // null) == null then 0 else .[$i.from] + 1 end))) as $level
  | [ .images[]
      | . as $i
      | select(($only | length) == 0 or any($only[]; . == $i.tag))
      | { tag: $i.tag,
          level: $level[$i.tag],
          dockerfile: $i.dockerfile,
          platforms: ($i.platforms | join(",")),
          refs: ([$i.tag] + ($i.aliases // []) | map("\($repo):\(.)") | join("\n")),
          args: ((($i.args // {}) | to_entries | map("\(.key)=\(.value)"))
                 + (if ($i.from // null) != null then ["AMPBASE=\($repo):\($i.from)"] else [] end)
                 | join("\n")),
          wine: ($i.dockerfile == "wine/Dockerfile"),
          wine_branch: ($i.args.WINE_BRANCH // ""),
          wine_target: ($i.args.WINE_TARGET // ""),
          wine_dist: ($i.args.WINE_DIST // "") } ]' amp3/images.json)"
new="$(bash "$plan" amp3/images.json | jq -c 'map(del(.name))')"
if [[ -n "$new" && "$new" == "$legacy" ]]; then echo "PASS amp3 equivalence"; else echo "FAIL amp3 equivalence"; fail=1; fi

n="$(bash "$plan" images.json debian | jq -r '.[0].name')"
[[ "$n" == "ampbase:debian" ]] && echo "PASS name field" || { echo "FAIL name field: $n"; fail=1; }

exit $fail
