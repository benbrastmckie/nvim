import sys
p=sys.argv[1]; s=open(p).read()
old = """      if [ -z "${ss_state[$dep]+x}" ]; then
        ss_refuse 26 depends_on_unknown "slice '${node}' depends_on unknown slice '${dep}'"
      fi
      ss_depends_on_dfs "$dep\""""
new = """      if [ -z "${ss_state[$dep]+x}" ]; then
        if _ss_dep_merged_in_durable "$dep"; then
          continue
        fi
        ss_refuse 26 depends_on_unknown "slice '${node}' depends_on unknown slice '${dep}'"
      fi
      ss_depends_on_dfs "$dep\""""
assert old in s, "dfs block not found"
s=s.replace(old,new,1)
helper = """_ss_dep_merged_in_durable() {
  local dep="$1" series_id durable_path durable_state
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id // ""')"
  [ -n "$series_id" ] || return 1
  durable_path="specs/.orchestration/slices/${series_id}.json"
  [ -f "$durable_path" ] || return 1
  durable_state="$(jq -r --arg id "$dep" '.slices[] | select(.id == $id) | .state // ""' "$durable_path" 2>/dev/null)"
  [ "$durable_state" = "merged" ]
}

ss_check_depends_on() {"""
assert "ss_check_depends_on() {" in s
s=s.replace("ss_check_depends_on() {", helper, 1)
open(p,"w").write(s)
print("patched-B")
