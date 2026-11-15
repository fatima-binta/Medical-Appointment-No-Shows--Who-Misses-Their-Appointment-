---MEDICAL APPOINTMENT NO-SHOW ANALYSIS (SQL SERVER)
---DATA SOURCE (PARTS 1 TO 5): KAGGLE "MEDICAL APPOINTMENT NO SHOWS" BY JONI HOPPEN (KaggleV2-May-2016.csv), https://www.kaggle.com/joniarroba/noshowappointments.
---PUBLIC HOSPITAL APPOINTMENTS IN VITORIA, BRAZIL, 29 APRIL TO 8 JUNE 2016. LICENCE: (CHECK THE KAGGLE PAGE AND ADD IT HERE BEFORE PUBLISHING).
---DATA SOURCE (PART 6): SYNTHETIC TABLES GENERATED WITH MANAS AI. NOT REAL DATA.
---THE CLEANING, ANALYSIS AND RISK TIERS ARE MY OWN WORK. THE RISK TIERS ARE AN ILLUSTRATIVE RULE, NOT A VALIDATED TOOL.
---RULE: NEVER MODIFY THE SOURCE. ALL WORK HAPPENS ON COPIES.
---ORDER: AUDIT, BACKUP, CLEAN COPY, EDA, RISK VIEW, VALIDATION, THEN THE SEPARATE SYNTHETIC SCENARIO (PART 6).
---PARTS 1 TO 5 USE THE REAL KAGGLE DATA. PART 6 USES AI-GENERATED SYNTHETIC TABLES. ITS RESULTS ARE NEVER REAL FINDINGS.
---RUN EACH PART IN ORDER. GO SEPARATES BATCHES.
---RAW TABLE: [dbo].[KaggleV2-May-2016] MUST BE THE UNTOUCHED IMPORT (ORIGINAL COLUMN NAMES: Hipertension, Handcap, No_show).
---IF PART 1 SAYS A COLUMN NAME IS INVALID, CHECK THE REAL NAMES IN QUERY 1.1 AND CHANGE THEM IN THE SCRIPT.
-- >> fresh start: the raw table was imported once into a new database and is never changed by this script.
-- >> if your database has a different name from [Medical Appointment], change the USE line below.
-- >> the no-show column is stored as 1 and 0 in this import. the cleaning query turns it into a clear 1 = no-show and 0 = attended flag, and every rate below counts the 1s.
-- >> what it does: opens the project database so every query below runs inside it.
USE [Medical Appointment];
GO

/* ===================== PART 1: AUDIT (READ ONLY) ===================== */

---1.1 COLUMNS AND DATA TYPES
-- >> what it does: lists every column and how SQL Server stored it (for example dates stored as text).
SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'KaggleV2-May-2016'
ORDER BY ORDINAL_POSITION;
GO

---1.2 ROW COUNT AND PREVIEW
-- >> what it does: counts the rows and shows 10 of them.
---RESULT: 110,527
SELECT COUNT(*) AS total_rows FROM [dbo].[KaggleV2-May-2016];
SELECT TOP 10 * FROM [dbo].[KaggleV2-May-2016];
GO

---1.3 MISSING VALUES
-- >> what it does: counts empty (NULL) values in each main column. 0 means complete.
---RESULT: MISSING_PATIENT 5, MISSING_APPOINTMENT_ID 0, MISSING_SCHEDULED 0, MISSING_APPOINTMENT_DAY 0, MISSING_GENDER 0, MISSING_AGE 1, MISSING_NEIGHBOURHOOD 0, MISSING_NO_SHOW 0.
SELECT
SUM(CASE WHEN PatientId IS NULL THEN 1 ELSE 0 END) AS missing_patient,
SUM(CASE WHEN AppointmentID IS NULL THEN 1 ELSE 0 END) AS missing_appointment_id,
SUM(CASE WHEN ScheduledDay IS NULL THEN 1 ELSE 0 END) AS missing_scheduled,
SUM(CASE WHEN AppointmentDay IS NULL THEN 1 ELSE 0 END) AS missing_appointment_day,
SUM(CASE WHEN Gender IS NULL THEN 1 ELSE 0 END) AS missing_gender,
SUM(CASE WHEN Age IS NULL THEN 1 ELSE 0 END) AS missing_age,
SUM(CASE WHEN Neighbourhood IS NULL THEN 1 ELSE 0 END) AS missing_neighbourhood,
SUM(CASE WHEN [No_show] IS NULL THEN 1 ELSE 0 END) AS missing_no_show
FROM [dbo].[KaggleV2-May-2016];
GO

---1.4 REPEATED APPOINTMENTS AND PATIENTS
-- >> what it does: compares rows with distinct appointments and distinct patients.
-- >> a patient can book many appointments, so fewer patients than rows is normal. fewer appointment ids than rows means duplicate rows.
---RESULT: TOTAL_ROWS 110527, DISTINCT_APPOINTMENTS 110527, DISTINCT_PATIENTS 62294.
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT AppointmentID) AS distinct_appointments,
       COUNT(DISTINCT PatientId) AS distinct_patients
FROM [dbo].[KaggleV2-May-2016];
GO

---1.5 VALUES THAT SHOULD NOT EXIST
-- >> what it does: counts impossible ages and appointments dated before they were booked.
-- >> the date text has a T and a Z in it ('2016-04-29T18:38:08Z'), so both are stripped before converting. TRY_CONVERT gives NULL when a date cannot be read.
---RESULT: NEGATIVE_AGE 0, AGE_OVER_110 5, APPOINTMENT_BEFORE_BOOKING 5, SCHEDULED_NOT_A_DATE 0, APPOINTMENT_NOT_A_DATE 0.
SELECT
SUM(CASE WHEN TRY_CAST(Age AS INT) < 0 THEN 1 ELSE 0 END) AS negative_age,
SUM(CASE WHEN TRY_CAST(Age AS INT) > 110 THEN 1 ELSE 0 END) AS age_over_110,
SUM(CASE WHEN TRY_CONVERT(DATE, REPLACE(REPLACE(CAST(AppointmentDay AS VARCHAR(50)), 'T', ' '), 'Z', ''))
          < TRY_CONVERT(DATE, REPLACE(REPLACE(CAST(ScheduledDay AS VARCHAR(50)), 'T', ' '), 'Z', ''))
         THEN 1 ELSE 0 END) AS appointment_before_booking,
SUM(CASE WHEN TRY_CONVERT(DATETIME, REPLACE(REPLACE(CAST(ScheduledDay AS VARCHAR(50)), 'T', ' '), 'Z', '')) IS NULL THEN 1 ELSE 0 END) AS scheduled_not_a_date,
SUM(CASE WHEN TRY_CONVERT(DATE, REPLACE(REPLACE(CAST(AppointmentDay AS VARCHAR(50)), 'T', ' '), 'Z', '')) IS NULL THEN 1 ELSE 0 END) AS appointment_not_a_date
FROM [dbo].[KaggleV2-May-2016];
GO

