# A Week of No

*Payments keep bouncing off one shop*

[Data Modeling · Easy · on DataDriven](https://datadriven.io/problems/a_week_of_no)

## How it went

| | |
|---|---|
| Solved | 2026-12-28 |
| Accepted | on the first submission |
| Hints | none |
| Concepts | Composite Keys, Fact Tables, Foreign Keys, Grain Definition, Metric Additivity, Pre-Aggregation, Primary Keys |

## The design

```mermaid
erDiagram
    dim_date {
        INT date_sk PK
        INT day
        INT month
        INT year
    }
    dim_merchant {
        INT merchant_id PK
        CHAR name
        CHAR address
        CHAR phone
        CHAR email
    }
    dim_customer {
        INT customer_id PK
        CHAR name
        CHAR address
        CHAR phone
        CHAR email
    }
    fact_payment {
        INT payment_id PK
        INT date_created FK
        INT date_updated FK
        INT customer_id FK
        INT merchant_id FK
        CHAR latest_status
        DECIMAL amount
        CHAR payment_method
    }
    payment_status_history {
        INT payment_id PK
        CHAR status PK
        TIMESTAMP updated_at
    }
    merchant_summary_detail {
        INT check_date PK
        INT merchant_id PK
        INT total_payment
        DECIMAL total_reject_payment
        INT total_amount
        DECIMAL total_reject_amount
    }
    dim_merchant only one optionally to zero or more fact_payment : "merchant_id"
    dim_customer only one optionally to zero or more fact_payment : "customer_id"
    dim_date only one optionally to zero or more fact_payment : "date_updated = date_sk"
    dim_date only one optionally to zero or more fact_payment : "date_created = date_sk"
    fact_payment only one to zero or more payment_status_history : "payment_id"
    dim_merchant only one to zero or more merchant_summary_detail : "merchant_id"
    dim_date only one to zero or more merchant_summary_detail : "check_date = date_sk"
```

The accepted design is in [`schema.sql`](./schema.sql) as DDL and in [`schema.json`](./schema.json) as JSON.
