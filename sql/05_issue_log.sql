drop table if exists audit.dq_issues;
create table audit.dq_issues
(issue_id serial primary key, observation_id integer, sampling_point_id text,
determinand_code text, check_name text not null, dq_dimension text not null, 
severity text not null, detail text);


select count(*) from audit.dq_issues;