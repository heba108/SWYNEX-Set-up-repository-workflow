#!/usr/bin/env bash
# DIRECT=1 calls the hook script by hand (for Git setups that ignore hooks).
# Rebuilds a throwaway local remote and runs all test cases. Needs git, bash, python3.
set -u
ROOT=$(cd "$(dirname "$0")" && pwd); EV=$ROOT/evidence; W=$(mktemp -d); mkdir -p "$EV"
export GIT_AUTHOR_NAME=Intern GIT_AUTHOR_EMAIL=intern@example.com GIT_COMMITTER_NAME=Intern GIT_COMMITTER_EMAIL=intern@example.com
git init -q --bare "$W/remote.git"
cp "$ROOT/hooks/pre-receive" "$W/remote.git/hooks/"; chmod +x "$W/remote.git/hooks/pre-receive"
git init -q "$W/work"; cd "$W/work"; git symbolic-ref HEAD refs/heads/main
git remote add origin "$W/remote.git"
cp -r "$ROOT/data" "$ROOT/scripts" .
git add .; git commit -qm "Initial baseline"; git push -q origin main
git switch -qc develop; git push -q origin develop

feature() { git switch -q develop; git reset -q --hard origin/develop; git switch -qc "$1"; }
push_main() {  # [--force]
  if [ "${DIRECT:-0}" != 1 ]; then git push "$@" origin main 2>&1; return; fi
  echo "MODE: hook run directly, not triggered by git push"
  git push -qf origin HEAD:refs/heads/candidate
  old=$(git -C "$W/remote.git" rev-parse main); new=$(git rev-parse HEAD)
  (cd "$W/remote.git" && echo "$old $new refs/heads/main" | GIT_DIR=. bash hooks/pre-receive 2>&1) || return 1
  git -C "$W/remote.git" update-ref refs/heads/main "$new"; git fetch -q
}
release() {  # merge feature -> develop -> main, then push main
  git switch -q develop; git merge -q --no-ff "$1" -m "Merge $1"; git push -q origin develop
  git switch -q main; git reset -q --hard origin/main; git merge -q --no-ff develop -m "Release $1"
  push_main
}
result() {  # id, expected (ACCEPTED/REJECTED), exit code
  got=REJECTED; [ "$3" -eq 0 ] && got=ACCEPTED
  v=FAIL; [ "$got" = "$2" ] && v=PASS
  echo "$1 expected=$2 observed=$got $v" | tee -a "$EV/summary.txt"
}
undo() { git switch -q develop; git revert -m1 --no-edit HEAD >/dev/null; git push -q origin develop; }
: > "$EV/summary.txt"

feature feature/add-record
echo "RUN-0025,received,open,30,Version 5" >> data/working.csv
git commit -qam "Add synthetic record"; release feature/add-record > "$EV/T01.log"; result T01 ACCEPTED $?

feature feature/missing-value
echo "RUN-0026,received,open,,Version 5" >> data/working.csv
git commit -qam "Synthetic missing value"; release feature/missing-value > "$EV/T02.log"; result T02 REJECTED $?; undo

feature feature/negative-duration
echo "RUN-0027,received,open,-5,Version 5" >> data/working.csv
git commit -qam "Synthetic negative duration"; release feature/negative-duration > "$EV/T03.log"; result T03 REJECTED $?; undo

git switch -q main; git reset -q --hard origin/main
echo "note" > direct.txt; git add .; git commit -qm "Direct commit"
push_main > "$EV/T04.log" 2>&1; result T04 REJECTED $?

git reset -q --hard origin/main~1
push_main --force > "$EV/T05.log" 2>&1; result T05 REJECTED $?

git fetch -q; git log --graph --oneline --all > "$EV/git-graph.txt"
rm -rf "$W"