---1.6 WHAT VALUES EACH CATEGORY HOLDS
-- >> what it does: lists every different value in the yes/no and category columns, with counts. anything unexpected is a data-quality problem.
SELECT 'Gender' AS column_name, CAST(Gender AS VARCHAR(50)) AS value, COUNT(*) AS rows_count FROM [dbo].[KaggleV2-May-2016] GROUP BY Gender
UNION ALL SELECT 'Scholarship', CAST(Scholarship AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY Scholarship
UNION ALL SELECT 'Hipertension', CAST(Hipertension AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY Hipertension
UNION ALL SELECT 'Diabetes', CAST(Diabetes AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY Diabetes
UNION ALL SELECT 'Alcoholism', CAST(Alcoholism AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY Alcoholism
UNION ALL SELECT 'Handcap', CAST(Handcap AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY Handcap
UNION ALL SELECT 'SMS_received', CAST(SMS_received AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY SMS_received
UNION ALL SELECT 'No-show', CAST([No_show] AS VARCHAR(50)), COUNT(*) FROM [dbo].[KaggleV2-May-2016] GROUP BY [No_show]
ORDER BY column_name, value;
GO

---1.7 AGE RANGE AND DATE RANGE
-- >> what it does: shows the oldest and youngest ages, and the first and last appointment dates (how long a period the data covers).
---RESULT: MIN_AGE 0, MAX_AGE 115, FIRST_APPOINTMENT 2016-04-29, LAST_APPOINTMENT 2016-06-08.
-- >> patients over 110 stay in the data (they fall in the Senior group). check how many there are, and whether they matter to a result.
SELECT MIN(TRY_CAST(Age AS INT)) AS min_age,
       MAX(TRY_CAST(Age AS INT)) AS max_age,
       MIN(TRY_CONVERT(DATE, REPLACE(REPLACE(CAST(AppointmentDay AS VARCHAR(50)), 'T', ' '), 'Z', ''))) AS first_appointment,
       MAX(TRY_CONVERT(DATE, REPLACE(REPLACE(CAST(AppointmentDay AS VARCHAR(50)), 'T', ' '), 'Z', ''))) AS last_appointment
FROM [dbo].[KaggleV2-May-2016];
GO

/* ===================== PART 2: BACKUP AND CLEAN COPY ===================== */

---BACKUP AS IS
-- >> what it does: makes a full untouched copy of the raw table, only if the backup does not exist yet.
IF OBJECT_ID(N'dbo.medical_appointment_BACKUP', N'U') IS NULL
    SELECT * INTO dbo.medical_appointment_BACKUP
    FROM dbo.[KaggleV2-May-2016];
GO

-- >> what it does: confirms the backup holds every row (must equal the raw count in 1.2).
---RESULT: BACKUP_ROWS 110527
SELECT COUNT(*) AS backup_rows FROM dbo.medical_appointment_BACKUP;
GO

---CHECK THE SOURCE OUTCOME VALUES
-- >> what it does: lists every value the no-show column holds in the backup, with counts. check it before cleaning, because the cleaning query decides what each value means.
---RESULT: SOURCE VALUE 0 = 88,208 ROWS, SOURCE VALUE 1 = 22,319 ROWS. TOTAL 110,527.
---1 MEANS THE PATIENT DID NOT SHOW UP: 22,319 / 110,527 = 20.19%.
-- >> cleaning left out 11 rows in total: 5 no-show rows and 6 attended rows (22,319 - 22,314 and 88,208 - 88,202). by reason: 5 appointments before booking, 5 with no patient id and 1 with no age.
SELECT CAST([No_show] AS NVARCHAR(50)) AS source_no_show_value,
       COUNT(*) AS rows_count
FROM dbo.medical_appointment_BACKUP
GROUP BY CAST([No_show] AS NVARCHAR(50))
ORDER BY source_no_show_value;
GO

---ONE CLEANING QUERY
-- >> what it does: builds the clean working copy from the backup in one step. it does five things.
-- >> 1. fixes the source typos in column names (Hipertension becomes hypertension, Handcap becomes disability_count, No_show becomes no_show).
-- >> 2. turns the date text into real dates (ScheduledDay with its time, AppointmentDay as a date).
-- >> 3. makes the number columns real numbers.
-- >> 4. turns the outcome into a clear flag: 1 = no-show, 0 = attended. it accepts 1/0, yes/no or true/false from the source, and anything else becomes NULL (counted in part 5).
-- >> 5. adds lead_time_days, then leaves out rows that cannot be right: age below 0 or missing, an appointment dated before it was booked (negative lead time), or no patient id.
-- >> a missing patient id would make the patient-history view in part 4 treat those rows as one single patient.
-- >> the original table is never changed. rerunning this rebuilds the clean copy from the backup.
DROP TABLE IF EXISTS dbo.medical_appointment_clean;
GO
WITH parsed AS (
    SELECT PatientId, AppointmentID, Gender,
           TRY_CONVERT(DATETIME2(0), REPLACE(REPLACE(CAST(ScheduledDay AS NVARCHAR(50)), N'T', N' '), N'Z', N'')) AS ScheduledDay,
           TRY_CONVERT(DATE, REPLACE(REPLACE(CAST(AppointmentDay AS NVARCHAR(50)), N'T', N' '), N'Z', N'')) AS AppointmentDay,
           TRY_CONVERT(INT, Age) AS Age,
           Neighbourhood,
           TRY_CONVERT(INT, Scholarship) AS Scholarship,
           TRY_CONVERT(INT, Hipertension) AS hypertension,
           TRY_CONVERT(INT, Diabetes) AS Diabetes,
           TRY_CONVERT(INT, Alcoholism) AS Alcoholism,
           TRY_CONVERT(INT, Handcap) AS disability_count,
           TRY_CONVERT(INT, SMS_received) AS SMS_received,
           CASE WHEN LOWER(LTRIM(RTRIM(CAST([No_show] AS NVARCHAR(50))))) IN (N'1', N'yes', N'true') THEN CONVERT(TINYINT, 1)
                WHEN LOWER(LTRIM(RTRIM(CAST([No_show] AS NVARCHAR(50))))) IN (N'0', N'no', N'false') THEN CONVERT(TINYINT, 0)
                ELSE NULL END AS no_show
    FROM dbo.medical_appointment_BACKUP),
with_lead AS (
    SELECT *, DATEDIFF(DAY, CAST(ScheduledDay AS DATE), AppointmentDay) AS lead_time_days
    FROM parsed)
SELECT PatientId, AppointmentID, Gender, ScheduledDay, AppointmentDay, Age, Neighbourhood,
       Scholarship, hypertension, Diabetes, Alcoholism, disability_count, SMS_received,
       no_show, lead_time_days
INTO dbo.medical_appointment_clean
FROM with_lead
WHERE Age >= 0 AND lead_time_days >= 0 AND PatientId IS NOT NULL;
GO

---CHECK THE CLEAN COPY
-- >> what it does: shows how many rows were left out and the final ranges. rows left out = backup rows minus clean rows.
-- >> a row with an unreadable date or age also drops out here, so compare with the counts in 1.3 and 1.5.
---RESULT: BACKUP_ROWS 110527, CLEAN_ROWS 110516, ROWS_LEFT_OUT 11, MIN_AGE 0, MAX_AGE 115, MIN_LEAD 0, MAX_LEAD 179.
-- >> the 11 left out match the audit: 5 appointments before booking, 5 with no patient id and 1 with no age.
SELECT (SELECT COUNT(*) FROM dbo.medical_appointment_BACKUP) AS backup_rows,
       (SELECT COUNT(*) FROM dbo.medical_appointment_clean) AS clean_rows,
       (SELECT COUNT(*) FROM dbo.medical_appointment_BACKUP) - (SELECT COUNT(*) FROM dbo.medical_appointment_clean) AS rows_left_out,
       (SELECT MIN(Age) FROM dbo.medical_appointment_clean) AS min_age,
       (SELECT MAX(Age) FROM dbo.medical_appointment_clean) AS max_age,
       (SELECT MIN(lead_time_days) FROM dbo.medical_appointment_clean) AS min_lead,
       (SELECT MAX(lead_time_days) FROM dbo.medical_appointment_clean) AS max_lead;
GO

/* ===================== PART 3: EXPLORATORY DATA ANALYSIS (EDA) ===================== */

---EDA ANSWERS ONE BROAD QUESTION: WHICH APPOINTMENTS ARE MOST LIKELY TO BE MISSED?
---SECTIONS: 3A DATA PROFILE, 3B OVERALL RATE, 3C DEMOGRAPHICS, 3D MEDICAL AND SOCIAL FACTORS, 3E BOOKING AND OPERATIONS.
-- >> eda here means looking at the clean data one factor at a time, to see where the no-show rate is higher or lower than the overall rate (the baseline from question 2).
-- >> it shows links, not causes. the factors also overlap (for example older patients may book further ahead), so the effect of any one factor on its own is not known.
-- >> every rate below = no-shows (no_show = 1) divided by appointments with a clear outcome.

---3A DATA PROFILE

--- QUESTION 1: WHAT DOES THE CLEAN DATA LOOK LIKE?
-- >> what it does: one row of basic facts about the clean data: how many appointments and patients, the age range and average, the booking lead time, how many are booked the same day, and the date range covered.
---RESULT: APPOINTMENTS 110516, PATIENTS 62293, AVG_AGE 37.1, MIN_AGE 0, MAX_AGE 115, AVG_LEAD_DAYS 10.2, MAX_LEAD_DAYS 179, PCT_BOOKED_SAME_DAY 34.9, FIRST_APPOINTMENT 2016-04-29, LAST_APPOINTMENT 2016-06-08.
SELECT COUNT(*) AS appointments,
COUNT(DISTINCT PatientId) AS patients,
CAST(AVG(1.0 * Age) AS DECIMAL(5,1)) AS avg_age,
MIN(Age) AS min_age,
MAX(Age) AS max_age,
CAST(AVG(1.0 * lead_time_days) AS DECIMAL(6,1)) AS avg_lead_days,
MAX(lead_time_days) AS max_lead_days,
CAST(100.0 * SUM(CASE WHEN lead_time_days = 0 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS DECIMAL(5,1)) AS pct_booked_same_day,
MIN(AppointmentDay) AS first_appointment,
MAX(AppointmentDay) AS last_appointment
FROM dbo.medical_appointment_clean;
GO

---3B OVERALL RATE

--- QUESTION 2: WHAT IS OUR OVERALL NO-SHOW RATE?
-- >> what it does: shows the split between no-shows (1) and attended (0), and the % of all appointments each represents. this is the baseline for every comparison below.
---RESULT: NO-SHOW (1) 22,314 (20.19%), ATTENDED (0) 88,202 (79.81%).
SELECT no_show,
CASE WHEN no_show = 1 THEN N'no-show' WHEN no_show = 0 THEN N'attended' ELSE N'unknown / invalid' END AS outcome,
COUNT(*) AS total_appointments,
CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(6,2)) AS pct_of_clean_rows
FROM dbo.medical_appointment_clean
GROUP BY no_show
ORDER BY no_show;
GO

---3C DEMOGRAPHICS

--- QUESTION 3: DO CERTAIN AGE GROUPS NO-SHOW MORE THAN OTHERS?
-- >> what it does: puts patients into five age groups, then compares the no-show rate across them, youngest group first.
---RESULT: CHILD 20.47% (21,034), TEEN 25.96% (9,373), YOUNG ADULT 23.13% (28,866), ADULT 18.81% (30,071), SENIOR 15.31% (21,172).
-- >> teens have the highest rate and seniors the lowest, about 10 points apart.
SELECT CASE
WHEN Age BETWEEN 0 AND 12 THEN 'Child'
WHEN Age BETWEEN 13 AND 19 THEN 'Teen'
WHEN Age BETWEEN 20 AND 39 THEN 'Young Adult'
WHEN Age BETWEEN 40 AND 59 THEN 'Adult'
ELSE 'Senior' END AS age_group,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean
GROUP BY CASE
WHEN Age BETWEEN 0 AND 12 THEN 'Child'
WHEN Age BETWEEN 13 AND 19 THEN 'Teen'
WHEN Age BETWEEN 20 AND 39 THEN 'Young Adult'
WHEN Age BETWEEN 40 AND 59 THEN 'Adult'
ELSE 'Senior' END
ORDER BY MIN(Age);
GO

--- QUESTION 4: DO GENDER AND AGE TOGETHER MATTER?
-- >> what it does: the same age groups as question 3, split by gender, so a gender difference or an age difference that only shows in one group becomes visible.
---RESULT FEMALE: CHILD 20.45%, TEEN 25.43%, YOUNG ADULT 23.21%, ADULT 19.02%, SENIOR 15.67%.
---RESULT MALE: CHILD 20.49%, TEEN 26.93%, YOUNG ADULT 22.95%, ADULT 18.35%, SENIOR 14.55%.
-- >> the age pattern is the same for both genders. the largest gap between them is 1.5 points (teens), so gender adds little.
SELECT Gender,
CASE
WHEN Age BETWEEN 0 AND 12 THEN 'Child'
WHEN Age BETWEEN 13 AND 19 THEN 'Teen'
WHEN Age BETWEEN 20 AND 39 THEN 'Young Adult'
WHEN Age BETWEEN 40 AND 59 THEN 'Adult'
ELSE 'Senior' END AS age_group,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean
GROUP BY Gender,
CASE
WHEN Age BETWEEN 0 AND 12 THEN 'Child'
WHEN Age BETWEEN 13 AND 19 THEN 'Teen'
WHEN Age BETWEEN 20 AND 39 THEN 'Young Adult'
WHEN Age BETWEEN 40 AND 59 THEN 'Adult'
ELSE 'Senior' END
ORDER BY Gender, MIN(Age);
GO

--- QUESTION 5: WHICH NEIGHBOURHOODS HAVE THE HIGHEST NO-SHOW RISK?
-- >> what it does: ranks neighbourhoods by no-show rate, worst first. HAVING leaves out neighbourhoods with fewer than 100 appointments, so a handful of cases cannot create a misleadingly extreme rate.
-- >> only group results are shown, never individual patients.
---RESULT: SANTOS DUMONT 28.92% (1,276), SANTA CECILIA 27.46% (448), SANTA CLARA 26.48% (506), ITARARE 26.27% (3,514), JESUS DE NAZARETH 24.40% (2,853). THE 15TH, DO MOSCOSO, IS 22.28% (413).
-- >> even the highest neighbourhood is only about 9 points above the 20.19% baseline. HORTO (175 appointments) is the smallest group in the top 15, so treat its 24.00% with caution. neighbourhood rates also mix in age and lead time.
SELECT TOP (15) Neighbourhood,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct,
RANK() OVER (ORDER BY 100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) DESC) AS risk_rank
FROM dbo.medical_appointment_clean
GROUP BY Neighbourhood
HAVING SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END) >= 100
ORDER BY no_show_rate_pct DESC;
GO

---3D MEDICAL AND SOCIAL FACTORS

--- QUESTION 6: DO PATIENT BACKGROUND AND HEALTH CONDITIONS GO WITH A DIFFERENT NO-SHOW RATE?
-- >> what it does: one table with the no-show rate for each group of gender, scholarship (welfare support), hypertension, diabetes, alcoholism and disability level.
-- >> clinical view: chronic conditions and social support can affect whether patients keep their appointments.
---RESULT: GENDER F 20.31% (71,833), M 19.96% (38,683). SCHOLARSHIP NO 19.80% (99,655), YES 23.74% (10,861). HYPERTENSION NO 20.90% (88,715), YES 17.30% (21,801).
---RESULT: DIABETES NO 20.36% (102,574), YES 18.01% (7,942). ALCOHOLISM NO 20.19% (107,156), YES 20.15% (3,360). DISABILITY LEVEL 0: 20.23% (108,277), 1: 17.84% (2,040), NO VALUE: 20.60% (199).
-- >> the 199 rows with no disability value probably held the values 2, 3 and 4, which the csv import turned into NULL. check the Handcap result in query 1.6. until then, do not report a disability finding beyond level 0 and 1.
-- >> hypertension and diabetes have lower rates, but older patients also have lower rates (question 3) and more of these conditions, so this does not show the conditions protect against no-shows.
-- >> scholarship (welfare support) is the one factor here with a higher rate (23.74% against 19.80%). gender and alcoholism show no difference.
SELECT N'gender' AS factor, CAST(Gender AS NVARCHAR(50)) AS grp, COUNT(*) AS total_appointments,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean GROUP BY Gender
UNION ALL
SELECT N'scholarship', CAST(Scholarship AS NVARCHAR(50)), COUNT(*),
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2))
FROM dbo.medical_appointment_clean GROUP BY Scholarship
UNION ALL
SELECT N'hypertension', CAST(hypertension AS NVARCHAR(50)), COUNT(*),
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2))
FROM dbo.medical_appointment_clean GROUP BY hypertension
UNION ALL
SELECT N'diabetes', CAST(Diabetes AS NVARCHAR(50)), COUNT(*),
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2))
FROM dbo.medical_appointment_clean GROUP BY Diabetes
UNION ALL
SELECT N'alcoholism', CAST(Alcoholism AS NVARCHAR(50)), COUNT(*),
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2))
FROM dbo.medical_appointment_clean GROUP BY Alcoholism
UNION ALL
SELECT N'disability level', CAST(disability_count AS NVARCHAR(50)), COUNT(*),
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2))
FROM dbo.medical_appointment_clean GROUP BY disability_count
ORDER BY factor, grp;
GO

