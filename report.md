# SaaS Revenue & Retention Analytics Dashboard

## 1. Introduction

This project focuses on analyzing the performance of a SaaS (Software-as-a-Service) business using SQL and Power BI.

The objective was to build an end-to-end data analytics pipeline that transforms raw data into meaningful business insights. The analysis covers key SaaS metrics such as Monthly Recurring Revenue (MRR), active subscriptions, churn rate, and customer retention using cohort analysis.

The final output is an interactive dashboard that helps track growth trends and understand user behavior over time.

---

## 2. Objectives

- Analyze revenue trends using MRR  
- Track active subscriptions over time  
- Measure churn rate and identify patterns  
- Perform cohort analysis to evaluate customer retention  
- Build an interactive dashboard for business insights  

---

## 3. Tools & Technologies

- PostgreSQL → Data storage and transformation  
- SQL → Data cleaning, modeling, and analytics  
- Power BI → Data visualization and dashboard creation  
- Python → Data ingestion from Excel into PostgreSQL  

---

## 4. Data Pipeline & Modeling

The project follows a structured data pipeline:

### Raw Layer
- Data ingested from Excel files into PostgreSQL

### Staging Layer
- Data cleaned and standardized using staging tables

### Data Modeling
- Dimension Table:
  - dim_accounts

- Fact Tables:
  - fact_subscriptions  
  - fact_churn_events  
  - fact_feature_usage  
  - fact_support_tickets  

### Aggregated Views
- monthly_active_subscriptions  
- monthly_active_mrr  
- monthly_churn_rate  
- monthly_revenue_summary  
- cohort_retention  

---

## 5. Key Metrics

- Monthly Recurring Revenue (MRR)  
- Active Subscriptions  
- Churn Rate  
- Cohort Retention Rate  

---

## 6. Dashboard Overview

The Power BI dashboard provides:

- MRR growth trend over time  
- Active subscriptions tracking  
- Monthly churn rate visualization  
- Cohort retention heatmap  

These visualizations help identify patterns in business growth and customer behavior.

---

## 7. Cohort Analysis

Cohort analysis groups users based on their signup month and tracks their activity over time.

Retention rate is calculated as the percentage of users from each cohort who remain active in subsequent months.

To ensure accurate retention:

- Only the first subscription period of each account was considered  
- Reactivated users were excluded to prevent inflated retention values  

This approach ensures that retention reflects actual user behavior rather than cumulative activity.

---

## 8. Key Insights

- Revenue and subscriptions show consistent growth over time  
- Churn rate fluctuates, indicating retention challenges  
- Earlier cohorts show gradual decline in retention over time  
- Some newer cohorts demonstrate better early retention, suggesting improvements in onboarding or product experience  

---

## 9. Challenges & Solutions

### Challenge 1: Incorrect Retention Calculation  
Initial cohort results showed increasing retention, which is incorrect.

**Solution:**  
Adjusted logic to track only the first subscription period per account, ensuring true retention measurement.

---

### Challenge 2: Time-Based Aggregation  
Handling monthly tracking across different datasets was complex.

**Solution:**  
Used SQL functions like `generate_series` and `date_trunc` to standardize monthly calculations.

---

## 10. Conclusion

This project demonstrates the ability to design and implement a complete data analytics solution, from raw data ingestion to business insights visualization.

It highlights strong skills in SQL, data modeling, and dashboard development, along with problem-solving in real-world analytical scenarios such as accurate retention calculation.

---

## 11. Project Structure
