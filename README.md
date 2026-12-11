# Hospital Operations, Healthcare Costs and Patient Utilization Analysis Using SQL

An end-to-end healthcare analytics case study using MySQL and MySQL Workbench. The project converts interconnected hospital records into insights that can support operational planning, financial review and patient follow-up.

## Business problem

Hospital management needs a consolidated understanding of healthcare service utilization, encounter durations, treatment costs, insurance coverage and repeat patient visits to inform operational and financial decisions.

## Dataset

Source: [Maven Analytics — Hospital Patient Records](https://mavenanalytics.io/data-playground/hospital-patient-records). The dataset contains synthetic healthcare records covering 2011–2022. The following counts reflect the database imported for this project.

| Table | Records | Description |
|---|---:|---|
| Patients | 974 | Patient demographic information |
| Payers | 10 | Insurance payer information |
| Organizations | 1 | Hospital organization information |
| Encounters | 27,891 | Healthcare encounters, claim costs and coverage |
| Procedures | 47,701 | Recorded medical procedures and base costs |
| **Total** | **76,577** | |

Download the original CSV files from the source above. The data is synthetic; findings are educational and do not establish actual hospital performance.

## Project objectives and business questions

### 1. Encounters overview

- Q1: Annual encounter counts.
- Q2: Annual percentage distribution of encounter classes.
- Q3: Percentage of encounters lasting more than 24 hours versus 24 hours or less.
- Q9: Average encounter duration by encounter class.
- Q10: Average procedures per encounter by encounter class.

### 2. Cost and coverage insights

- Q4: Number and percentage of encounters with zero recorded payer coverage.
- Q5: Top 10 most frequently performed procedures and their average base costs.
- Q6: Average total claim cost by payer.
- Q11: Percentage of total claim costs covered by each payer.
- Q12: Total uncovered claim costs by encounter class.

### 3. Patient behavior analysis

- Q7: Unique inpatient patients by year and quarter.
- Q8: Unique patients returning within 30 days of a previous encounter.
- Q13: Encounter volumes by patient age group.
- Q14: Distribution of patients by visit frequency.
- Q15: Top five recorded reasons for emergency encounters.

## SQL implementation

Each of the 15 questions is implemented in four formats, for a total of 60 analytical queries:

1. Basic query
2. Aggregate / enhanced query
3. Subquery / derived table
4. Common table expression (CTE)

The enhanced queries provide additional analytical metrics. The 21-slide project presentation focuses on the original eight questions and their selected SQL implementations.

## Database design and workflow

1. Create the five MySQL tables with appropriate data types and primary keys.
2. Import the CSV files using `LOAD DATA LOCAL INFILE` and convert date/time fields into SQL-compatible formats.
3. Add the auto-incrementing procedure identifier and establish foreign keys.
4. Generate the EER diagram using MySQL Workbench reverse engineering.
5. Validate missing essential values, duplicates, dates, financial values and relationship consistency.
6. Execute analytical queries and interpret results.

The database includes five one-to-many relationships: patients to encounters, organizations to encounters, payers to encounters, patients to procedures, and encounters to procedures.

## How to run

- Install MySQL Server 8.0+ and MySQL Workbench.
- Download the five CSV files from Maven Analytics.
- Run the schema creation script and import the CSV files into the matching tables. Adjust local file paths and enable local infile support if needed.
- Ensure primary and foreign keys and the procedure identifier are configured. Run any separately saved validation/setup scripts as applicable.
- Select the hospital database and execute `Hospital_Analytics_60_Queries_Final.sql` question by question.
- Review the query outputs in MySQL Workbench. If the self-join for Q8 is slow, inspect the execution plan and consider a composite index on `(PATIENT, START)`.

## Tools and concepts

MySQL 8.0+ · MySQL Workbench · SQL joins · Aggregate functions · Conditional aggregation · Subqueries · CTEs · Window functions · Date/time functions · Primary and foreign keys · EER modeling · Data quality validation · PowerPoint

## Scope and limitations

The analysis describes historical synthetic records. Claim costs are not equivalent to hospital profit or actual patient payments. Zero payer coverage does not necessarily mean a patient is uninsured. Return visits within 30 days include all encounter classes and are not necessarily avoidable inpatient readmissions. The project supports further investigation and planning rather than claiming measured improvements in hospital outcomes.