---3E BOOKING AND OPERATIONS

--- QUESTION 7: DOES LEAD TIME (DAYS BETWEEN BOOKING AND APPOINTMENT) MATTER?
-- >> what it does: puts appointments into Same Day / 1-3 / 4-7 / 8+ day groups and compares the no-show rate across them, shortest wait first.
---RESULT: SAME DAY 4.65% (38,560), 1-3 DAYS 22.89% (14,673), WITHIN A WEEK 25.20% (17,509), 8+ DAYS 32.06% (39,774).
-- >> the rate rises at every step. same-day against 8+ days is about 7 times apart, the biggest gap of any factor in this analysis.
SELECT CASE
WHEN lead_time_days = 0 THEN 'Same Day'
WHEN lead_time_days BETWEEN 1 AND 3 THEN 'Short (1-3 Days)'
WHEN lead_time_days BETWEEN 4 AND 7 THEN 'Within a week'
ELSE 'Long Lead (8+ days)' END AS lead_time_bucket,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean
GROUP BY CASE
WHEN lead_time_days = 0 THEN 'Same Day'
WHEN lead_time_days BETWEEN 1 AND 3 THEN 'Short (1-3 Days)'
WHEN lead_time_days BETWEEN 4 AND 7 THEN 'Within a week'
ELSE 'Long Lead (8+ days)' END
ORDER BY MIN(lead_time_days);
GO

