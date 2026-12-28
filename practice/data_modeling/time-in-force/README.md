# Time in Force

*Late used to mean something else*

[Data Modeling · Medium · on DataDriven](https://datadriven.io/problems/time_in_force)

## How it went

| | |
|---|---|
| Solved | 2026-12-28 |
| Accepted | on the 2nd submission |
| Hints | none |
| Concepts | Denormalization, Dimension Tables, Fact Tables, Foreign Keys, Grain Definition, Metric Additivity, One-to-Many, Primary Keys, SCD Strategy, SCD Type 2, Star Schema, Surrogate Keys |

## The design

```mermaid
erDiagram
    dim_date {
        INT date_sk PK
        INT day
        INT month
        INT year
    }
    dim_client {
        INT client_id PK
        CHAR name
        CHAR phone
        CHAR email
    }
    fact_ticket {
        INT ticket_id PK
        INT date_opened FK
        INT client_id FK
        INT sla_id FK
        DECIMAL amount
    }
    fact_resolved {
        INT ticket_id PK
        INT team_id PK
        TIMESTAMP receive_time
        TIMESTAMP solve_time
        BOOLEAN is_late
    }
    dim_team {
        INT team_id PK
        CHAR team_name
        CHAR manager_name
    }
    client_summary_monthly {
        INT client_id PK
        CHAR month_year PK
        INT number_of_ticket
        DECIMAL total_amount
    }
    team_performance {
        INT team_id PK
        INT number_of_request
        DECIMAL total_time_solved
        DECIMAL mean_time_to_solve
    }
    dim_SLA {
        INT sla_id PK
        INT date_affected FK
        DECIMAL sla_target
    }
    dim_date only one optionally to zero or more fact_ticket : "date_opened = date_sk"
    dim_client only one optionally to zero or more fact_ticket : "client_id"
    fact_ticket only one to zero or more fact_resolved : "ticket_id"
    dim_client only one to zero or more client_summary_monthly : "client_id"
    dim_team only one to zero or more fact_resolved : "team_id"
    team_performance only one to zero or more dim_team : "team_id"
    dim_SLA only one optionally to zero or more fact_ticket : "sla_id"
    dim_date only one optionally to zero or more dim_SLA : "date_affected = date_sk"
```

The accepted design is in [`schema.sql`](./schema.sql) as DDL and in [`schema.json`](./schema.json) as JSON.
