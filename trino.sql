--1
SELECT
    returnflag,
    linestatus,
    SUM(quantity) as sum_qty,
    SUM(extendedprice) as sum_base_price,
    SUM(extendedprice * (1 - discount)) as sum_disc_price,
    SUM(extendedprice * (1 - discount) * (1 + tax)) as sum_charge,
    AVG(quantity) as avg_qty,
    AVG(extendedprice) as avg_price,
    AVG(discount) as avg_disc,
    COUNT(*) as count_order
FROM hive.tpch.lineitem
WHERE shipdate <= DATE '1998-12-01' - INTERVAL '3' DAY
GROUP BY returnflag, linestatus
ORDER BY returnflag, linestatus;
--2
SELECT
    l.orderkey,
    SUM(l.extendedprice * (1 - l.discount)) as revenue,
    o.orderdate,
    o.shippriority
FROM hive.tpch.customer c
JOIN hive.tpch.orders o ON c.custkey = o.custkey
JOIN hive.tpch.lineitem l ON l.orderkey = o.orderkey
WHERE c.mktsegment = 'BUILDING'
    AND o.orderdate < DATE '1995-03-15'
    AND l.shipdate > DATE '1995-03-15'
GROUP BY l.orderkey, o.orderdate, o.shippriority
ORDER BY revenue DESC, o.orderdate;
--3
SELECT
    orderpriority,
    COUNT(*) as order_count
FROM hive.tpch.orders o
WHERE orderdate >= DATE '1996-12-01'
    AND orderdate < DATE '1996-12-01' + INTERVAL '3' MONTH
    AND EXISTS (
        SELECT 1
        FROM hive.tpch.lineitem l
        WHERE l.orderkey = o.orderkey
            AND l.commitdate < l.receiptdate
    )
GROUP BY orderpriority
ORDER BY orderpriority;
--4
SELECT
    n.name,
    SUM(l.extendedprice * (1 - l.discount)) as revenue
FROM hive.tpch.customer c
JOIN hive.tpch.orders o ON c.custkey = o.custkey
JOIN hive.tpch.lineitem l ON l.orderkey = o.orderkey
JOIN hive.tpch.supplier s ON l.suppkey = s.suppkey
JOIN hive.tpch.nation n ON c.nationkey = s.nationkey AND s.nationkey = n.nationkey
JOIN hive.tpch.region r ON n.regionkey = r.regionkey
WHERE r.name = 'ASIA'
    AND o.orderdate >= DATE '1994-01-01'
    AND o.orderdate < DATE '1994-01-01' + INTERVAL '1' YEAR
GROUP BY n.name
ORDER BY revenue DESC;
--5
SELECT
    n.name,
    SUM(l.extendedprice * (1 - l.discount)) as revenue
FROM hive.tpch.customer c
JOIN hive.tpch.orders o ON c.custkey = o.custkey
JOIN hive.tpch.lineitem l ON l.orderkey = o.orderkey
JOIN hive.tpch.supplier s ON l.suppkey = s.suppkey
JOIN hive.tpch.nation n ON c.nationkey = s.nationkey AND s.nationkey = n.nationkey
JOIN hive.tpch.region r ON n.regionkey = r.regionkey
WHERE r.name = 'ASIA'
    AND o.orderdate >= DATE '1994-01-01'
    AND o.orderdate < DATE '1994-01-01' + INTERVAL '1' YEAR
GROUP BY n.name
ORDER BY revenue DESC;
--6
SELECT
    o_year,
    SUM(CASE
        WHEN nation = 'BRAZIL' THEN volume
        ELSE 0
    END) / SUM(volume) as mkt_share
