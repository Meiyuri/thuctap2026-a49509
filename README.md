# Retail Sales Data Analysis & Power BI Dashboard
## 1. Project Overview
This project focuses on analyzing 2025 sales transactions from a children's clothing and accessories (ages 0–12) operating across physical stores, wholesale, and online channels.

The project aims to uncover business insights into sales performance, product trends, and membership customer behavior to support business planning for 2026.

The final deliverable is an [Power BI dashboard](https://drive.google.com/file/d/1psEAVpHXjz-gLgIzfxrwaZ-skMdzwjRB/view?usp=sharing) designed to help management monitor business performance and make data-driven decisions.

**Data Period**: January – December 2025

## 2. Business questions 
- Sales Performance: How does revenue vary across time, regions, and sales channels?
- Store Performance: Which stores and regions contribute most to total revenue?
- Product Performance: Which product categories and items drive sales? How do returns vary across products?
- Customer Analysis: Do membership customers make repeat purchases? Which membership tiers contribute the most revenue?

## 3. Project Workflow
#### a. Database & SQL Analysis
- Connected to the PostgreSQL database and explored the available tables.
- Wrote SQL queries to retrieve, validate, and analyze sales data.
- Created analytical views to support downstream analysis.

#### b. Data Cleaning & Exploratory Data Analysis (EDA)
- Performed data profiling to identify missing values, duplicates, outliers, and data inconsistencies.
- Cleaned and prepared data for analysis using Python.
- Conducted exploratory data analysis to identify sales patterns and customer behavior.
- Applied statistical tests to examine differences in sales performance.

#### c. Data Modeling & DAX
- Built a data model using fact and dimension tables.
- Established relationships between tables.
- Created DAX measures to calculate key performance indicators (KPIs), including revenue, order value, sales quantity, and customer metrics.

#### d. Dashboard Development
- Designed an interactive dashboard consisting of four pages:
  + Sales Overview
  + Store Performance
  + Product Analysis
  + Customer Analysis
- Added slicers and visualizations to help management explore business performance from different perspectives.

## 4. Repository Structure
```
thuctap2026-a49509/
│
├── notebooks/
│   ├── 01_profiling_cleaning.ipynb
│   └── 02_eda.ipynb
│
├── powerbi/
│   ├── **dashboard.pbix**
│   └── dax-measures.md
│   └── kpi-definition.md
│
├── reports/                       # EDA report, personal plan & weekly internship logs
│   └── bao-cao-eda.pdf
│   └── ...
│
├── sql/
│   └── doi_chieu_du_lieu.sql
│   └── fact_dim.sql
│   └── view.sql
│   └── ...
│
└── README.md
```
## 5. Key insights
- Southern region contributed 59.18% of total revenue.
- Children's Day revenue was 2.46 times higher than average regular days.
- Diamond-tier members had approximately 8 times higher average spending than Newbie-tier members

## 6. Power BI dashboard ([demo video](https://drive.google.com/file/d/1psEAVpHXjz-gLgIzfxrwaZ-skMdzwjRB/view?usp=sharing))
#### >>> Sales overview
<img src="https://github.com/user-attachments/assets/0033ee75-3c2d-4723-9a14-4684cbb6b2cd" width="75%" />

#### >>> Store Performance
<table>
  <tr>
    <td width="50%">
      <img src="https://github.com/user-attachments/assets/8d47e23d-0014-4be4-8e14-9b6baaa7ab47" width="100%" />
    </td>
    <td width="50%">
      <img src="https://github.com/user-attachments/assets/56099225-19a9-4d71-8db7-f7df5fd267dd" width="100%" />
    </td>
  </tr>
</table>

#### >>> Product Analysis
<img src="https://github.com/user-attachments/assets/95c483ea-8b08-46f3-9a9e-e77124a63e40" width="75%" />

#### >>> Customer Analysis
<img src="https://github.com/user-attachments/assets/1c0d2201-1e3f-4f5a-a159-7caf77e05cc8" width="75%" />

