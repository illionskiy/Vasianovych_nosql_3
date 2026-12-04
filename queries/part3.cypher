// Запит 1. Знайти всі фільми жанру «Thriller» із середнім рейтингом вище 4.0
MATCH (:User)-[r:RATED]->(m:Movie)-[:HAS_GENRE]->(:Genre {name: "Thriller"})
WITH m, avg(r.rating) AS avg_rating
WHERE avg_rating >= 4
RETURN m.title, m.year, avg_rating
ORDER BY avg_rating DESC;

// Запит 2. Знайти користувачів, які поставили оцінку 5 більш ніж 50 фільмам
MATCH (u:User)-[r:RATED]->()
WHERE r.rating = 5
WITH u, count(r) AS n_ratings
WHERE n_ratings > 50
RETURN u.id, n_ratings
ORDER BY n_ratings DESC;

// Запит 3. Знайти фільми, які обидва користувачі оцінили високо (рейтинг ≥ 4)
MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating >=4 AND r2.rating>=4 AND u1.id < u2.id
RETURN u1.id, r1.rating, u2.id, r2.rating, m.title, m.year
LIMIT 50;

// Запит 4. Знайти жанри, чиї фільми стабільно отримують високі оцінки
MATCH (g:Genre)<-[:HAS_GENRE]-(:Movie)<-[r:RATED]-()
WITH g, avg(r.rating) AS avg_rating, count(r.rating) AS total_ratings
RETURN g.name AS genre, avg_rating, total_ratings
ORDER BY avg_rating DESC
LIMIT 10;

//Запит 5. Рекомендація «користувачі зі схожими смаками також дивилися»
MATCH (u:User {id: 952})-[r_u:RATED]->(m:Movie)<-[r_o:RATED]-(o:User)
WHERE u <> o AND r_u.rating >=4 AND r_o.rating>=4
WITH u, m, count(m) AS common
WHERE common > 20
MATCH (o)-[r:RATED]->(rec:Movie)
WHERE r.rating >= 4 AND NOT (u)-[:RATED]->(rec)
WITH rec, count(DISTINCT o) AS similar_users, avg(r.rating) AS avg_rating
RETURN  rec.title AS title, 
        rec.year AS year, 
        [(rec)-[:HAS_GENRE]->(g:Genre) | g.name] AS genres, 
        similar_users, 
        avg_rating
ORDER BY similar_users DESC, avg_rating DESC
LIMIT 10

// Знайти найкоротший ланцюжок зв’язку між двома користувачами через спільні фільми
MATCH (u1:User {id: 952}), (u2:User {id: 580})
MATCH p = shortestPath((u1)-[:RATED*1..5]-(u2))
RETURN [n IN nodes(p) | CASE WHEN n:User THEN 'User_id: ' + toString(n.id) ELSE n.title END] AS chain, length(p) AS path_length
// Або
MATCH (u1:User {id: 952}), (u2:User {id: 580})
CALL apoc.path.expandConfig(u1, {
    relationshipFilter: 'RATED',
    terminatorNodes: [u2],
    uniqueness: 'NODE_GLOBAL',
    maxLevel: 10,
    bfs: true,
    limit: 1
}) YIELD path
RETURN [n IN nodes(path) | CASE WHEN n:User THEN 'User_id: ' + toString(n.id) ELSE n.title END] AS chain, length(path) AS path_length