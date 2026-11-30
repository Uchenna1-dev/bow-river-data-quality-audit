--- Step 10: Summary view of all five checks and how many issues each found

create or replace view mart.dq_summary as 
with checks(check_name, dq_dimension) as (
values('missing_critical_field','completeness'),('conflicting_duplicate','uniqueness'),
('value_out_of_range','validity'),('invalid_sample_date','validity'),('sampling_gap','timeliness')
)
select c.check_name, c.dq_dimension, count(adq.issue_id) as issues_found
from checks as c
left join audit.dq_issues as adq
on c.check_name = adq.check_name
group by c.check_name, c.dq_dimension;

select *
from mart.dq_summary;
