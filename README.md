# Trino vs Hive Performance Comparison on TPCH

## Project Overview

This project provides a comprehensive performance comparison between Trino and Apache Hive executing TPC-H benchmark queries (Scale Factor 1) on a Hadoop infrastructure. The analysis evaluates query execution times, resource utilization, and system responsiveness across two query processing engines accessing the same distributed data.

## Architecture

### Infrastructure Setup

The project uses a hybrid deployment architecture:

**Hadoop Infrastructure (Docker Containers)**
- NameNode: Hadoop HDFS name server (172.20.0.2)
- DataNode: Hadoop HDFS data server (172.20.0.3)
- Hive MetaStore PostgreSQL: Metadata database (172.20.0.4)
- Hive MetaStore Server: Metadata service (172.20.0.5)
- HiveServer2: Hive query service (172.20.0.6)

**Trino Installation (Local Machine)**
- Trino Server: Locally installed query coordinator and executor
- Trino CLI: Command-line interface for query execution

### Critical Configuration: /etc/hosts Resolution

**IMPORTANT**: For Trino running locally to connect to Hadoop services running in Docker containers, IP address resolution must be configured in the local system's `/etc/hosts` file:

```
172.20.0.2  namenode
172.20.0.3  datanode
```

Without this configuration, Trino will fail to resolve the container DNS names and cannot communicate with the Hadoop cluster. This is the primary prerequisite for the comparison to function correctly.

### Docker Compose Setup

The Hadoop infrastructure is orchestrated via `docker-compose.yml` which defines:
- Service isolation with dedicated container images
- Network configuration with bridge driver and static IP allocation (172.20.0.0/16 subnet)
- Health check mechanisms for service readiness
- Volume persistence for HDFS and PostgreSQL data
- Environment variable configuration via `hadoop-hive.env`

## Data and Schema

### TPC-H Benchmark (Scale Factor 1)

The benchmark uses the TPC-H standard schema with Scale Factor 1:

**Tables and Record Counts:**
- Customer: 150,000 records
- LineItem: 6,001,215 records
- Nation: 25 records
- Orders: 1,500,000 records
- Part: 200,000 records
- PartSupp: 800,000 records
- Region: 5 records
- Supplier: 10,000 records

**Data Loading Process:**
1. Trino accesses pre-generated TPCH schema from built-in connector (`tpch.sf1`)
2. Tables are created in Hive via Trino using CREATE TABLE AS SELECT (CTAS) statements
3. All 8 tables are populated through parallel data transfer across Hadoop distributed storage
4. Verification queries confirm row counts in both Hive and Trino

### Catalog Configuration

Trino connects to Hadoop through catalog configuration at `etc/catalog/hive.properties`:

```
connector.name=hive
hive.metastore.uri=thrift://172.20.0.5:9083
fs.hadoop.enabled=true
hive.recursive-directories=true
hive.ignore-absent-partitions=true
hive.storage-format=TEXTFILE
```

## Query Execution

### Test Query Set

15 representative TPC-H queries are executed and analyzed (Q1-Q15). Queries are categorized by complexity:

**Light Operations (Simple Queries):**
- Q1: Single-table aggregation with filtering
- Q6: Aggregate function with simple WHERE conditions
- Q11: Join between two tables with aggregate
- Q12: Complex WHERE clause with multiple conditions

**Heavy Operations (Complex Queries):**
- Q2-Q5: Multi-table joins with aggregations
- Q7-Q10: Complex joins with subqueries
- Q13-Q15: Nested subqueries and analysis functions

### Query Files

- `hive.sql`: Queries optimized for Hive syntax and execution engine
- `trino.sql`: Equivalent queries adapted for Trino execution
- `schema.txt`: Sample query output and structure for reference

## Performance Analysis

### Execution Time Comparison

Query execution times are measured and compared between Hive and Trino. The metric used is the speedup ratio: **Hive Average Time / Trino Average Time**

