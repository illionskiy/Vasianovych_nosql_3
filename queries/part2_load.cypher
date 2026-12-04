CREATE CONSTRAINT movie_id_unique IF NOT EXISTS FOR (m:Movie) REQUIRE m.id IS UNIQUE;
CREATE CONSTRAINT user_id_unique IF NOT EXISTS FOR (u:User) REQUIRE u.id IS UNIQUE;
CREATE CONSTRAINT genre_name_unique IF NOT EXISTS FOR (g:Genre) REQUIRE g.name IS UNIQUE;

CALL apoc.periodic.iterate(
    "LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
    WITH row.movieId AS id, trim(row.title) AS t_y, row.genres AS genres
    WHERE t_y=~ '.*[(][0-9]{4}[)]$'
    RETURN toInteger(id) AS id, genres,
        trim(substring(t_y, 0, size(t_y) - 6)) AS title,
        substring(t_y, size(t_y) - 5, 4) AS year",
    "MERGE (m:Movie {id: id})
    SET m.title = title, m.year = toInteger(year)
    WITH m, genres
    UNWIND split(coalesce(genres, ''), '|') AS genre
    WITH m, trim(genre) AS g
    WHERE g <> ''
    MERGE (gn:Genre {name: g})
    MERGE (m)-[:HAS_GENRE]->(gn)",
    {batch_size: 10000, parallel: False}
)
YIELD batches, total, failedOperations, failedBatches, errorMessages
RETURN batches, total, failedOperations, failedBatches, errorMessages;

LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
MERGE (u:User {id: toInteger(row.userId), gender: row.gender, age: toInteger(row.age), occupation: row.occupation});

CALL apoc.periodic.iterate(   
    "LOAD CSV WITH HEADERS FROM 'file:///ratings.csv' AS row
    MATCH (u:User {id: toInteger(row.userId)})
    MATCH (m:Movie {id: toInteger(row.movieId)})
    RETURN u, m, row",
    "MERGE (u)-[r:RATED]->(m)
    SET r.rating=toInteger(row.rating),     r.timestamp=toInteger(row.timestamp)",
    {batchSize:10000, parallel:False}
)
YIELD batches, total, failedOperations, failedBatches, errorMessages
RETURN batches, total, failedOperations, failedBatches, errorMessages;

// Упустив в умові, що індекс необхідно було створювати до створення ребер
CREATE INDEX movie_id_idx IF NOT EXISTS FOR (m:Movie) on (m.id);
CREATE INDEX user_id_idx IF NOT EXISTS FOR (u:User) on (u.id);
CREATE INDEX rating_idx IF NOT EXISTS FOR ()-[r:Rated]->() on (r.rating);

// Перевірка
MATCH (u:User) RETURN count(u) AS users;
MATCH (m:Movie) RETURN count(m) AS movies;
MATCH ()-[r:RATED]->() RETURN count(r) AS ratings;