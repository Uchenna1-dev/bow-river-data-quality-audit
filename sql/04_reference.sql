drop table if exists staging.sampling_points;
create table staging.sampling_points as
select sampling_point_id, count(*) as n_rows,
min(sampling_point_label) as site_name,
min(latitude) as latitude,
min(longitude) as longitude,
min(sample_ts) as first_sampled,
max(sample_ts) as last_sampled
from staging.observations
group by sampling_point_id;

drop table if exists ref.determinands;
create table ref.determinands
(determinand_code text PRIMARY KEY, short_name text, expected_unit text);
insert into ref.determinands 
(determinand_code, short_name, expected_unit)
select determinand_code, MIN(determinand_label), MIN(unit) from staging.observations
group by determinand_code ;

select count(*) from ref.determinands;

select * from ref.determinands;

drop table if exists ref.plausible_ranges;
create table ref.plausible_ranges
(determinand_code text primary key, min_value numeric, max_value numeric, rationale text);
insert into ref.plausible_ranges
(determinand_code, min_value, max_value, rationale) values
('3359', 0, 14, 'pH scale'),
('3360', 0, 14, 'pH scale'),
('840', -1, 35, 'Liquid river water'),
('3361', 0, 20, 'Well above saturation'),
('3362', 0, 20, 'Well above saturation'),
('605', 0, 50, 'Concentrations cannot be negative'),
('730', 0, 20, 'Concentrations cannot be negative'),
('864', 0, 4000, 'Cannot be negative');

select count(*) from ref.plausible_ranges;

drop table if exists ref.stations;
create table ref.stations
(station_number text primary key, river_order integer, reach text, agency_water_samples integer);
insert into ref.stations
(station_number, river_order,reach,agency_water_samples) values
('AB05BM0505', 1, 'Upstream of Bonnybrook outfall', 98),
('AB05BM0485', 2, 'Upstream of Bonnybrook outfall', 4),
('AB05BM0042', 3, 'Upstream of Bonnybrook outfall', 75),
('AB05BM0041', 4, 'Below Bonnybrook outfall', 49),
('AB05BM0046', 5, 'Below Bonnybrook outfall', 80),
('AB05BM0025', 6, 'Below Bonnybrook outfall', 141);

select count(*) from ref.stations;