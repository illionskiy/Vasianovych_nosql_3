MATCH (n)
WITH labels(n) AS label, n, COUNT {(n)--()} AS degree
WITH label, collect({node: n, degree: degree}) AS rows,
     percentileCont(degree, 0.99) AS p99
UNWIND rows AS row
WITH label, row.node AS n, row.degree AS degree, p99
WHERE degree > p99
RETURN label, coalesce(n.title, n.name, toString(n.id)) AS name, degree, p99
ORDER BY label, degree DESC