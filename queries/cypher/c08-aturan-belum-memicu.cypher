// Cakupan pengujian: rule yang belum pernah memicu pada pendaftar mana pun.
MATCH (r:Rule)
WHERE NOT EXISTS { (:Pendaftar)-[:MEMICU]->(r) }
RETURN r.id AS rule, r.lapis AS lapis, r.nama AS nama
ORDER BY rule;
