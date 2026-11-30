// Basis aturan per sumber pengetahuan: berapa rule yang merujuk tiap regulasi.
// Satu rule bisa merujuk lebih dari satu sumber.
MATCH (s:Sumber)
OPTIONAL MATCH (r:Rule)-[:BERDASARKAN]->(s)
RETURN s.kode AS kode, s.judul AS judul, count(r) AS jumlah_rule
ORDER BY jumlah_rule DESC;
