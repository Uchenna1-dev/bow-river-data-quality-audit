--- Step 9: Coverage check
--- Check 5: flags any station that went more than a year between samples

delete from audit.dq_issues where check_name = 'sampling_gap'; ---so the check can rerun without logging the gap twice

with visits as (select sampling_point_id, sample_ts, min(observation_id) as observation_id
from staging.observations
group by sampling_point_id, sample_ts
),
with_previous as (select sampling_point_id, sample_ts, observation_id,
lag(sample_ts) over(partition by sampling_point_id
order by sample_ts) as previous_ts
from visits
)
insert into audit.dq_issues 
(observation_id, sampling_point_id, check_name, dq_dimension, severity, detail)
select observation_id, sampling_point_id, 'sampling_gap','timeliness','medium','more than a year since the previous sample at this station'
from with_previous
where sample_ts - previous_ts > interval '365 days';

select *
from audit.dq_issues;
