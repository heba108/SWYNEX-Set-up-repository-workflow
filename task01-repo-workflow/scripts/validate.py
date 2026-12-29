"""Check the pipeline CSV. Exit 0 = pass, 1 = fail. Never changes data."""
import csv, re, sys

FIELDS = ["run_id", "stage", "status", "duration_seconds", "version"]
STAGES = {"received", "processing", "shipped", "complete"}
STATUSES = {"open", "pending", "closed"}

def check(lines):
    reader = csv.DictReader(lines)
    if reader.fieldnames != FIELDS:
        return ["header missing or wrong"], 0
    errors, seen, n = [], set(), 0
    for n, row in enumerate(reader, 1):
        line = n + 1
        if None in row:
            errors.append(f"line {line}: too many fields")
        missing = [f for f in FIELDS if not (row[f] or "").strip()]
        if missing:
            errors.append(f"line {line}: missing {', '.join(missing)}")
            continue
        if not re.fullmatch(r"RUN-[0-9]{4}", row["run_id"]):
            errors.append(f"line {line}: bad run_id")
        if row["run_id"] in seen:
            errors.append(f"line {line}: duplicate run_id")
        seen.add(row["run_id"])
        if row["stage"] not in STAGES:
            errors.append(f"line {line}: unknown stage")
        if row["status"] not in STATUSES:
            errors.append(f"line {line}: unknown status")
        if not re.fullmatch(r"[0-9]+", row["duration_seconds"]):
            errors.append(f"line {line}: duration_seconds must be a whole number >= 0")
        if not re.fullmatch(r"Version [1-9][0-9]*", row["version"]):
            errors.append(f"line {line}: bad version")
    if n == 0:
        errors.append("no records")
    return errors, n

if __name__ == "__main__":
    with open(sys.argv[1], newline="", encoding="utf-8") as f:
        errors, n = check(f)
    for e in errors:
        print("ERROR", e)
    print(f"{'FAIL' if errors else 'PASS'}: {n} records, {len(errors)} errors")
    sys.exit(1 if errors else 0)
