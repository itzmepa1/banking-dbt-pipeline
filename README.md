# Banking Transaction Analytics Pipeline

An end-to-end ELT pipeline that ingests 6.3M+ banking transactions from AWS S3 into Snowflake, applies rule-based fraud detection logic using DBT, and serves analytics-ready datasets for risk monitoring and customer segmentation.

---

## Architecture

```
Raw CSV (PaySim - 6.3M transactions)
            │
            ▼
        AWS S3 Bucket
  (banking-transactions-pavan)
            │
            ▼
  Snowflake External Stage
  (COPY INTO from S3 via IAM credentials)
            │
            ▼
  ┌─────────────────────┐
  │   DBT Staging Layer  │  ← stg_transactions (view)
  │   Clean & Standardise│    Rename columns, cast types,
  └─────────────────────┘    filter nulls
            │
            ▼
  ┌──────────────────────────┐
  │ DBT Intermediate Layer    │  ← int_flagged_transactions (view)
  │ Fraud Detection & Scoring │    4 rule-based fraud flags,
  └──────────────────────────┘    risk score (0–4), risk segment
            │
     ┌──────┴──────┐
     ▼             ▼
fct_transactions   dim_customers
(incremental table) (table)
All transactions    Customer 360°
with fraud flags    risk profiles
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| Data Warehouse | Snowflake |
| Transformation | DBT Core |
| Cloud Storage | AWS S3 (ap-south-1) |
| Data Ingestion | Snowflake COPY INTO from AWS S3 via external stage |
| Orchestration | Snowflake Tasks (CRON scheduled) |
| Surrogate Keys | dbt-utils `generate_surrogate_key` |
| Audit & Recovery | Snowflake Time Travel |
| Version Control | Git / GitHub |
| IDE | VS Code |

---

## Pipeline Layers

### Staging — `stg_transactions`
- Reads raw PaySim data from `RAW.RAW_TRANSACTIONS`
- Renames columns to business-friendly names
- Casts data types, filters out zero-amount and null records
- Derives `transaction_timestamp` and `transaction_date` from step column

### Intermediate — `int_flagged_transactions`
Applies 4 rule-based fraud detection rules:

| Rule | Logic |
|---|---|
| Large Transfer | `TRANSFER` type with amount > 200,000 |
| Account Drained | Sender balance goes from positive to zero |
| Large Cash Out | `CASH_OUT` type with amount > 100,000 |
| Receiver No Change | Receiver balance unchanged after transfer |

Calculates a `risk_score` (0–4) and assigns `risk_segment`: LOW / MEDIUM / HIGH

### Marts

**`fct_transactions`** — Core fact table
- Every transaction with all fraud flags and risk scores
- Built as an **incremental model** — only processes new records on each run
- Clustered by `transaction_date` for fast time-range queries
- Surrogate key generated via `dbt_utils.generate_surrogate_key`

**`dim_customers`** — Customer dimension
- Aggregated customer profiles: total transactions, total amount sent, fraud count
- `customer_risk_category`: LOW RISK / MEDIUM RISK / HIGH RISK

---

## Data Quality Tests

All tests defined in `schema.yml` and run via `dbt test`:

| Test | Column | Model |
|---|---|---|
| `not_null` | `sender_account` | `stg_transactions` |
| `not_null` | `transaction_type` | `stg_transactions` |
| `not_null` | `amount` | `stg_transactions` |
| `accepted_values` | `transaction_type` | `stg_transactions` |

---

## Pipeline Lineage

![Lineage Graph](lineage_graph.png)

> Generated via `dbt docs generate` and `dbt docs serve`

---

## Snowflake Features Used

- **External Stage** — connected to AWS S3 bucket via IAM credentials
- **COPY INTO** — bulk ingestion from S3 (CSV format)
- **Clustering Keys** — on `transaction_date` for query performance
- **Snowflake Tasks** — daily pipeline refresh via CRON scheduler
- **Time Travel** — point-in-time query and backup for audit recovery

---

## Project Setup

### Prerequisites
- Python 3.8+
- Snowflake account (free trial at snowflake.com)
- AWS account with S3 bucket and IAM credentials
- DBT Core with Snowflake adapter

### Installation

```bash
# Clone the repo
git clone https://github.com/itzmepa1/banking-dbt-pipeline.git
cd banking-dbt-pipeline/banking_pipeline

# Create virtual environment
python -m venv venv
venv\Scripts\Activate.ps1   # Windows
# source venv/bin/activate  # Mac/Linux

# Install dependencies
pip install dbt-snowflake
dbt deps
```

### Configure Snowflake Connection

Create `~/.dbt/profiles.yml`:

```yaml
banking_pipeline:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: your_account_identifier
      user: your_email
      password: your_password
      role: ACCOUNTADMIN
      warehouse: BANKING_WH
      database: BANKING_DB
      schema: DEV
      threads: 4
```

### Load Raw Data from S3

```sql
-- Create external stage pointing to S3
CREATE OR REPLACE STAGE BANKING_DB.RAW.TRANSACTIONS_STAGE_S3
  URL = 's3://banking-transactions-pavan/'
  CREDENTIALS = (
    AWS_KEY_ID = 'your_aws_key_id'
    AWS_SECRET_KEY = 'your_aws_secret_key'
  )
  FILE_FORMAT = (
    TYPE = 'CSV'
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    SKIP_HEADER = 1
  );

-- Load into Snowflake
COPY INTO BANKING_DB.RAW.RAW_TRANSACTIONS
FROM @BANKING_DB.RAW.TRANSACTIONS_STAGE_S3/transactions.csv
FILE_FORMAT = (TYPE = 'CSV' FIELD_OPTIONALLY_ENCLOSED_BY = '"' SKIP_HEADER = 1)
ON_ERROR = 'CONTINUE';
```

### Run the Pipeline

```bash
# Test connection
dbt debug

# Install packages
dbt deps

# Run all models
dbt run

# Run data quality tests
dbt test

# Generate documentation
dbt docs generate
dbt docs serve
```

---

## Dataset

**PaySim Synthetic Financial Transactions**
- 6.3M+ transaction records
- Transaction types: PAYMENT, TRANSFER, CASH_OUT, CASH_IN, DEBIT
- Includes ground-truth fraud labels for validation
- Source: [Kaggle - PaySim1](https://www.kaggle.com/datasets/ealaxi/paysim1)

---

## Key Results

- Ingested **6.3M+ banking transactions** from AWS S3 into Snowflake via external stage
- Identified **HIGH / MEDIUM / LOW risk** transactions using rule-based fraud logic
- Incremental model processes only **new records** on each run — no full reloads
- Automated daily refresh via **Snowflake Tasks**
- Full **audit trail** via Snowflake Time Travel for point-in-time recovery

---

## Author

**Pavan N**
Data Engineer | Bengaluru, India

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-blue)](https://linkedin.com/in/pavan-n-722b98269)
[![GitHub](https://img.shields.io/badge/GitHub-itzmepa1-black)](https://github.com/itzmepa1)
