# Medical Appointment No-Shows: Who Misses Their Appointment?

**A healthcare data analytics case study built in SQL Server**

*By a registered nurse building a career in healthcare data analytics.*

---

## Contents

1. [Project summary](#project-summary)
2. [The question](#the-question)
3. [The data](#the-data)
4. [Tools and skills](#tools-and-skills)
5. [Data cleaning](#data-cleaning)
6. [Validation](#validation)
7. [Findings](#findings)
8. [Illustrative risk tiers](#illustrative-risk-tiers)
9. [Recommendations](#recommendations)
10. [Cautions and limits](#cautions-and-limits)
11. [Data privacy and responsible use](#data-privacy-and-responsible-use)
12. [The simulated scenario (Part 6)](#the-simulated-scenario-part-6)
13. [How to run this project](#how-to-run-this-project)
14. [Data source and attribution](#data-source-and-attribution)

---

## Project summary

About **1 in 5 appointments (20.19%)** in this dataset was missed. A missed appointment wastes a clinic slot and delays care for the patient who missed it and for the patients who could have used the slot. I used SQL to find out **which appointments are most likely to be missed**, so that reminders and outreach can be aimed where they matter.

| Headline number | Value |
|---|---|
| Appointments analyzed (after cleaning) | 110,516 |
| Missed appointments (no-shows) | 22,314 (**20.19%**) |
| Booked the same day | 4.65% missed |
| Booked 8 or more days ahead | 32.06% missed |
| Patients with 2 or more earlier no-shows | 35.12% missed |

**The main findings:**

1. **Booking lead time is the strongest factor.** The longer the wait between booking and the appointment, the more often it is missed: 4.65% for same-day bookings, rising to 32.06% for bookings made 8 or more days ahead.
2. **Earlier no-shows are a warning sign.** Patients with 2 or more earlier no-shows missed 35.12% of appointments, against 17.04% for patients with earlier appointments and no earlier no-show.
3. **Age matters.** Teens missed the most (25.96%) and seniors the least (15.31%).
4. **SMS reminders look harmful at first, but that is misleading.** Patients with an SMS missed more (27.58% against 16.70%), because reminders went mostly to appointments booked far ahead. Compared within the same lead time, patients with an SMS missed less.

> These are **links, not causes**. See [Cautions and limits](#cautions-and-limits).

The script also has a clearly labelled section (Part 6) that practices reminder and follow-up queries on **AI-generated simulated data**. Its results are marked *simulated* and are kept apart from the real findings.

---

## The question

> Which appointments are most likely to be missed, and what could a clinic do about it?

From a nursing point of view, a no-show is a gap in care. If a clinic can tell which appointments are at risk, a reminder call or an offer to reschedule can be targeted instead of sent to everyone.

## The data

- **Source:** the public Kaggle dataset "Medical Appointment No Shows" by Joni Hoppen. I did not create this dataset.
- **What it covers:** public hospital appointments in Vitória, Brazil, from 29 April to 8 June 2016 (about six weeks).
- **Size:** 110,527 appointments, reduced to **110,516** after cleaning. About 62,300 patients, and most appear only once.
- **What it holds:** patient age and gender, neighbourhood, booking date and appointment date, a welfare-programme flag (scholarship), recorded conditions (hypertension, diabetes, alcoholism, disability), whether an SMS reminder was sent, and whether the patient showed up.

## Tools and skills

| Tool | How I used it |
|---|---|
| **SQL Server (T-SQL)** | Cleaning, grouping, validation and analysis |
| **SQL Server Management Studio** | Writing and running the queries |
| **GitHub** | Sharing the script and this case study |

**SQL skills shown in the script:** backup and working copies, converting text to dates and numbers with `TRY_CONVERT`, `CASE` grouping, common table expressions (CTEs), window functions (`COUNT` and `SUM` over earlier rows only), a reusable view, `HAVING` filters for small groups, `NULLIF` to avoid dividing by zero, joins across tables, and row-count validation. Every query has a plain-English comment, and the main results are written beside it.

---

## Data cleaning

The rule: **the original data is never changed. All work happens on copies.**

| Step | What I did | Result |
|---|---|---|
| 1. Backup | Made an untouched copy of the raw table, then worked on a separate clean copy | 110,527 rows in both |
| 2. Check the outcome column | The no-show column is stored as 1 and 0 (22,319 ones and 88,208 zeros). 1 means the patient did not show up | 20.19%, matching the known rate for this file |
| 3. Dates | Dates were text like `2016-04-29T18:38:08Z`. I removed the `T` and `Z` and converted them to real dates | No unreadable dates |
| 4. Clean names | Fixed typos in the source column names (`Hipertension`, `Handcap`) | Clear column names |
| 5. Lead time | Added the number of days between booking and the appointment | 0 to 179 days |
| 6. Remove impossible rows | Left out 11 rows: 5 appointments dated before they were booked, 5 with no patient ID and 1 with no age | **110,516 appointments** |

## Validation

| Check | Expected | Result |
|---|---|---|
| Raw rows | 110,527 | 110,527 |
| Backup rows | Same as raw | 110,527 |
| Rows left out by cleaning | Matches the audit (5 + 5 + 1) | 11 |
| Clean rows | 110,527 - 11 | 110,516 |
| Distinct appointment IDs | One per row | 110,527 |
| Rows with an unclear outcome | 0 | 0 |
| Group totals (age, lead time, weekday, SMS, patient history, risk tiers) | Each adds up to 110,516 | Matched |
| Overall rate by hand | 22,314 / 110,516 = 20.19% | Matched |

---

## Findings

**Overall:** 22,314 of 110,516 appointments (**20.19%**) were missed. Every comparison below is against this baseline.

### 1. Booking lead time (the strongest factor)

| Booked | Appointments | Missed |
|---|---|---|
| Same day | 38,560 | 4.65% |
| 1-3 days ahead | 14,673 | 22.89% |
| 4-7 days ahead | 17,509 | 25.20% |
| 8 or more days ahead | 39,774 | **32.06%** |

The rate rises at every step. Same-day against 8-plus days is about seven times apart.

### 2. A patient's earlier no-shows

| Patient history | Appointments | Missed |
|---|---|---|
| No earlier appointment in the data | 62,293 | 19.53% |
| Earlier appointments, no earlier no-show | 32,253 | 17.04% |
| 1 earlier no-show | 11,898 | 27.09% |
| 2 or more earlier no-shows | 4,072 | **35.12%** |

### 3. Age and gender

| Age group | Appointments | Missed |
|---|---|---|
| Child (0-12) | 21,034 | 20.47% |
| Teen (13-19) | 9,373 | **25.96%** |
| Young adult (20-39) | 28,866 | 23.13% |
| Adult (40-59) | 30,071 | 18.81% |
| Senior (60+) | 21,172 | 15.31% |

Women 20.31% and men 19.96%. Splitting age groups by gender shows the same pattern for both, with the largest gap 1.5 points (teens).

### 4. Social and health factors

| Factor | Without | With |
|---|---|---|
| Scholarship (welfare programme) | 19.80% | **23.74%** |
| Hypertension | 20.90% | 17.30% |
| Diabetes | 20.36% | 18.01% |
| Alcoholism | 20.19% | 20.15% |

Alcoholism makes no difference. Hypertension and diabetes have lower rates, but older patients also miss less, so this may be an age effect and not a protective effect of the conditions. For disability, the raw column holds only 0, 1 and 199 empty values (the higher levels were most likely lost when the file was imported), so I report only levels 0 and 1 (20.23% and 17.84%).

### 5. Day of the week

Monday to Friday are all between 19.35% and 21.23%, a spread of under 2 points, so the weekday matters little. Saturday has only 39 appointments, so I do not rank it.

### 6. SMS reminders: a result that needs care

| Group | Appointments | Missed |
|---|---|---|
| No SMS | 75,035 | 16.70% |
| Received SMS | 35,481 | 27.58% |

Taken alone, this suggests reminders go with *more* no-shows. The reason is **when** reminders were sent. Nobody booked the same day got an SMS, while 23,934 of the 39,774 appointments booked 8 or more days ahead did. Those long-lead appointments already have the highest no-show rate. Comparing within the same lead time gives the opposite picture:

| Booked | No SMS | Received SMS |
|---|---|---|
| Same day | 4.65% (38,560) | no one received an SMS |
| 1-3 days ahead | 23.00% (13,767) | 21.30% (906) |
| 4-7 days ahead | 27.11% (6,868) | 23.97% (10,641) |
| 8 or more days ahead | 36.05% (15,840) | 29.41% (23,934) |

Within each group, patients with an SMS missed less (by 1.7, 3.1 and 6.6 points). This is still **descriptive**: reminders may have gone to different kinds of patients, and the 1-3 day SMS group is small (906). A fair test would need a trial.

### 7. Neighbourhoods

The highest rates (neighbourhoods with 100 or more appointments) are Santos Dumont 28.92% (1,276 appointments), Santa Cecília 27.46% (448), Santa Clara 26.48% (506), Itararé 26.27% (3,514) and Jesus de Nazareth 24.40% (2,853). Even the highest is about 9 points above the baseline, and neighbourhood rates also reflect age and lead time.

---

## Illustrative risk tiers

To show how this could work in practice, I built a simple rule that tags each appointment, using only information available before the appointment:

- **High Risk:** earlier no-show rate of 50% or more, or booked 8 or more days ahead
- **Medium Risk:** earlier no-show rate of 20% or more, or booked 4-7 days ahead
- **Low Risk:** everyone else with an earlier appointment
- **New Patient - Monitor:** no earlier appointment in the data

| Tier | Appointments | Share | Missed |
|---|---|---|---|
| High Risk | 22,174 | 20.1% | **30.82%** |
| Medium Risk | 8,827 | 8.0% | 21.22% |
| New Patient - Monitor | 62,293 | 56.4% | 19.53% |
| Low Risk | 17,222 | 15.6% | 8.37% |

High Risk misses about 3.7 times as often as Low Risk. Two limits: high risk is partly the lead-time finding again, because 8 or more days sets it on its own, and 56.4% of appointments are in the unscored new-patient group, whose rate is close to the baseline.

> These tiers are a **teaching example only**. I chose the thresholds myself and checked them on the same data, so this shows the rule is consistent, **not** that it would predict new appointments. It must not be used to deny, double-book or deprioritize any patient.

## Recommendations

| # | Recommendation | How to measure it |
|---|---|---|
| 1 | **Focus reminders and confirmation calls on appointments booked far ahead.** They are the most often missed | No-show rate in the 8-plus day group, before and after |
| 2 | **Where possible, shorten the wait.** Same-day bookings were missed only 4.65% of the time | No-show rate and the share of same-day slots offered |
| 3 | **Add a personal check for patients with 2 or more earlier no-shows.** For example, a call or an offer to reschedule | No-show rate in that group, before and after |
| 4 | **Test reminders properly.** Send the new reminder to a random half of long-lead appointments and compare | No-show rate in each half |

---

## Cautions and limits

- **Links, not causes.** This is an exploratory analysis. It shows which factors go with missed appointments, not why.
- **Short and local.** The data covers about six weeks in one Brazilian city's public hospitals in 2016, so the numbers may not hold elsewhere or today.
- **Little history.** Most patients appear once, so "earlier no-shows" is based on a short window, and 56.4% of appointments have none.
- **Patient IDs.** IDs in the source file can appear in scientific notation, so some digits may be lost and two patients could share an ID. I treat patient-history results as indicative.
- **Factors overlap.** Older patients, patients with conditions and patients booked far ahead overlap, so each comparison looks at one factor at a time and the effect of any one factor on its own is not known.
- **Small groups.** Saturday (39 appointments), small neighbourhoods and the 906 appointments in the 1-3 day SMS group give unreliable rates.
- **Data gaps.** The disability column holds only 0, 1 and 199 empty values, so I report disability only for levels 0 and 1. How the source file was prepared is not fully documented.
- **Same-data check.** The risk tiers were built and checked on the same data. They have not been tested on separate appointments.

## Data privacy and responsible use

- **Public data, no names.** The dataset contains no names or addresses. It has patient and appointment ID numbers, age, gender and neighbourhood.
- **No attempt to identify anyone.** I did not try to identify any patient, and nobody should combine this data with other sources to do so.
- **No patient-level data in this repository.** This repository holds the code and the written results only. To reproduce the work, download the data from the source link below.
- **Only group results are shown.** The tables show counts and rates for groups, not individual patients.
- **Fair use of the findings.** Age, gender, scholarship status and neighbourhood are shown only to describe the dataset. They must not be used to give some patients worse access, for example by double-booking or refusing slots.
- **Using real clinic data.** If I use data like this at work, I will follow the organization's data-protection rules and applicable law, and share only what I am permitted to share.
- **Not medical advice.** This project is for learning and portfolio purposes only.

## The simulated scenario (Part 6)

The SQL script ends with a section that analyzes four **AI-generated synthetic tables** (simulated appointments, reminders, status history and follow-ups), made with Manas AI. It is part of the script because it answers related operational questions: how reminders are delivered, why appointments are cancelled and how follow-up works. It is **not real clinic data**:

- The simulated records are matched to the real appointment numbers only to line the tables up. The simulated outcomes were generated **independently** of the real no-show column, so they say nothing about the real appointments.
- Every number below describes the simulation only. I do not use any of it in the findings, risk tiers or recommendations above, and it should never be compared with them.

| Simulated question | What the simulation shows |
|---|---|
| Final outcome of appointments | Attended 72.28%, no-show 16.97%, rescheduled 6.34%, cancelled 4.41% (110,527 appointments) |
| No-show rate by clinic | Four simulated clinics between 16.79% and 17.17%, within 0.4 points of each other |
| Cancellation rate by lead time | Same day 3.55%, 1-3 days 3.28%, 4-7 days 3.68%, 8 or more days 5.97% |
| Reminder delivery and confirmation | SMS 93.06% delivered and 52.46% confirmed, email 88.00% and 49.11%, phone 86.32% and 48.52% |
| Reminder timing | Confirmation about 51% in every timing window |
| Cancellation and reschedule reasons | Reasons are close in size, so their order is not meaningful |
| Follow-up and rebooking | SMS 43.39%, phone call 42.85%, email 41.29% |
| Notice given before a cancellation | Averages between about 158 and 165 hours across the four clinics |

The simulated groups differ very little, which is what randomly generated data tends to look like. The section shows how I would write these queries on real clinic data, not what a real clinic would find.

## How to run this project

1. Download `KaggleV2-May-2016.csv` from the source link below. Import it into SQL Server as `dbo.[KaggleV2-May-2016]`, in a database called `Medical Appointment` (or change the `USE` line). Leave the column names as they are in the file.
2. Open `medical_appointment_no_show_analysis.sql` and run it from the top, one part at a time. `GO` separates the sections.
3. Check the audit and validation results against the tables above.
4. Part 6 needs the four AI-generated tables, which are not included in this repository. Skip it if you do not have them.

## Data source and attribution

- **Dataset:** Joni Hoppen, *Medical Appointment No Shows*, Kaggle. https://www.kaggle.com/joniarroba/noshowappointments. Please check the licence on the Kaggle page before reusing the data.
- **My work:** the cleaning, analysis, findings and risk tiers are my own. The dataset belongs to its author. I changed the data by cleaning, filtering and grouping it, as described above.
- **Disclaimer:** this project is for learning and portfolio purposes only and is not medical advice.