**Key Findings:**

1. **Caching Effect**: Trino demonstrates superior performance on repeated executions due to its in-memory query result caching mechanism. Initial execution is typically slower (establishing connections, planning), but subsequent runs show significant speedup.

2. **Light Query Performance**: For simple queries (Q1, Q6, Q11, Q12), Trino shows substantial speed advantages due to:
   - Optimized query planning
   - Distributed execution coordination
   - Lower connection overhead on warm caches

3. **Heavy Query Performance**: For complex multi-table queries, performance is more variable:
   - Hive's MapReduce optimization sometimes excels with complex joins
   - Trino's distributed query execution typically outperforms for analytical workloads
   - Memory availability becomes a limiting factor

### Speedup Analysis by Category

**Light Operations Average Speedup**: Trino consistently outperforms by significant margins for simple queries

**Heavy Operations Average Speedup**: Performance varies; Trino generally maintains advantage but margin is reduced

**Overall Average Speedup**: Calculated across all 15 queries, accounting for both execution phases

### Analysis Outputs

Results are saved in multiple formats for analysis:

- `Query_analysis_Results.csv`: Raw timing data with Hive and Trino execution times
- `1_speedup_by_query.png`: Bar chart showing speedup ratio for each individual query
- `2_speedup_by_category.png`: Grouped visualization comparing light vs heavy query performance
- `3_hive_vs_trino_comparison.png`: Side-by-side execution time comparison across all queries

## Execution Steps

### 1. Start Hadoop Infrastructure

```bash
docker-compose up -d
# Wait for all services to become healthy (30-60 seconds)
docker-compose ps
```

### 2. Configure Local System for Trino-Hadoop Connectivity

Edit `/etc/hosts` and add:
```
172.20.0.2  namenode
172.20.0.3  datanode
```

This step is MANDATORY for Trino to connect to Hadoop services.

### 3. Create TPCH Schema in Hive

Connect to HiveServer2:
```bash
beeline -u jdbc:hive2://localhost:10000
```

Create the schema:
```sql
CREATE SCHEMA IF NOT EXISTS tpch LOCATION '/user/hive/warehouse/tpch.db';
```

### 4. Install and Start Trino

Extract Trino 4.76 distribution:
```bash
tar -xzf trino-server-476.tar.gz
cd trino-server-476
```

Start Trino server:
```bash
./bin/launcher run
```

In another terminal, connect to Trino CLI:
```bash
java --enable-native-access=ALL-UNNAMED -jar ./trino.jar --server http://127.0.0.1:8080
```

Verify catalog connectivity:
```sql
SHOW CATALOGS;
SHOW SCHEMAS FROM hive;
SHOW TABLES FROM hive.tpch;
```

### 5. Load TPCH Data into Hive

Execute data loading from Trino CLI. All 8 TPCH tables are created and populated:

```sql
CREATE TABLE hive.tpch.customer AS SELECT * FROM tpch.sf1.customer;
CREATE TABLE hive.tpch.lineitem AS SELECT * FROM tpch.sf1.lineitem;
CREATE TABLE hive.tpch.nation AS SELECT * FROM tpch.sf1.nation;
CREATE TABLE hive.tpch.orders AS SELECT * FROM tpch.sf1.orders;
CREATE TABLE hive.tpch.part AS SELECT * FROM tpch.sf1.part;
CREATE TABLE hive.tpch.partsupp AS SELECT * FROM tpch.sf1.partsupp;
CREATE TABLE hive.tpch.region AS SELECT * FROM tpch.sf1.region;
CREATE TABLE hive.tpch.supplier AS SELECT * FROM tpch.sf1.supplier;
```

Verify data loading:
```sql
SELECT COUNT(*) FROM hive.tpch.customer;  -- Should return 150000
SELECT COUNT(*) FROM hive.tpch.lineitem;  -- Should return 6001215
```

