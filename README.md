# Bow River Data Quality Audit

A SQL data quality audit of public water quality monitoring data from the Bow River in Calgary, Alberta, with a Power BI dashboard to follow. The project takes an unvalidated public extract, runs five data quality checks against it, logs every issue it finds in one table, and turns the results into a dashboard.

**Status:** complete. All five data quality checks run, feed a summary view, and are reported in a two page Power BI dashboard.

**Tools:** PostgreSQL, DBeaver, Power BI, Python (initial profiling)

## The data

| | |
| --- | --- |
| Source | Government of Alberta surface water quality data, Bow River stations in Calgary |
| Downloaded | 23 October 2026 |
| Size | 594 measurements, 30 columns |
| Stations | 6 on the Bow River, upstream and downstream of the Bonnybrook sewage treatment plant |
| Period | May 1981 to August 1998 |
| Determinands | 8: ammonia, phosphorus, water temperature, turbidity, pH (field and lab), dissolved oxygen (field meter and Winkler) |

## How it works

The database is built in layers, so every number can be traced back to the original file:

| Layer | Holds |
| --- | --- |
| `raw` | The CSV exactly as downloaded, every column stored as text so a malformed value can never break the load |
| `staging` | A cleaned copy: spaces trimmed, blanks turned into NULL, numbers and dates converted into proper types |
| `ref` | Lookup tables: determinands, physically plausible ranges, station positions along the river |
| `audit` | One issue log that every data quality check writes to |
| `mart` | A summary view of issue counts for the Power BI dashboard |

## Dashboard

The Power BI dashboard reads from the `mart.dq_summary` view and the issue log, so it updates whenever the checks are rerun. Clicking a check in the table filters the rest of the page to that check.

**Page 1: audit results.** Headline counts, every check with a pass or fail marker, the details of each issue, and how many measurements each station contributed.

![Audit results page](images/dashboard_audit_results.png)

**Page 2: sampling coverage.** Measurements per year, coloured by whether the station sits above or below the Bonnybrook outfall. Every downstream sample comes from the 1980s and every upstream sample from the 1990s, which is why the nutrient comparison below cannot be read as proof of an outfall effect.

![Sampling coverage page](images/dashboard_sampling_coverage.png)

## Audit results

Five checks ran against the 594 cleaned rows. Three passed and two found one issue each. Every failure is logged in `audit.dq_issues` with its row ID, so it can be traced back to the source.

| Check | Dimension | Issues found | What it looks for |
| --- | --- | --- | --- |
| Missing critical field | Completeness | 0 | Rows with no site, date, determinand or result |
| Conflicting duplicate | Uniqueness | **1** | Two rows for the same station, time and determinand |
| Value out of range | Validity | 0 | Results outside the physically possible range, such as a pH above 14 |
| Invalid sample date | Validity | 0 | Dates in the future or before the agency's records begin (1981) |
| Sampling gap | Timeliness | **1** | A station going more than a year between visits |

**The conflicting duplicate.** Station AB05BM0025 has two ammonia samples logged at 08:00 on 19 July 1989, with different sample numbers, the same method and different results: 0.28 and 0.11 mg/L. Nothing in the data says which is right, so any average for that station depends on which row is kept. It is logged as high severity.

**The sampling gap.** Station AB05BM0041, below the Bonnybrook outfall, went 629 days without a sample, from October 1982 to July 1984. It is logged as medium severity: no value is wrong, but there is a hole in the record.

The passing checks stay in the pipeline. They found nothing in this extract, but they would catch a problem if new data were loaded. Each check deletes its own old entries before inserting, so the whole audit can be rerun without logging anything twice.

## Profiling findings

**1. The date format trap.** Every date in the file is `MM/DD/YYYY`. 385 rows prove it (the second number is above 12), no row suggests day first, and 209 rows are ambiguous, such as `07/06/1989`. A UK style day first parser would reject 385 rows and silently misdate 194 more, making the data appear to end in 1995. The pipeline parses every date with an explicit month first pattern instead of relying on locale settings.

**2. Hidden blanks.** 31 values in `MeasurementFlag` look empty but contain a single space, so a search for missing values would not find them. They were found by measuring each value's length, not by eye.

**3. Completeness.** Three qualifier columns are 100% empty, `QCSampleFlag` holds the same value on every row, and `MethodDetectionLimit` is blank on 378 rows (64%), all of them field measurements.

**4. Uneven coverage.** The extract holds 246 of the 447 water samples the agency lists for these stations (55%). One station has 2 rows; another has 176. There are no samples from 1985 to 1988 or 1990 to 1993.

**5. Nutrients below the outfall, with a caveat.** Below the Bonnybrook outfall, median ammonia is 1.55 mg/L against 0.01 mg/L upstream, and median phosphorus is 1.0 mg/L against 0.019 mg/L. However, the downstream station was sampled in 1981 to 1984 and the upstream stations in 1994 to 1998, so location and time cannot be separated. The result is consistent with an outfall effect but does not prove one.

**Profiling checks passed:** no exact duplicate rows, no negative or non numeric values, one unit per determinand, and station coordinates that match the agency's station records exactly.

**Staging layer sign off:** 594 rows, 0 dates that failed to convert, 0 values that failed to convert.

## Progress

* [x] Database, schemas and raw table
* [x] Load and reconcile the CSV (594 rows, 6 stations)
* [x] Staging table: cleaning, type conversion, month first date parsing, primary key
* [x] Reference tables: determinands, plausible ranges, stations
* [x] Issue log table
* [x] Checks 1 and 2: missing fields and duplicates
* [x] Checks 3 and 4: values out of range and bad dates
* [x] Check 5: gaps in sampling
* [x] Summary view of issue counts
* [x] Power BI dashboard (one or two pages)
* [x] Final write up

## Repository structure

```
data/
  raw/bow_river_raw.csv            the extract as downloaded from the Government of Alberta
  reference/agency_stations.csv    the agency's station list, used to check coverage and coordinates
images/
  dashboard_audit_results.png      Power BI page 1
  dashboard_sampling_coverage.png  Power BI page 2
sql/
  01_schema.sql                    creates the database layers and the raw table
  02_load.sql                      loads the CSV and stamps each row with its source file
  03_staging.sql                   builds the cleaned, typed staging table
  04_reference.sql                 builds the sampling point summary and the determinand, range and station lookups
  05_issue_log.sql                 creates the audit table every check writes to
  06_checks_completeness.sql       checks 1 and 2: missing critical fields and conflicting duplicates
  07_checks_validity.sql           checks 3 and 4: values outside plausible ranges and invalid sample dates
  08_checks_coverage.sql           check 5: gaps of more than a year between visits to a station
  09_summary_view.sql              mart.dq_summary: every check with its issue count, passes included
```

## How to run

1. Install PostgreSQL 16 or later and create a database called `water_quality`.
2. Run the scripts in the `sql` folder in number order.
3. Scripts 06 to 09 can be rerun at any time; each check clears its own old entries first.
4. The load script uses psql's `\copy` and reads `data/raw/bow_river_raw.csv`; run it from the repository folder, or update the path.