--- QUESTION 8: DOES THE DAY OF THE WEEK MATTER?
-- >> what it does: groups appointments by weekday name, counts them and calculates the no-show rate for each day, worst day first. weekday names follow the sql server language setting.
-- >> look at the totals too: the first run showed only 39 appointments on a Saturday and none on a Sunday, so a Saturday rate is unreliable.
---RESULT: FRIDAY 21.23% (19,017), MONDAY 20.65% (22,712), TUESDAY 20.09% (25,638), WEDNESDAY 19.69% (25,864), THURSDAY 19.35% (17,246), SATURDAY 23.08% (ONLY 39 APPOINTMENTS).
-- >> the weekdays are within 2 points of each other, so the day of the week matters little. do not rank Saturday.
SELECT DATENAME(WEEKDAY, AppointmentDay) AS appointment_day,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean
GROUP BY DATENAME(WEEKDAY, AppointmentDay)
ORDER BY no_show_rate_pct DESC;
GO

--- QUESTION 9: DOES RECEIVING AN SMS REMINDER REDUCE NO-SHOWS?
-- >> what it does: compares the no-show rate of patients who got a reminder with those who did not. this is descriptive, not causal.
-- >> careful: this simple comparison can mislead. reminders may only be sent for appointments booked far ahead, and those already have a higher no-show rate. question 10 checks this.
---RESULT: NO SMS 16.70% (75,035), RECEIVED SMS 27.58% (35,481).
-- >> this looks as if reminders go with MORE no-shows. question 10 shows why that is misleading.
SELECT CASE WHEN SMS_received = 1 THEN 'Received SMS' ELSE 'No SMS' END AS sms_status,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean
GROUP BY CASE WHEN SMS_received = 1 THEN 'Received SMS' ELSE 'No SMS' END;
GO