FROM (
    SELECT
        YEAR(o.orderdate) as o_year,
        l.extendedprice * (1 - l.discount) as volume,
        n2.name as nation
    FROM hive.tpch.part p
    JOIN hive.tpch.lineitem l ON p.partkey = l.partkey
    JOIN hive.tpch.supplier s ON s.suppkey = l.suppkey
    JOIN hive.tpch.orders o ON l.orderkey = o.orderkey
    JOIN hive.tpch.customer c ON o.custkey = c.custkey
    JOIN hive.tpch.nation n1 ON c.nationkey = n1.nationkey
    JOIN hive.tpch.region r ON n1.regionkey = r.regionkey
    JOIN hive.tpch.nation n2 ON s.nationkey = n2.nationkey
    WHERE r.name = 'AMERICA'
        AND o.orderdate BETWEEN DATE '1995-01-01' AND DATE '1996-12-31'
        AND p.type = 'ECONOMY ANODIZED STEEL'
) as all_nations
GROUP BY o_year
ORDER BY o_year;
--7
SELECT
    nation,
    o_year,
    SUM(amount) as sum_profit
FROM (
    SELECT
        n.name as nation,
        YEAR(o.orderdate) as o_year,
        l.extendedprice * (1 - l.discount) - ps.supplycost * l.quantity as amount
    FROM hive.tpch.part p,
         hive.tpch.supplier s,
         hive.tpch.lineitem l,
         hive.tpch.partsupp ps,
         hive.tpch.orders o,
         hive.tpch.nation n
    WHERE s.suppkey = l.suppkey
        AND ps.suppkey = l.suppkey
        AND ps.partkey = l.partkey
        AND p.partkey = l.partkey
        AND o.orderkey = l.orderkey
        AND s.nationkey = n.nationkey
        AND p.name LIKE '%SPRING%'
) as profit
GROUP BY nation, o_year
ORDER BY nation, o_year DESC;
--8
SELECT
    c.custkey,
    c.name,
    SUM(l.extendedprice * (1 - l.discount)) as revenue,
    c.acctbal,
    n.name,
    c.address,
    c.phone,
    c.comment
FROM hive.tpch.customer c,
     hive.tpch.orders o,
     hive.tpch.lineitem l,
     hive.tpch.nation n
WHERE c.custkey = o.custkey
    AND l.orderkey = o.orderkey
    AND o.orderdate >= DATE '1993-10-01'
    AND o.orderdate < DATE '1993-10-01' + INTERVAL '3' MONTH
    AND l.returnflag = 'R'
    AND c.nationkey = n.nationkey
GROUP BY c.custkey,
         c.name,
         c.acctbal,
         c.phone,
         n.name,
         c.address,
         c.comment
ORDER BY revenue DESC;
--9
SELECT
    l.shipmode,
    SUM(CASE
        WHEN o.orderpriority = '1-URGENT'
            OR o.orderpriority = '2-HIGH'
            THEN 1
        ELSE 0
    END) as high_line_count,
    SUM(CASE
        WHEN o.orderpriority <> '1-URGENT'
            AND o.orderpriority <> '2-HIGH'
            THEN 1
        ELSE 0
    END) as low_line_count
FROM hive.tpch.orders o,
     hive.tpch.lineitem l
WHERE o.orderkey = l.orderkey
    AND l.shipmode IN ('SHIP', 'MAIL')
    AND l.commitdate < l.receiptdate
    AND l.shipdate < l.commitdate
    AND l.receiptdate >= DATE '1994-01-01'
    AND l.receiptdate < DATE '1994-01-01' + INTERVAL '1' YEAR
GROUP BY l.shipmode
ORDER BY l.shipmode;
--10
SELECT
    c_count,
    COUNT(*) as custdist
FROM (
    SELECT
        c.custkey,
        COUNT(o.orderkey) as c_count
    FROM hive.tpch.customer c
    LEFT OUTER JOIN hive.tpch.orders o ON
        c.custkey = o.custkey
        AND o.comment NOT LIKE '%pending%deposits%'
    GROUP BY c.custkey
) as c_orders
GROUP BY c_count
ORDER BY custdist DESC, c_count DESC;
--11
SELECT
    100.00 * SUM(CASE
        WHEN p.type LIKE 'PROMO%'
            THEN l.extendedprice * (1 - l.discount)
        ELSE 0
    END) / SUM(l.extendedprice * (1 - l.discount)) as promo_revenue
