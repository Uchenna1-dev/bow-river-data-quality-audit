--- Step 7: Completeness and uniqueness checks
--- Each check deletes its own old entries first, so the script can be rerun without logging the same issue twice

--- Check 1: flags any row missing a site, date, determinand or result as a critical completeness issue worth investigating
delete from audit.dq_issues where check_name = 'missing_critical_field';

insert into audit.dq_issues
(observation_id, sampling_point_id, determinand_code, check_name, dq_dimension,severity,detail)
select observation_id, sampling_point_id, determinand_code, 'missing_critical_field', 'completeness','critical','missing site, date, determinand or result' from staging.observations
where sampling_point_id is null or sample_ts is null or determinand_code is null or result_value is null;

--- Check 2: flags rows with the same station, time and determinand as another row
delete from audit.dq_issues where check_name = 'conflicting_duplicate';

with numbered as (select observation_id, sampling_point_id, sample_ts, determinand_code,
	row_number()over(partition by sample_ts, sampling_point_id, determinand_code 
			order by observation_id) as row_num
from staging.observations)
insert into audit.dq_issues
(observation_id, sampling_point_id, determinand_code, check_name, dq_dimension,severity,detail)
select observation_id, sampling_point_id, determinand_code, 'conflicting_duplicate','uniqueness','high','same station, time and determinand as another row with a different result'
from numbered 
where row_num > 1;

--- Investigating the duplicate check 2 found: two ammonia samples at AB05BM0025 at the same minute, with results of 0.28 and 0.11 mg/L
select *
from staging.observations
where sample_ts = '1989-07-19 08:00:00'
and sampling_point_id = 'AB05BM0025'
and determinand_code = '605';

select *
from audit.dq_issues;