--- QUESTION 10: DOES THE SMS RESULT HOLD WITHIN THE SAME LEAD TIME?
-- >> what it does: repeats question 9 inside each lead-time group, so reminders are only compared with appointments booked the same distance ahead. still descriptive, not causal.
-- >> the first run's counts show why this matters: nobody booked the same day got an SMS (0 of 38,560), 906 of 14,673 booked 1-3 days ahead did, 10,641 of 17,509 booked 4-7 days ahead did, and 23,934 of 39,774 booked 8+ days ahead did.
---RESULT: SAME DAY: NO SMS 4.65% (38,560, NOBODY HAD AN SMS). 1-3 DAYS: NO SMS 23.00% (13,767), SMS 21.30% (906).
---RESULT: WITHIN A WEEK: NO SMS 27.11% (6,868), SMS 23.97% (10,641). 8+ DAYS: NO SMS 36.05% (15,840), SMS 29.41% (23,934).
-- >> inside each lead-time group, patients with an SMS no-show less (1.7, 3.1 and 6.6 points), the opposite of question 9. the reason is that reminders went mostly to appointments booked far ahead, which no-show more.
-- >> still descriptive: reminders may have gone to different kinds of patients. the 1-3 day SMS group has only 906 appointments, so that gap is small and uncertain.
SELECT CASE
WHEN lead_time_days = 0 THEN 'Same Day'
WHEN lead_time_days BETWEEN 1 AND 3 THEN 'Short (1-3 Days)'
WHEN lead_time_days BETWEEN 4 AND 7 THEN 'Within a week'
ELSE 'Long Lead (8+ days)' END AS lead_time_bucket,
CASE WHEN SMS_received = 1 THEN 'Received SMS' ELSE 'No SMS' END AS sms_status,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.medical_appointment_clean
GROUP BY CASE
WHEN lead_time_days = 0 THEN 'Same Day'
WHEN lead_time_days BETWEEN 1 AND 3 THEN 'Short (1-3 Days)'
WHEN lead_time_days BETWEEN 4 AND 7 THEN 'Within a week'
ELSE 'Long Lead (8+ days)' END,
CASE WHEN SMS_received = 1 THEN 'Received SMS' ELSE 'No SMS' END
ORDER BY MIN(lead_time_days), sms_status;
GO

/* ===================== PART 4: PATIENT HISTORY AND RISK VIEW ===================== */

---PATIENT HISTORY RISK VIEW
-- >> what it does: for each appointment, looks back at that same patient's earlier appointments only (ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING leaves out the current row) and counts how many there were and how many were no-shows.
-- >> the outer SELECT turns that into a no-show rate and a risk_tier:
-- >>   New Patient - Monitor: no earlier appointment yet
-- >>   High Risk: earlier no-show rate of 50% or more, OR a lead time of 8+ days
-- >>   Medium Risk: earlier no-show rate of 20% or more, OR a lead time of 4-7 days
-- >>   Low Risk: everyone else
-- >> caution: patient ids in the source csv can appear in scientific notation, so some digits may have been lost and two patients could share one id. treat the patient-history results as indicative.
-- >> AppointmentID is a tie-breaker for appointments on the same day, but it may not be the true order within the day.
-- >> no_show is in the output so the tiers can be checked against what really happened. NULLIF prevents a divide-by-zero.
-- >> design note: in the first run 62,293 appointments (56.4%) were "New Patient - Monitor", because the data covers only about six weeks. those appointments get no risk score, even when booked far ahead.
CREATE OR ALTER VIEW dbo.v_appointment_risk AS
WITH patient_history AS (
    SELECT PatientId, AppointmentID, AppointmentDay, Neighbourhood, lead_time_days, no_show,
           COUNT(*) OVER (PARTITION BY PatientId ORDER BY AppointmentDay, AppointmentID
                          ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS prior_appointments,
           SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) OVER (PARTITION BY PatientId ORDER BY AppointmentDay, AppointmentID
                          ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS prior_no_shows
    FROM dbo.medical_appointment_clean)
SELECT PatientId, AppointmentID, AppointmentDay, Neighbourhood, lead_time_days, no_show,
       prior_appointments, prior_no_shows,
       CAST(prior_no_shows * 1.0 / NULLIF(prior_appointments, 0) AS DECIMAL(6,2)) AS prior_no_show_rate,
       CASE
         WHEN prior_appointments = 0 THEN 'New Patient - Monitor'
         WHEN (prior_no_shows * 1.0 / NULLIF(prior_appointments, 0)) >= 0.5 OR lead_time_days >= 8 THEN 'High Risk'
         WHEN (prior_no_shows * 1.0 / NULLIF(prior_appointments, 0)) >= 0.2 OR lead_time_days BETWEEN 4 AND 7 THEN 'Medium Risk'
         ELSE 'Low Risk'
       END AS risk_tier
FROM patient_history;
GO

-- >> what it does: previews 20 rows of the view to check it works.
SELECT TOP (20) * FROM dbo.v_appointment_risk ORDER BY PatientId, AppointmentDay, AppointmentID;
GO

--- QUESTION 11: DOES A PATIENT'S EARLIER NO-SHOW HISTORY GO WITH A HIGHER NO-SHOW RATE?
-- >> what it does: groups appointments by what the same patient did before, then gives count and no-show rate per group.
---RESULT: NO EARLIER APPOINTMENT 19.53% (62,293), EARLIER APPOINTMENTS BUT NO EARLIER NO-SHOW 17.04% (32,253), 1 EARLIER NO-SHOW 27.09% (11,898), 2 OR MORE EARLIER NO-SHOWS 35.12% (4,072).
-- >> the rate rises with earlier no-shows: patients with 2 or more earlier no-shows no-show about twice as often as patients with none.
SELECT CASE
WHEN prior_appointments = 0 THEN 'No earlier appointment'
WHEN prior_no_shows = 0 THEN 'Earlier appointments, no earlier no-show'
WHEN prior_no_shows = 1 THEN '1 earlier no-show'
ELSE '2 or more earlier no-shows' END AS patient_history,
COUNT(*) AS total_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.v_appointment_risk
GROUP BY CASE
WHEN prior_appointments = 0 THEN 'No earlier appointment'
WHEN prior_no_shows = 0 THEN 'Earlier appointments, no earlier no-show'
WHEN prior_no_shows = 1 THEN '1 earlier no-show'
ELSE '2 or more earlier no-shows' END
ORDER BY MIN(CASE WHEN prior_appointments = 0 THEN 0 WHEN prior_no_shows = 0 THEN 1 WHEN prior_no_shows = 1 THEN 2 ELSE 3 END);
GO

--- RISK TIER CHECK
-- >> what it does: for each tier, gives the number of appointments, its share of all appointments and the no-show rate that really happened.
-- >> a useful tier system should show a higher rate for High Risk than for Medium and Low. this is a sense-check on the same data, not an independent test: the thresholds are my own choices.
---RESULT: HIGH RISK 30.82% (22,174, 20.1% OF APPOINTMENTS), MEDIUM RISK 21.22% (8,827, 8.0%), NEW PATIENT - MONITOR 19.53% (62,293, 56.4%), LOW RISK 8.37% (17,222, 15.6%).
-- >> the tiers separate well: high risk is about 3.7 times the low risk rate.
-- >> but high risk is partly just the lead-time finding again (question 7), because 8+ days sets a high tier on its own. and 56.4% of appointments are unscored, at 19.53%, close to the 20.19% baseline.
-- >> this is a sense-check on the same data used to build the rule, not an independent test.
SELECT risk_tier,
COUNT(*) AS total_appointments,
CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(5,1)) AS pct_of_appointments,
SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) AS no_shows,
CAST(100.0 * SUM(CASE WHEN no_show = 1 THEN 1 ELSE 0 END) / NULLIF(SUM(CASE WHEN no_show IN (0,1) THEN 1 ELSE 0 END), 0) AS DECIMAL(6,2)) AS no_show_rate_pct
FROM dbo.v_appointment_risk
GROUP BY risk_tier
ORDER BY no_show_rate_pct DESC;
GO

