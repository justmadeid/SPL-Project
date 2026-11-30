// Cek kelengkapan basis aturan: kategori prioritas ekonomi yang tidak disimpulkan rule mana pun.
// Hasil yang diharapkan: tidak ada baris.
MATCH (k:KategoriEkonomi)
WHERE NOT EXISTS { (:Rule)-[:MENYIMPULKAN]->(k) }
RETURN k.kode AS kategori, k.nama AS nama
ORDER BY kategori;
