"""Jalankan queries/q*.rq atas TBox + ABox dan simpan hasilnya sebagai CSV.

Setiap query dijalankan dua kali:
  - hasil/                 : TBox + ABox + closure RDFS (owlrl), yaitu fakta yang diturunkan reasoner ikut;
  - hasil-tanpa-inferensi/ : TBox + ABox apa adanya.
Perbedaan keduanya menunjukkan apa yang disumbangkan reasoning RDFS (lihat q01 dan q05).

Pakai (dari akar proyek):
  uv run --with rdflib --with owlrl python queries/jalankan.py
"""

import csv
from pathlib import Path

import owlrl
from rdflib import Graph

HERE = Path(__file__).resolve().parent
ONTO = HERE.parent / "docs" / "ontologi"
KIP = "http://pintukuliah.local/ontologi#"


def jalankan(g: Graph, keluar: Path) -> dict:
    keluar.mkdir(exist_ok=True)
    jumlah = {}
    for q in sorted(HERE.glob("q*.rq")):
        res = g.query(q.read_text(encoding="utf-8"))
        with open(keluar / f"{q.stem}.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow([str(v) for v in res.vars])
            n = 0
            for row in res:
                w.writerow(["" if x is None else str(x).replace(KIP, "kip:") for x in row])
                n += 1
        jumlah[q.stem] = n
    return jumlah


def main():
    dasar = Graph().parse(ONTO / "tbox.ttl") + Graph().parse(ONTO / "abox.ttl")
    tanpa = jalankan(dasar, HERE / "hasil-tanpa-inferensi")
    g = Graph()
    for t in dasar:
        g.add(t)
    owlrl.DeductiveClosure(owlrl.RDFS_Semantics).expand(g)
    dengan = jalankan(g, HERE / "hasil")
    print(f"Graf: {len(dasar)} triple, setelah closure RDFS {len(g)} triple\n")
    print(f"{'query':32} {'tanpa':>6} {'dengan':>7}  (baris)")
    for q in dengan:
        print(f"{q:32} {tanpa[q]:>6} {dengan[q]:>7}")


if __name__ == "__main__":
    main()
