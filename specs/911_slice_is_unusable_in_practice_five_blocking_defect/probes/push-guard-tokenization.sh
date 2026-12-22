#!/usr/bin/env bash
# Reproduces guard-git-push.sh's refspec-counting behaviour against a decorated `git push`
# line, using that hook's own two-step scan verbatim (quote-strip, then segment extraction,
# then whitespace tokenization). Read-only: no grant is minted, looked up, or consumed.
#
# Result: a `2>&1` or a plain `>file` / `2>file` / `>>file` redirection yields one EXTRA
# non-flag token, which the hook counts as a second refspec and refuses via the
# never-grantable multi-refspec exclusion. A PIPE does NOT: the segment regex's own
# `[^;&|]*` terminates the segment at the `|` before the pipeline's words are reached.
set -uo pipefail

probe() {
  local cmd="$1" scan seg rest
  scan=$(printf '%s' "$cmd" \
    | sed -z -e 's/"[^"]*"/""/g' -e "s/'[^']*'/''/g" \
    | sed -e 's/\(^\|[[:space:]]\)#.*$//')
  seg=$(echo "$scan" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+push[^;&|]*' | head -n1)
  rest=$(printf '%s' "$seg" | sed -E 's/^[;&|]*[[:space:]]*git[[:space:]]+push[[:space:]]*//')
  local -a t; read -ra t <<< "$rest"
  local n="${#t[@]}" refspecs=$(( ${#t[@]} - 1 ))
  printf '%-52s refspecs=%d  %s\n' "$cmd" "$refspecs" \
    "$( [ "$refspecs" -gt 1 ] && echo 'REFUSED (multi-refspec exclusion)' || echo 'reaches grant lookup' )"
}

probe 'git push origin slice/s/a:main'
probe 'git push origin slice/s/a:main 2>&1'
probe 'git push origin slice/s/a:main 2>/tmp/e'
probe 'git push origin slice/s/a:main >>/tmp/o'
probe 'git push origin slice/s/a:main &>/tmp/o'
probe 'git push origin slice/s/a:main | tee /tmp/l'
probe 'git push origin slice/s/a:main 2>&1 | tee /tmp/l'
probe 'git push origin main 2>&1'
