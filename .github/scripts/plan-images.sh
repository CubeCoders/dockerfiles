#!/usr/bin/env bash
# Usage (run from the repo root): plan-images.sh <manifest> [--changed <file-with-paths>] [tag ...]
# Prints a JSON array of plan entries in build order; --changed paths are repo-relative, one per line.
set -euo pipefail

manifest="${1:-}"; shift || true
[[ -r "$manifest" ]] || { echo "plan-images: cannot read manifest '$manifest'" >&2; exit 1; }
changed=""
if [[ "${1:-}" == "--changed" ]]; then
  changed="${2:?plan-images: --changed needs a file}"; shift 2
  [[ -r "$changed" ]] || { echo "plan-images: cannot read changed-paths file '$changed'" >&2; exit 1; }
fi
tags=("$@")

dir="$(dirname "$manifest")/"; [[ "$dir" == "./" ]] && dir=""
paths='[]'; [[ -n "$changed" ]] && paths="$(jq -R . "$changed" | jq -sc 'map(select(length > 0))')"

for t in "${tags[@]}"; do
  jq -e --arg t "$t" 'any(.images[]; .tag == $t)' "$manifest" >/dev/null \
    || { echo "plan-images: unknown tag '$t' in $manifest" >&2; exit 1; }
done

jq -c --arg dir "$dir" --argjson paths "$paths" --argjson usechanged "$([[ -n "$changed" ]] && echo true || echo false)" \
  --argjson only "$(jq -cn '$ARGS.positional' --args "${tags[@]}")" '
  def dirof: sub("/[^/]*$"; "");
  def base: sub("^.*/"; "");
  def hits($i; $p):
    if $p == "images.json" or ($p | startswith("scripts/base/")) then true
    elif ($p | base | startswith("Dockerfile")) then $i.dockerfile == $p
    else ($i.dockerfile | dirof) as $d
         | ($p | startswith($d + "/")) or ($p | startswith("scripts/" + $d + "/")) end;
  .repository as $repo
  | (reduce .images[] as $i ({}; .[$i.tag] = (if ($i.from // null) == null then 0 else .[$i.from] + 1 end))) as $level
  | ($paths | map(select(startswith($dir)) | .[($dir | length):])) as $rel
  | (reduce .images[] as $i ([];
        if ($only | length) > 0 then (if any($only[]; . == $i.tag) then . + [$i.tag] else . end)
        elif ($usechanged | not) then . + [$i.tag]
        elif any($rel[]; hits($i; .)) or (($i.from // null) as $f | $f != null and any(.[]; . == $f)) then . + [$i.tag]
        else . end)) as $sel
  | [ .images[]
      | . as $i
      | select(any($sel[]; . == $i.tag))
      | { tag: $i.tag,
          name: "\($repo | sub("^.*/"; "")):\($i.tag)",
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
          wine_dist: ($i.args.WINE_DIST // "") } ]' "$manifest"
