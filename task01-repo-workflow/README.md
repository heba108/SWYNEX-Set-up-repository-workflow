# Task 01: Repository workflow (fictional practice case)

![Workflow](docs/workflow.png)

## Workflow
`feature/*` -> `develop` -> `main`. `main` changes only by one merge commit from `develop`.
The server-side hook rejects deletion, force pushes, direct commits and data that fails validation.
It validates with the validator already on `main`, so a change cannot approve itself.

## Inputs
- `data/original.csv`: supplied practice data, 24 records, unchanged
- `data/working.csv`: starting working copy
- `data/mock-input.json`: supplied JSON copy of the same 24 records (not read by the scripts)
- `data/released_output.csv`: after T01, which adds one SYNTHETIC record (RUN-0025)
- T02 and T03 add synthetic bad records (RUN-0026, RUN-0027), then revert them on `develop`

## Assumptions (set before testing; the dictionary gives examples, not allowed values)
| Field | Rule |
|---|---|
| run_id | RUN- and 4 digits, unique |
| stage | received, processing, shipped, complete |
| status | open, pending, closed |
| duration_seconds | whole number of seconds, 0 or more |
| version | "Version N", N of 1 or more |

Missing values are reported, never filled in.

## Reproduce
Needs Git, Bash and Python 3. Run `./run_demo.sh` (real pushes to a temporary local remote).
If your Git ignores hooks, run `DIRECT=1 ./run_demo.sh`. Logs go to `evidence/`.

## Validation
See `validation-results.csv`. Verified with real Git pushes on Windows (Git 2.55, Python 3.14). On Windows the hook calls `python`; on Linux or Mac use `python3`.

## Limitations
- A local hook can be removed by anyone who controls the remote repository.
- No pull request review or approval step.
- Combinations such as stage=processing with status=closed are not checked.
- The hook does not protect `develop`, and it runs only `validate.py`.

## Tools
Git (branches, server-side hook), Bash, Python 3 (standard library only), Graphviz (diagram).

## Steps: original input to output
1. Copy `data/original.csv` to `data/working.csv` and record the assumptions above.
2. Commit the baseline to `main` and create `develop`.
3. On a `feature/*` branch, add synthetic record RUN-0025.
4. Merge into `develop`, then release to `main` with one merge commit; the hook validates it.
5. The released result is shown in `data/released_output.csv` (25 records, 1 synthetic).
6. Run the rejection tests; `main` stays unchanged.

## GitHub protection
A ruleset on main requires a pull request. A direct push succeeded before the ruleset was in place and was rejected afterwards (evidence/github-protection.png). The data validation hook runs only in the local demo, not on GitHub.

## GitHub protection
A ruleset on main requires a pull request. A direct push succeeded before the ruleset was in place and was rejected afterwards (evidence/github-protection.png). The data validation hook runs only in the local demo, not on GitHub.
