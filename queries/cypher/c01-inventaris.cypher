// Inventaris knowledge graph: jumlah node per kelas ontologi.
// Kolom langsung = node yang terhubung INSTANCE_DARI ke kelas itu.
// Kolom termasuk_subkelas = ikut menghitung instance subkelasnya lewat SUBKELAS_DARI*,
// padanan rdfs9 (tipe diturunkan dari hierarki kelas) yang dihitung saat query.
MATCH (c:Kelas)
OPTIONAL MATCH (n)-[:INSTANCE_DARI]->(c)
WITH c, count(DISTINCT n) AS langsung
OPTIONAL MATCH (m)-[:INSTANCE_DARI]->(:Kelas)-[:SUBKELAS_DARI*0..]->(c)
RETURN c.nama AS kelas, langsung, count(DISTINCT m) AS termasuk_subkelas
ORDER BY termasuk_subkelas DESC, kelas;
