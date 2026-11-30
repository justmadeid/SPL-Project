// Fasilitas penjelasan: jejak aturan yang memicu untuk Gilang Permana (T10), urut sesuai forward chaining.
// Urutan dan kesimpulan disimpan sebagai properti relasi MEMICU; bagian regulasi pada relasi BERDASARKAN.
MATCH (p:Pendaftar {nama: 'Gilang Permana'})
WITH p ORDER BY p.dibuat DESC LIMIT 1
MATCH (p)-[m:MEMICU]->(r:Rule)
OPTIONAL MATCH (r)-[b:BERDASARKAN]->(s:Sumber)
WITH m, r, collect(s.kode + ' ' + b.bagian) AS dasar
RETURN m.urutan AS urutan, r.id AS rule, r.jika AS jika, m.kesimpulan AS kesimpulan,
       CASE WHEN size(dasar) = 0 THEN '-' ELSE reduce(t = '', d IN dasar | t + CASE t WHEN '' THEN '' ELSE '; ' END + d) END AS dasar
ORDER BY urutan;
