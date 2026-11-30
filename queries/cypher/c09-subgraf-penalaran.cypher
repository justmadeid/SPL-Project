// Subgraf penalaran Gilang Permana, untuk ditampilkan sebagai graf di Neo4j Browser:
// jejak pendaftar -> rule yang memicu -> sumber regulasi, ditambah hasil yang disimpulkan untuk pendaftar ini
// (kategori, keputusan, dokumen wajib, manfaat). Satu baris = satu jalur.
MATCH (p:Pendaftar {nama: 'Gilang Permana'})
WITH p ORDER BY p.dibuat DESC LIMIT 1
CALL {
  WITH p
  MATCH path = (p)-[:MEMICU]->(:Rule)-[:BERDASARKAN]->(:Sumber)
  RETURN path
  UNION
  WITH p
  MATCH path = (p)-[:BERKATEGORI|DIPUTUSKAN|WAJIB_MENYERAHKAN|MENDAPAT]->()
  RETURN path
}
RETURN path;
