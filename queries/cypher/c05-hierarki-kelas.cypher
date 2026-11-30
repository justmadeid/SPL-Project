// Hierarki kelas ontologi (padanan rdfs:subClassOf): jalur setiap kelas sampai ke akar Entitas.
// Di Neo4j Browser, ganti RETURN dengan "RETURN path" untuk melihatnya sebagai graf.
MATCH path = (c:Kelas)-[:SUBKELAS_DARI*]->(:Kelas {nama: 'Entitas'})
RETURN c.nama AS kelas, length(path) AS kedalaman,
       reduce(t = c.nama, n IN tail(nodes(path)) | t + ' ⊑ ' + n.nama) AS jalur
ORDER BY kedalaman, kelas;
