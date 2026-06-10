# Step11.2 MySQL Index Check

- Run ID: 20260609_171301
- Project root: /home/lin/projects/hadoop_project
- MySQL database: low_altitude_logistics
- Sample dt: 2026-05-21
- Generated at: 2026-06-09 17:13:01


## Current Indexes

```text
$ mysql -e "
SELECT
  table_name,
  index_name,
  non_unique,
  seq_in_index,
  column_name
FROM information_schema.statistics
WHERE table_schema = DATABASE()
  AND table_name IN (
    'area_recommendation',
    'area_overall_recommendation',
    'area_time_slot_recommendation',
    'delivery_mode_compare',
    'route_efficiency_rank',
    'map_area_node',
    'map_route_edge'
  )
ORDER BY table_name, index_name, seq_in_index;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
TABLE_NAME	INDEX_NAME	NON_UNIQUE	SEQ_IN_INDEX	COLUMN_NAME
area_overall_recommendation	idx_area_overall_area	1	1	area_id
area_overall_recommendation	idx_area_overall_score	1	1	overall_recommend_score
area_overall_recommendation	PRIMARY	0	1	id
area_recommendation	idx_area_rec_area	1	1	area_id
area_recommendation	idx_area_rec_dt_score	1	1	dt
area_recommendation	idx_area_rec_dt_score	1	2	area_recommend_score
area_recommendation	PRIMARY	0	1	id
area_time_slot_recommendation	idx_area_slot_area	1	1	area_id
area_time_slot_recommendation	idx_area_slot_dt_score	1	1	dt
area_time_slot_recommendation	idx_area_slot_dt_score	1	2	time_slot
area_time_slot_recommendation	idx_area_slot_dt_score	1	3	time_slot_recommend_score
area_time_slot_recommendation	idx_area_slot_slot	1	1	time_slot
area_time_slot_recommendation	PRIMARY	0	1	id
delivery_mode_compare	idx_delivery_compare_area	1	1	area_id
delivery_mode_compare	idx_delivery_compare_dt	1	1	dt
delivery_mode_compare	PRIMARY	0	1	id
map_area_node	idx_map_area_type	1	1	area_type
map_area_node	PRIMARY	0	1	id
map_area_node	uk_map_area_id	0	1	area_id
map_route_edge	idx_map_route_end	1	1	end_area_id
map_route_edge	idx_map_route_start	1	1	start_area_id
map_route_edge	PRIMARY	0	1	id
map_route_edge	uk_map_route_id	0	1	route_id
route_efficiency_rank	idx_route_rank_dt_score	1	1	dt
route_efficiency_rank	idx_route_rank_dt_score	1	2	route_recommend_score
route_efficiency_rank	idx_route_rank_route	1	1	route_id
route_efficiency_rank	PRIMARY	0	1	id
```

## Area Recommendation Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT dt, area_id, area_name, area_recommend_score
FROM area_recommendation
WHERE dt = '2026-05-21'
ORDER BY area_recommend_score DESC
LIMIT 10;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	area_recommendation	NULL	ref	idx_area_rec_dt_score	idx_area_rec_dt_score	82	const	12	100.00	Backward index scan
```

## Traffic Pressure Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT dt, area_id, area_name, avg_congestion_index
FROM area_recommendation
WHERE dt = '2026-05-21'
ORDER BY avg_congestion_index DESC
LIMIT 10;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	area_recommendation	NULL	ref	idx_area_rec_dt_score	idx_area_rec_dt_score	82	const	12	100.00	Using filesort
```

## Area Time Slot Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT dt, time_slot, area_id, time_slot_recommend_score
FROM area_time_slot_recommendation
WHERE dt = '2026-05-21'
ORDER BY time_slot_recommend_score DESC
LIMIT 10;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	area_time_slot_recommendation	NULL	ref	idx_area_slot_dt_score	idx_area_slot_dt_score	82	const	60	100.00	Using filesort
```

## Route Efficiency Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT dt, route_id, route_recommend_score, route_order_count
FROM route_efficiency_rank
WHERE dt = '2026-05-21'
ORDER BY route_recommend_score DESC, route_order_count DESC
LIMIT 10;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	route_efficiency_rank	NULL	ref	idx_route_rank_dt_score	idx_route_rank_dt_score	82	const	30	100.00	Using filesort
```

## Delivery Compare Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT dt, area_id, avg_saved_time_min
FROM delivery_mode_compare
WHERE dt = '2026-05-21'
ORDER BY avg_saved_time_min DESC
LIMIT 10;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	delivery_mode_compare	NULL	ref	idx_delivery_compare_dt	idx_delivery_compare_dt	82	const	12	100.00	Using filesort
```

## Map Area Join Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT n.area_id, n.area_name, r.dt, r.area_recommend_score
FROM map_area_node n
LEFT JOIN area_recommendation r ON n.area_id = r.area_id AND r.dt = '2026-05-21'
ORDER BY COALESCE(r.area_recommend_score, 0) DESC;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	n	NULL	ALL	NULL	NULL	NULL	NULL	12	100.00	Using temporary; Using filesort
1	SIMPLE	r	NULL	ref	idx_area_rec_dt_score,idx_area_rec_area	idx_area_rec_area	130	low_altitude_logistics.n.area_id	7	100.00	Using where
```

## Map Route Join Query Plan

```text
$ mysql -e "
EXPLAIN
SELECT r.route_id, r.start_area_id, r.end_area_id, e.route_recommend_score
FROM map_route_edge r
LEFT JOIN route_efficiency_rank e ON r.route_id = e.route_id AND e.dt = '2026-05-21'
ORDER BY e.route_recommend_score DESC, r.risk_level ASC;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
id	select_type	table	partitions	type	possible_keys	key	key_len	ref	rows	filtered	Extra
1	SIMPLE	r	NULL	ALL	NULL	NULL	NULL	NULL	30	100.00	Using temporary; Using filesort
1	SIMPLE	e	NULL	ref	idx_route_rank_dt_score,idx_route_rank_route	idx_route_rank_route	130	low_altitude_logistics.r.route_id	7	100.00	Using where
```

## Recommended Interpretation

- Existing indexes already cover the main `dt + score` recommendation queries.
- For the current demo scale, full scans on small map or dimension-style tables are acceptable.
- Optional future indexes are only worth adding if row counts grow or `EXPLAIN` shows expensive scans on larger data:
  - `area_recommendation(dt, avg_congestion_index)` for traffic pressure ranking.
  - `delivery_mode_compare(dt, avg_saved_time_min)` for saved-time ranking.
  - `area_time_slot_recommendation(dt, time_slot_recommend_score)` for all-slot ranking under one date.
  - `map_route_edge(route_status)` if route status filtering becomes common on larger route data.
- Do not add indexes merely because a query has `ORDER BY`; each extra index slows writes and sync jobs.
