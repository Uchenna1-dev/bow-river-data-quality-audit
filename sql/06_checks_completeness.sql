insert into audit.dq_issues
(observation_id, sampling_point_id, determinand_code, check_name, dq_dimension,severity,detail)
select observation_id, sampling_point_id, determinand_code, 'missing_critical_field', 'completeness','critical','missing site, date, determinand or result' from staging.observations
where sampling_point_id is null or sample_ts is null or determinand_code is null or result_value is null