FROM hive.tpch.lineitem l,
     hive.tpch.part p
WHERE l.partkey = p.partkey
    AND l.shipdate >= DATE '1995-09-01'
    AND l.shipdate < DATE '1995-09-01' + INTERVAL '1' MONTH;
--12
SELECT
    SUM(l.extendedprice * (1 - l.discount)) as revenue
FROM hive.tpch.lineitem l,
     hive.tpch.part p
WHERE (
    p.partkey = l.partkey
    AND p.brand = 'Brand#12'
    AND p.container IN ('SM CASE', 'SM BOX', 'SM PACK', 'SM PKG')
    AND l.quantity >= 1 AND l.quantity <= 11
    AND p.size BETWEEN 1 AND 5
    AND l.shipmode IN ('AIR', 'AIR REG')
    AND l.shipinstruct = 'DELIVER IN PERSON'
)
OR (
    p.partkey = l.partkey
    AND p.brand = 'Brand#23'
    AND p.container IN ('MED BAG', 'MED BOX', 'MED PKG', 'MED PACK')
    AND l.quantity >= 10 AND l.quantity <= 20
    AND p.size BETWEEN 1 AND 10
    AND l.shipmode IN ('AIR', 'AIR REG')
    AND l.shipinstruct = 'DELIVER IN PERSON'
)
OR (
    p.partkey = l.partkey
    AND p.brand = 'Brand#34'
    AND p.container IN ('LG CASE', 'LG BOX', 'LG PACK', 'LG PKG')
    AND l.quantity >= 20 AND l.quantity <= 30
    AND p.size BETWEEN 1 AND 15
    AND l.shipmode IN ('AIR', 'AIR REG')
    AND l.shipinstruct = 'DELIVER IN PERSON'
);
--13
SELECT
    s.name,
    s.address
FROM hive.tpch.supplier s,
     hive.tpch.nation n
WHERE s.suppkey IN (
    SELECT ps.suppkey
    FROM hive.tpch.partsupp ps
    WHERE ps.partkey IN (
        SELECT p.partkey
        FROM hive.tpch.part p
        WHERE p.name LIKE 'forest%'
    )
    AND ps.availqty > (
        SELECT 0.5 * SUM(l.quantity)
        FROM hive.tpch.lineitem l
        WHERE l.partkey = ps.partkey
            AND l.suppkey = ps.suppkey
            AND l.shipdate >= DATE '1994-01-01'
            AND l.shipdate < DATE '1994-01-01' + INTERVAL '1' YEAR
    )
)
    AND s.nationkey = n.nationkey
    AND n.name = 'CANADA'
ORDER BY s.name;
--14
SELECT
    s.name,
    COUNT(*) as numwait
FROM hive.tpch.supplier s
INNER JOIN hive.tpch.lineitem l1 ON s.suppkey = l1.suppkey
INNER JOIN hive.tpch.orders o ON o.orderkey = l1.orderkey
INNER JOIN hive.tpch.nation n ON s.nationkey = n.nationkey
WHERE o.orderstatus = 'F'
    AND l1.receiptdate > l1.commitdate
    AND n.name = 'SAUDI ARABIA'
GROUP BY s.name
ORDER BY numwait DESC, s.name
LIMIT 10;
--15
SELECT
    cntrycode,
    COUNT(*) as numcust,
    SUM(acctbal) as totacctbal
FROM (
    SELECT
        SUBSTRING(c.phone, 1, 2) as cntrycode,
        c.acctbal
    FROM hive.tpch.customer c
    LEFT OUTER JOIN hive.tpch.orders o ON c.custkey = o.custkey
    WHERE SUBSTRING(c.phone, 1, 2) IN ('13', '31', '23', '29', '30', '18', '17')
        AND c.acctbal > 5000.00
        AND o.orderkey IS NULL
) as custsale
GROUP BY cntrycode
ORDER BY cntrycode;

