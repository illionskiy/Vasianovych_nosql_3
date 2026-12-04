//                  =====5.1. PageRank на графі фільмів=====
// Крок 1: матеріалізуємо ребра фільм-фільм через спільних користувачів
MATCH (m1:Movie)<-[r1:RATED]-(u:User)-[r2:RATED]->(m2:Movie)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(m1) < id(m2)
WITH m1, m2, count(u) AS weight
WHERE size([(m1)<-[:RATED]-() | 1]) > 20
  AND size([(m2)<-[:RATED]-() | 1]) > 20
WITH m1, m2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (m1)-[co:CO_RATED]-(m2)
SET co.weight = weight;

// Крок 2: створюємо проєкцію на основі матеріалізованих ребер
CALL gds.graph.project(
  'movieGraph',
  'Movie',
  { CO_RATED: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

// Крок 3
CALL gds.pageRank.stream('movieGraph')
YIELD nodeId, score
RETURN gds.util.asNode(nodeId).title AS title, score
ORDER BY score DESC
LIMIT 10

// Крок 4: видаляємо проєкцію та тимчасові ребра
CALL gds.graph.drop('movieGraph');
MATCH ()-[co:CO_RATED]-() DELETE co;


//                    =====5.2. Виявлення спільнот (Louvain)=====
// Крок 1: матеріалізуємо ребра користувач-користувач через спільні фільми
MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating = 5 AND r2.rating = 5 AND u1.id < u2.id
WITH u1, u2, count(m) AS weight
ORDER BY weight DESC
LIMIT 40000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight;

// Крок 2: створюємо проєкцію
CALL gds.graph.project(
  'userSimilarity',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

// Крок 3
CALL gds.louvain.write('userSimilarity', {
    relationshipWeightProperty: 'weight',
    writeProperty: 'community'
}) YIELD communityCount, modularity, communityDistribution
RETURN communityCount, modularity, communityDistribution;

MATCH (u:User)
WHERE u.community IS NOT NULL
WITH u.community AS community_id, collect(u.id) AS users 
RETURN community_id, size(users) AS size, users[..10] AS some_users
ORDER BY size DESC
LIMIT 10;

// Пошук спільних фільмів для ком'юніті
UNWIND [4276, 3031, 2029, 4027] AS community
CALL {
    WITH community
    MATCH (:User {community: community})-[r:RATED]->(m:Movie)
    WHERE r.rating = 5
    WITH m, count(*) AS fans
    ORDER BY fans DESC
    LIMIT 5
    RETURN m.title AS title, 
    m.year AS year, 
    [(m)-[:HAS_GENRE]->(g:Genre) | g.name] AS genres,
    fans
}
RETURN community, title, year, genres, fans
ORDER BY community, fans DESC

// Крок 5: видаляємо проєкцію та тимчасові ребра
CALL gds.graph.drop('userSimilarity');
MATCH ()-[sim:SIMILAR]-() DELETE sim;
