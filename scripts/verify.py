# -*- coding: utf-8 -*-
"""Reproducible acceptance checks for problem #3252 deliverables."""
import csv, re, sys, io, os, json

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8-sig") as f:
        return f.read()

memo = read(os.path.join("docs", "memo.md"))
matrix = read(os.path.join("docs", "matrix.md"))
sources_raw = read(os.path.join("data", "sources.csv"))
status_raw = read(os.path.join("evidence", "http-status.csv"))

CJK = re.compile(r"[\u4e00-\u9fff]")
LATIN = re.compile(r"[A-Za-z]+")

def counts(text):
    cjk = len(CJK.findall(text))
    latin = len(LATIN.findall(text))
    return {"chars": len(text), "cjk": cjk, "latin_words": latin, "cjk_plus_words": cjk + latin}

print("== AC1 memo word counts ==")
c = counts(memo)
print(json.dumps(c, ensure_ascii=False))
ok = all(3000 <= c[k] <= 5000 for k in ("cjk", "chars", "cjk_plus_words"))
print("three-counters in 3000-5000:", ok)

heads = re.findall(r"^## ([一二三四五]、.+)$", memo, re.M)
print("sections:", len(heads), heads)

print()
print("== AC2 matrix ==")
tbl = [l for l in matrix.splitlines() if l.startswith("| ") and not l.startswith("| #")]
body_rows = [l for l in matrix.splitlines() if re.match(r"^\| \d+ \|", l)]
cols = [x.strip() for x in matrix.splitlines()[[i for i,l in enumerate(matrix.splitlines()) if l.startswith("| #")][0]].strip("|").split("|")]
dims = len(body_rows)
objects = len(cols) - 2
undisclosed = sum(r.count("未公开") for r in body_rows)
print("dimension_rows:", dims, "object_columns:", objects, "undisclosed_cells:", undisclosed)
print("matrix_ok:", dims >= 8 and objects >= 3 and undisclosed > 0)

print()
print("== AC3 borrowable points ==")
sec3 = memo.split("## 三、可借鉴点")[1].split("## 四、")[0]
items = re.findall(r"^\d+\. .*$", sec3, re.M)
tagged = [i for i in items if "映射" in i and "难度" in i]
print("items:", len(items), "with_module_and_difficulty:", len(tagged))

print()
print("== AC4 sources ==")
rows = list(csv.DictReader(io.StringIO(sources_raw)))
official = [r for r in rows if r["official"].strip().lower() == "yes"]
dated = [r for r in rows if re.match(r"^\d{4}-\d{2}-\d{2}$", r["access_date"].strip())]
print("rows:", len(rows), "official(site or filing):", len(official), "with_access_date:", len(dated))
print("source_ok:", len(rows) >= 8 and len(official) >= 4 and len(dated) == len(rows))

print()
print("== AC5 price-number scan (memo + matrix + csv) ==")
pats = [r"\$\s?\d", r"[\u00a5\uffe5\u20ac\u00a3]\s?\d", r"\d+\s?(?:美元|元|人民币|美分|美金)",
        r"\d+\s?/\s?(?:月|天|年|月/人)", r"\b\d[\d,]*\s?(?:USD|CNY|RMB|EUR|GBP)\b",
        r"\b\d{2,}\s?(?:元|美元|块)"]
hits = []
for name, text in (("memo.md", memo), ("matrix.md", matrix), ("sources.csv", sources_raw)):
    for p in pats:
        for m in re.finditer(p, text):
            hits.append((name, p, text[max(0, m.start()-20):m.end()+20].replace("\n", " ")))
print("patterns:", len(pats), "hits:", len(hits))
for h in hits[:10]:
    print("HIT", h)
print("price_ok:", len(hits) == 0)

print()
print("== HTTP status of registered sources ==")
st = list(csv.DictReader(io.StringIO(status_raw)))
bad = [r for r in st if r["http"].strip() != "200"]
print("evidence_rows:", len(st), "non_200:", len(bad))
for r in st:
    print(" ", r["id"], r["http"], r["bytes"], r["final_url"])
print()
print("ALL_CHECKS:", all([ok, len(heads) == 5, dims >= 8 and objects >= 3, len(tagged) >= 6,
                          len(rows) >= 8 and len(official) >= 4, len(hits) == 0, len(bad) == 0]))