--- TOP 50 HIGH RISK APPOINTMENTS
-- >> what it does: lists 50 high-risk appointments in date order, as an example of a follow-up list. it is not a clinical decision or a rule to deny care.
SELECT TOP (50) *
FROM dbo.v_appointment_risk
WHERE risk_tier = 'High Risk'
ORDER BY AppointmentDay, AppointmentID;
GO

/* ===================== PART 5: DATA-QUALITY VALIDATION ===================== */

-- >> what it does: row count at every stage, to prove nothing was lost by accident. the clean count is lower than the backup only by the documented exclusions.
---RESULT: RAW 110527, BACKUP 110527, CLEAN 110516, RISK VIEW 110516.
SELECT N'raw' AS stage, COUNT(*) AS rows_count FROM dbo.[KaggleV2-May-2016]
UNION ALL SELECT N'backup', COUNT(*) FROM dbo.medical_appointment_BACKUP
UNION ALL SELECT N'clean', COUNT(*) FROM dbo.medical_appointment_clean
UNION ALL SELECT N'risk view', COUNT(*) FROM dbo.v_appointment_risk;
GO

-- >> what it does: checks that every appointment has a clear outcome (1 or 0). expected: 0. a higher number means the source outcome values need inspecting.
---RESULT: 0
SELECT COUNT(*) AS rows_without_clear_outcome
FROM dbo.medical_appointment_clean
WHERE no_show IS NULL OR no_show NOT IN (0, 1);
GO

/* ===================== PART 6: SYNTHETIC CLINIC SCENARIO (AI-GENERATED, NOT REAL) ===================== */

---IMPORTANT NOTICE: ALL RECORDS IN dbo.Synthetic_* ARE GENERATED WITH MANAS AI. THEY ARE NOT ACTUAL CLINIC EVENTS
---AND MUST NOT BE PRESENTED AS REAL RESULTS OR CAUSAL EVIDENCE.
---IMPORT THE MATCHING WORKBOOK TABS AS SQL SERVER TABLES WITH THESE EXACT NAMES:
---  dbo.Synthetic_Appointments
---  dbo.Synthetic_Reminders
---  dbo.Synthetic_Status_History
---  dbo.Synthetic_Followups
---JOIN ON AppointmentID. DO NOT JOIN ON PatientId: VALUES IN THE SUPPLIED SOURCE TEXT APPEAR IN SCIENTIFIC NOTATION
---AND MAY ALREADY HAVE LOST PRECISION. Synthetic_Final_Status IS GENERATED INDEPENDENTLY OF THE SOURCE No-show FIELD;
---NEVER TREAT IT AS THE OBSERVED OUTCOME.
-- >> why this part is separate: parts 1 to 5 analyze the real kaggle appointments. these tables are simulated, so their rates describe the simulation only.
-- >> do not compare a result in this part with a result from parts 1 to 5, and do not put them in one table or chart in the case study.
-- >> in the case study, write "simulated" beside every number from this part.

---SYNTHETIC CHECK: DO THE FOUR TABLES LINE UP?
-- >> what it does: counts the rows in each synthetic table, then counts reminder, status and follow-up rows whose AppointmentID is not in Synthetic_Appointments. the last three numbers must be 0.
---RESULT: APPOINTMENTS 110527, REMINDERS 109413, STATUS_HISTORY 221054, FOLLOWUPS 19093, ORPHAN_REMINDERS 0, ORPHAN_STATUS_ROWS 0, ORPHAN_FOLLOWUPS 0.
SELECT (SELECT COUNT(*) FROM dbo.Synthetic_Appointments) AS appointments,
       (SELECT COUNT(*) FROM dbo.Synthetic_Reminders) AS reminders,
       (SELECT COUNT(*) FROM dbo.Synthetic_Status_History) AS status_history,
       (SELECT COUNT(*) FROM dbo.Synthetic_Followups) AS followups,
       (SELECT COUNT(*) FROM dbo.Synthetic_Reminders r WHERE NOT EXISTS (SELECT 1 FROM dbo.Synthetic_Appointments a WHERE a.AppointmentID = r.AppointmentID)) AS orphan_reminders,
       (SELECT COUNT(*) FROM dbo.Synthetic_Status_History h WHERE NOT EXISTS (SELECT 1 FROM dbo.Synthetic_Appointments a WHERE a.AppointmentID = h.AppointmentID)) AS orphan_status_rows,
       (SELECT COUNT(*) FROM dbo.Synthetic_Followups f WHERE NOT EXISTS (SELECT 1 FROM dbo.Synthetic_Appointments a WHERE a.AppointmentID = f.AppointmentID)) AS orphan_followups;
GO

