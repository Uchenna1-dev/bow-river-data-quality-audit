--- Step 8: Validity checks
--- Check 3: flags any result outside the physically possible range for its determinand

--- Preview: any results outside their range (returned 0 rows)
select so.observation_id, so.determinand_code, so.result_value,rpr.min_value,rpr.max_value
from staging.observations as so
left join ref.plausible_ranges as rpr
on so.determinand_code = rpr.determinand_code
where so.result_value < rpr.min_value
	or so.result_value  > rpr.max_value;

delete from audit.dq_issues where check_name = 'value_out_of_range';

insert into audit.dq_issues
(observation_id,sampling_point_id,determinand_code, check_name, dq_dimension, severity, detail)
select so.observation_id, so.sampling_point_id, so.determinand_code,'value_out_of_range', 'validity','high','result outside the physically possible range for this determinand'
from staging.observations as so
left join ref.plausible_ranges as rpr
on so.determinand_code = rpr.determinand_code
where so.result_value < rpr.min_value
	or so.result_value  > rpr.max_value;

select *
from audit.dq_issues;

--- Check 4: flags any sample dated in the future or before the agency's water records begin

--- Preview: any dates outside the valid window (returned 0 rows)
select observation_id, sampling_point_id,sample_ts
from staging.observations
where sample_ts > now() or sample_ts < '1981-01-01';

delete from audit.dq_issues where check_name = 'invalid_sample_date';

insert into audit.dq_issues
(observation_id,sampling_point_id,determinand_code, check_name,dq_dimension,severity,detail)
select observation_id,sampling_point_id, determinand_code, 'invalid_sample_date','validity','high',
'sample date is in the future or before records began'
from staging.observations
where sample_ts > now() or sample_ts < '1981-01-01';

select *
from audit.dq_issues;
