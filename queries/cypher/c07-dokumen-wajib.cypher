// Dokumen wajib per pendaftar layak (lapis F), node terbaru per nama.
MATCH (p:PendaftarLayak)
WITH p.nama AS nama, p ORDER BY p.dibuat DESC
WITH nama, collect(p)[0] AS p
MATCH (p)-[:WAJIB_MENYERAHKAN]->(d:Dokumen)
RETURN nama, count(d) AS jumlah, collect(d.nama) AS dokumen
ORDER BY nama;