### 6. Execute Query Tests

Run all 15 test queries against both Hive and Trino:

**In Hive (via BeeLine):**
```bash
beeline -u jdbc:hive2://localhost:10000 -f hive.sql
```

**In Trino (via CLI):**
```
trino> source 'trino.sql'
```

Execute queries manually and record timing results. Multiple executions per query reveal caching effects:
- **Run 1**: Cold cache (Trino slower due to planning overhead)
- **Run 2-3**: Warm cache (Trino typically much faster)

### 7. Analyze Results

Generate comparison visualizations using the included Python script:

```bash
python3 chart_make.py
```

This produces:
- `1_speedup_by_query.png`: Speedup visualization
- `2_speedup_by_category.png`: Category-based comparison
- `3_hive_vs_trino_comparison.png`: Time comparison chart

## Key Insights

### Trino Advantages

1. **Query Planning**: Faster query planning and optimization
2. **Caching**: In-memory result caching for repeated queries
3. **Distributed Execution**: Superior coordination of distributed query execution
4. **Simple Queries**: Significantly faster for light analytical queries
5. **Connection Efficiency**: Lower overhead once connected

### Hive Advantages

1. **MapReduce Integration**: Optimized execution of complex MapReduce-style operations
2. **Complex Joins**: Occasionally outperforms Trino on multi-way joins
3. **Historical Optimization**: Years of optimization for Hadoop ecosystems
4. **Stability**: Proven stable for long-running batch workloads

### Connection Overhead

Both systems require proper network configuration. The critical dependency is Trino's ability to resolve Hadoop container hostnames through `/etc/hosts` configuration. Without this setup, Trino cannot access any Hadoop data, making proper system configuration essential before any comparison is possible.

## Performance Metrics

### Measurement Methodology

- Timing includes full execution lifecycle: planning, execution, result serialization
- Cold runs measure planning and data access overhead
- Warm runs measure query execution efficiency with cached data
- Speedup ratio = (Hive Time) / (Trino Time)
- Ratio > 1.0 indicates Trino is faster
- Ratio < 1.0 indicates Hive is faster

### Statistical Summary

Query Analysis Results CSV contains:
- Query identifiers (Q1-Q15)
- Hive average execution time
- Trino average execution time
- Speedup calculations

## Repository Structure

```
├── docker-compose.yml              # Hadoop Docker orchestration
├── hadoop-hive.env                 # Hadoop environment variables
├── hive.sql                        # Hive test queries
├── trino.sql                       # Trino test queries
├── schema.txt                      # Schema documentation
├── terminal.txt                    # Setup and execution logs
├── chart_make.py                   # Analysis visualization generator
├── Query_Analysis_Result.csv       # Performance metrics
├── 1_speedup_by_query.png         # Query-level speedup chart
├── 2_speedup_by_category.png      # Category comparison chart
└── 3_hive_vs_trino_comparison.png # Execution time comparison
```

Ignored directories (not included in repository):
- `trino 476/`: Trino installation directory

## Troubleshooting

### Common Issues

**Trino Cannot Connect to Hive MetaStore**
- Verify `/etc/hosts` contains correct IP addresses for namenode and datanode
- Verify Docker containers are running: `docker-compose ps`
- Check firewall rules allow connection to port 9083 (Thrift MetaStore)

**Queries Return Different Results Between Hive and Trino**
- Verify data was loaded completely: Run COUNT(*) on all tables
- Check for data type mismatches in query predicates
- Review query syntax for Hive vs Trino compatibility

**Performance Metrics are Unreliable**
- Ensure no other heavy workloads are running
- Run each query at least 3 times to account for caching
- Clear OS caches between cold-run measurements if possible

## References

- Apache Hive Documentation: https://hive.apache.org/
- Trino Documentation: https://trino.io/docs/476/
- Docker Compose Reference: https://docs.docker.com/compose/