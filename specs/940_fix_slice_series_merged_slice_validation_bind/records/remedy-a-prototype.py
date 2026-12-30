import sys
p=sys.argv[1]; s=open(p).read()
old_jq = """    (.slices[] | .id as $id | (.paths // [])[] | "slice" + sep + $id + sep + .),
    ((.not_landing // [])[] | "notland" + sep + "" + sep + .)"""
new_jq = """    (.slices[] | .id as $id | ((.state // "") | if . == "merged" then "slice_merged" else "slice" end) as $k | (.paths // [])[] | $k + sep + $id + sep + .),
    ((.not_landing // [])[] | "notland" + sep + "" + sep + .)"""
assert old_jq in s
s=s.replace(old_jq,new_jq,1)
old_owner = '        if [ "${g_kind[j]}" = "slice" ]; then'
new_owner = '        if [ "${g_kind[j]}" = "slice" ] || [ "${g_kind[j]}" = "slice_merged" ]; then'
assert old_owner in s
s=s.replace(old_owner,new_owner,1)
old_zero = """      if [ "${g_kind[j]}" = "slice" ]; then
        ss_refuse 25 glob_empty "slice '${g_owner[j]}' glob '${g_pattern[j]}' matches zero paths of the difference\""""
new_zero = """      if [ "${g_kind[j]}" = "slice_merged" ]; then
        :
      elif [ "${g_kind[j]}" = "slice" ]; then
        ss_refuse 25 glob_empty "slice '${g_owner[j]}' glob '${g_pattern[j]}' matches zero paths of the difference\""""
assert old_zero in s
s=s.replace(old_zero,new_zero,1)
open(p,"w").write(s)
print("patched-A")