--- SYNTHETIC QUESTION S1: WHAT SHARE OF APPOINTMENTS ENDED IN EACH OUTCOME?
-- >> what it does: counts the simulated appointments by final status and gives each as a % of all.
---SIMULATED RESULT: ATTENDED 79,890 (72.28%), NO-SHOW 18,760 (16.97%), RESCHEDULED 7,003 (6.34%), CANCELLED 4,874 (4.41%). TOTAL 110,527.
-- >> the total, 110,527, is one simulated appointment for every row of the original kaggle file. it should equal the raw row count in 1.2.
-- >> do not compare the simulated no-show rate with the real no-show rate from question 1. they are generated separately.
SELECT Synthetic_Final_Status AS simulated_status,
       COUNT(*) AS appointments,
       CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(6,2)) AS pct_of_appointments
FROM dbo.Synthetic_Appointments
GROUP BY Synthetic_Final_Status
ORDER BY appointments DESC;
GO

--- SYNTHETIC QUESTION S2: WHICH CLINICS HAVE THE HIGHEST NO-SHOW RATE?
-- >> what it does: for each simulated clinic, counts appointments and simulated no-shows and gives the rate, highest first.
---SIMULATED RESULT: WEST 17.17% (27,452), EAST 17.01% (27,900), CENTRAL 16.93% (27,908), NORTH 16.79% (27,267).
-- >> the four clinics are within 0.4 percentage points of each other, so no clinic really stands out. do not write that one clinic is the worst.
SELECT Synthetic_Clinic AS clinic,
       COUNT(*) AS appointments,
       SUM(CASE WHEN Synthetic_Final_Status = 'No-show' THEN 1 ELSE 0 END) AS simulated_no_shows,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Final_Status = 'No-show' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS simulated_no_show_pct
FROM dbo.Synthetic_Appointments
GROUP BY Synthetic_Clinic
ORDER BY simulated_no_show_pct DESC;
GO

--- SYNTHETIC QUESTION S3: DOES THE CANCELLATION RATE VARY WITH BOOKING LEAD TIME?
-- >> what it does: puts simulated appointments into lead-time groups, then gives the simulated cancellation rate for each, shortest wait first.
---SIMULATED RESULT: SAME DAY 3.55% (38,568), 1-3 DAYS 3.28% (14,675), 4-7 DAYS 3.68% (17,510), 8+ DAYS 5.97% (39,774).
WITH lead_groups AS (
    SELECT CASE WHEN Synthetic_Lead_Days = 0 THEN 'Same day'
                WHEN Synthetic_Lead_Days BETWEEN 1 AND 3 THEN '1-3 days'
                WHEN Synthetic_Lead_Days BETWEEN 4 AND 7 THEN '4-7 days'
                ELSE '8+ days' END AS lead_time_bucket,
           Synthetic_Lead_Days,
           Synthetic_Final_Status
    FROM dbo.Synthetic_Appointments
)
SELECT lead_time_bucket,
       COUNT(*) AS appointments,
       SUM(CASE WHEN Synthetic_Final_Status = 'Cancelled' THEN 1 ELSE 0 END) AS simulated_cancellations,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Final_Status = 'Cancelled' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS simulated_cancellation_pct
FROM lead_groups
GROUP BY lead_time_bucket
ORDER BY MIN(Synthetic_Lead_Days);
GO

--- SYNTHETIC QUESTION S4: WHICH PROVIDERS HAVE THE HIGHEST NO-SHOW RATES?
-- >> what it does: same as S2 for each provider and clinic. HAVING COUNT(*) >= 500 leaves out providers with few appointments, so a small number of cases cannot give an extreme rate.
SELECT Synthetic_Provider AS provider,
       Synthetic_Clinic AS clinic,
       COUNT(*) AS appointments,
       SUM(CASE WHEN Synthetic_Final_Status = 'No-show' THEN 1 ELSE 0 END) AS simulated_no_shows,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Final_Status = 'No-show' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS simulated_no_show_pct
FROM dbo.Synthetic_Appointments
GROUP BY Synthetic_Provider, Synthetic_Clinic
HAVING COUNT(*) >= 500
ORDER BY simulated_no_show_pct DESC;
GO

--- SYNTHETIC QUESTION S5: HOW OFTEN WERE REMINDERS DELIVERED AND CONFIRMED, BY CHANNEL?
-- >> what it does: for each reminder channel, counts reminder events, how many were delivered and confirmed, and the percentages.
---SIMULATED RESULT: SMS 74,445 REMINDERS, 93.06% DELIVERED, 52.46% CONFIRMED. EMAIL 15,261, 88.00%, 49.11%. PHONE 19,707, 86.32%, 48.52%.
-- >> the confirmation % is out of all reminders sent, not out of delivered ones.
SELECT Synthetic_Channel AS channel,
       COUNT(*) AS reminder_events,
       SUM(CASE WHEN Synthetic_Delivery_Status = 'Delivered' THEN 1 ELSE 0 END) AS delivered,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Delivery_Status = 'Delivered' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS delivery_pct,
       SUM(CASE WHEN Synthetic_Confirmation_Response = 'Confirmed' THEN 1 ELSE 0 END) AS confirmations,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Confirmation_Response = 'Confirmed' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS confirmation_pct_per_reminder
FROM dbo.Synthetic_Reminders
GROUP BY Synthetic_Channel
ORDER BY delivery_pct DESC;
GO

--- SYNTHETIC QUESTION S6: ARE CONFIRMATIONS ASSOCIATED WITH OUTCOMES?
---DESCRIPTIVE ASSOCIATION ONLY. THIS SYNTHETIC SCENARIO CANNOT ESTABLISH CAUSE AND EFFECT.
-- >> what it does: gives each appointment one confirmation group (Confirmed, Declined or No response, from all its reminders), then shows how the groups spread inside each simulated final status.
WITH reminder_summary AS (
    SELECT AppointmentID,
           CASE WHEN MAX(CASE WHEN Synthetic_Confirmation_Response = 'Confirmed' THEN 1 ELSE 0 END) = 1 THEN 'Confirmed'
                WHEN MAX(CASE WHEN Synthetic_Confirmation_Response = 'Declined' THEN 1 ELSE 0 END) = 1 THEN 'Declined'
                ELSE 'No response' END AS confirmation_group
    FROM dbo.Synthetic_Reminders
    GROUP BY AppointmentID
)
SELECT a.Synthetic_Final_Status AS simulated_status,
       COALESCE(r.confirmation_group, 'No reminder') AS confirmation_group,
       COUNT(*) AS appointments,
       CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (PARTITION BY a.Synthetic_Final_Status), 0)
            AS DECIMAL(6,2)) AS pct_within_status
FROM dbo.Synthetic_Appointments AS a
LEFT JOIN reminder_summary AS r ON r.AppointmentID = a.AppointmentID
GROUP BY a.Synthetic_Final_Status, COALESCE(r.confirmation_group, 'No reminder')
ORDER BY a.Synthetic_Final_Status, appointments DESC;
GO

