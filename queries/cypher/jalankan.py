"""Jalankan queries/cypher/c*.cypher langsung di Neo4j dan simpan hasilnya sebagai CSV di queries/cypher/hasil/.

Koneksi dibaca dari backend/.env (NEO4J_URI, NEO4J_USER, NEO4J_PASSWORD, NEO4J_DATABASE); variabel lingkungan
yang sudah di-set menang atas .env. Database harus sudah berisi ontologi dan hasil penilaian (mis. T1-T10).

Pakai (dari akar proyek):
  uv run --directory backend python ../queries/cypher/jalankan.py
"""

import csv
import sys
from pathlib import Path

from neo4j.graph import Node, Path as GPath, Relationship

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "backend"))
from app import config, db  # noqa: E402


def teks(v):
    if isinstance(v, Node):
        kunci = v.get("nama") if "Pendaftar" in v.labels else v.get("id") or v.get("kode") or v.get("zona") or v.get("nama")
        return f"({':'.join(sorted(v.labels))} {kunci or ''})"
    if isinstance(v, Relationship):
        return f"[:{v.type}]"
    if isinstance(v, GPath):
        return "-".join([teks(v.start_node)] + [f"{teks(r)}->{teks(r.end_node)}" for r in v.relationships])
    if isinstance(v, list):
        return "; ".join(teks(x) for x in v)
    return "" if v is None else str(v)


def main():
    keluar = HERE / "hasil"
    keluar.mkdir(exist_ok=True)
    for q in sorted(HERE.glob("c*.cypher")):
        cypher = q.read_text(encoding="utf-8").strip().rstrip(";")
        rows, ringkas, kolom = db.driver().execute_query(cypher, database_=config.NEO4J_DATABASE)
        with open(keluar / f"{q.stem}.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(kolom)
            for r in rows:
                w.writerow([teks(r[k]) for k in kolom])
        print(f"{q.stem:28} {len(rows):>4} baris")
    db.close()


if __name__ == "__main__":
    main()
