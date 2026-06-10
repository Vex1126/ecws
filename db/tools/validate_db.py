import sqlite3
import os

base = r"f:\work\projects\ec-host\db"
db = r"f:\work\projects\ec-host\build-test-db\method_test.db"
os.makedirs(os.path.dirname(db), exist_ok=True)
if os.path.exists(db):
    os.remove(db)

conn = sqlite3.connect(db)
conn.executescript("PRAGMA foreign_keys=OFF;")
for f in [
    "tables.ddl.sql",
    "init_method_catalog.sql",
    "init_dml_cv.sql",
    "init.dml.sql",
    "init_dml_remaining_25.sql",
]:
    conn.executescript(open(os.path.join(base, f), encoding="utf-8").read())
    print("OK", f)

print("method_param", conn.execute("SELECT COUNT(*) FROM ec_method_param").fetchone()[0])
print("method_rule", conn.execute("SELECT COUNT(*) FROM ec_method_rule").fetchone()[0])
print("method_note", conn.execute("SELECT COUNT(*) FROM ec_method_note").fetchone()[0])
print("rule_param", conn.execute("SELECT COUNT(*) FROM ec_method_rule_param").fetchone()[0])

rows = conn.execute(
    """
    SELECT m.method_code, m.param_count,
           (SELECT COUNT(*) FROM ec_method_param mp WHERE mp.method_id=m.id) AS actual
    FROM ec_method m ORDER BY m.sort_no
    """
).fetchall()
missing = [r for r in rows if r[1] == 0 or r[1] != r[2]]
print("methods", len(rows), "mismatch", len(missing))
if missing:
    for r in missing[:10]:
        print(" ", r)
conn.close()
print("DONE")