--- SYNTHETIC QUESTION S7: WHICH REMINDER TIMING WINDOW HAS THE HIGHEST CONFIRMATION RATE?
-- >> what it does: puts reminders into timing groups by hours before the appointment, then gives the confirmation rate for each, earliest group first.
---SIMULATED RESULT: UNDER 6 HOURS 51.30%, 6-23 HOURS 51.76%, 24-47 HOURS 51.00%, 48+ HOURS 51.04% (109,413 REMINDERS IN TOTAL).
-- >> all four windows are about 51%, so timing makes no visible difference in this simulation.
SELECT CASE WHEN Synthetic_Hours_Before_Appointment < 6 THEN 'Under 6 hours'
            WHEN Synthetic_Hours_Before_Appointment < 24 THEN '6-23 hours'
            WHEN Synthetic_Hours_Before_Appointment < 48 THEN '24-47 hours'
            ELSE '48+ hours' END AS reminder_timing,
       COUNT(*) AS reminder_events,
       SUM(CASE WHEN Synthetic_Confirmation_Response = 'Confirmed' THEN 1 ELSE 0 END) AS confirmations,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Confirmation_Response = 'Confirmed' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS confirmation_pct
FROM dbo.Synthetic_Reminders
GROUP BY CASE WHEN Synthetic_Hours_Before_Appointment < 6 THEN 'Under 6 hours'
              WHEN Synthetic_Hours_Before_Appointment < 24 THEN '6-23 hours'
              WHEN Synthetic_Hours_Before_Appointment < 48 THEN '24-47 hours'
              ELSE '48+ hours' END
ORDER BY MIN(Synthetic_Hours_Before_Appointment);
GO

--- SYNTHETIC QUESTION S8: WHAT ARE THE MOST COMMON CANCELLATION AND RESCHEDULE REASONS?
-- >> what it does: lists the reasons for simulated cancellations and reschedules in one table, most common first within each type.
---SIMULATED RESULT: CANCELLED (4,874): UNABLE TO CONTACT 1,034, TRANSPORT ISSUE 994, OTHER 969, ILLNESS 952, PATIENT CONFLICT 925.
---SIMULATED RESULT: RESCHEDULED (7,003): PROVIDER UNAVAILABLE 1,436, PATIENT REQUEST 1,425, OTHER 1,413, TRANSPORT ISSUE 1,375, CLINIC CAPACITY 1,354.
-- >> the reasons are close in size, so their order is not meaningful.
SELECT 'Cancelled' AS event_type, Synthetic_Cancellation_Reason AS reason, COUNT(*) AS appointments
FROM dbo.Synthetic_Appointments
WHERE Synthetic_Final_Status = 'Cancelled'
GROUP BY Synthetic_Cancellation_Reason
UNION ALL
SELECT 'Rescheduled', Synthetic_Reschedule_Reason, COUNT(*)
FROM dbo.Synthetic_Appointments
WHERE Synthetic_Final_Status = 'Rescheduled'
GROUP BY Synthetic_Reschedule_Reason
ORDER BY event_type, appointments DESC;
GO

--- SYNTHETIC QUESTION S9: WHICH FOLLOW-UP ACTIONS MOST OFTEN RESULT IN REBOOKING?
-- >> what it does: for simulated no-shows and cancellations, counts each follow-up action and how often it ended in a rebooking.
---SIMULATED RESULT: SMS 43.39% (5,245 ATTEMPTS), PHONE CALL 42.85% (5,199), EMAIL 41.29% (5,267).
-- >> the gap between the best and worst action is about 2 percentage points, which is small.
SELECT Synthetic_Followup_Action AS followup_action,
       COUNT(*) AS followup_attempts,
       SUM(CASE WHEN Synthetic_Rebooked = 1 THEN 1 ELSE 0 END) AS simulated_rebookings,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Rebooked = 1 THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS simulated_rebooking_pct
FROM dbo.Synthetic_Followups AS f
JOIN dbo.Synthetic_Appointments AS a ON a.AppointmentID = f.AppointmentID
WHERE a.Synthetic_Final_Status IN ('No-show', 'Cancelled')
GROUP BY Synthetic_Followup_Action
ORDER BY simulated_rebooking_pct DESC;
GO

--- SYNTHETIC QUESTION S10: HOW LONG BEFORE THE SYNTHETIC APPOINTMENT WERE CANCELLATIONS RECORDED?
-- >> what it does: for each clinic, measures the notice between the cancellation event and the appointment start, in hours (average and shortest).
---SIMULATED RESULT: AVERAGE NOTICE WEST 165.19 HOURS (1,183 CANCELLATIONS), EAST 161.60 (1,233), CENTRAL 159.19 (1,247), NORTH 157.79 (1,211). SHORTEST NOTICE ABOUT 0.08 TO 0.10 HOURS.
SELECT a.Synthetic_Clinic AS clinic,
       COUNT(*) AS simulated_cancellations,
       CAST(AVG(1.0 * DATEDIFF(MINUTE, h.Synthetic_Event_Timestamp, a.Synthetic_Start_Datetime) / 60.0)
            AS DECIMAL(8,2)) AS avg_hours_notice,
       MIN(DATEDIFF(MINUTE, h.Synthetic_Event_Timestamp, a.Synthetic_Start_Datetime) / 60.0) AS min_hours_notice
FROM dbo.Synthetic_Status_History AS h
JOIN dbo.Synthetic_Appointments AS a ON a.AppointmentID = h.AppointmentID
WHERE h.Synthetic_Status = 'Cancelled'
GROUP BY a.Synthetic_Clinic
ORDER BY avg_hours_notice DESC;
GO

--- SYNTHETIC QUESTION S11: DOES THE NO-SHOW RATE VARY BY WEEKDAY AND TIME SLOT?
-- >> what it does: groups simulated appointments by weekday and time slot, then gives the simulated no-show rate, highest first. look at the totals, small groups give unreliable rates.
SELECT DATENAME(WEEKDAY, Synthetic_Start_Datetime) AS weekday_name,
       Synthetic_Time_Slot AS time_slot,
       COUNT(*) AS appointments,
       SUM(CASE WHEN Synthetic_Final_Status = 'No-show' THEN 1 ELSE 0 END) AS simulated_no_shows,
       CAST(100.0 * SUM(CASE WHEN Synthetic_Final_Status = 'No-show' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0) AS DECIMAL(6,2)) AS simulated_no_show_pct
FROM dbo.Synthetic_Appointments
GROUP BY DATENAME(WEEKDAY, Synthetic_Start_Datetime), Synthetic_Time_Slot
ORDER BY simulated_no_show_pct DESC;
GO
