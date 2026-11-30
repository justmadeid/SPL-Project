// Hasil inferensi tiap pendaftar (node terbaru per nama): keputusan, jalur, kategori ekonomi, alasan gugur.
MATCH (p:Pendaftar)
WITH p.nama AS nama, p ORDER BY p.dibuat DESC
WITH nama, collect(p)[0] AS p
OPTIONAL MATCH (p)-[:DIPUTUSKAN]->(k:Keputusan)
OPTIONAL MATCH (p)-[:BERKATEGORI]->(e:KategoriEkonomi)
OPTIONAL MATCH (p)-[:GUGUR_KARENA]->(a:AlasanGugur)
RETURN nama, k.kode AS keputusan, p.jalur AS jalur, e.kode AS kategori, collect(a.kode) AS alasan_gugur
ORDER BY keputusan, nama;
