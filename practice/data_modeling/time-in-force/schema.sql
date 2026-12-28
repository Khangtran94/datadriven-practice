CREATE TABLE dim_date (
    date_sk INT,
    day INT,
    month INT,
    year INT,
    PRIMARY KEY (date_sk)
);

CREATE TABLE dim_client (
    client_id INT,
    name CHAR,
    phone CHAR,
    email CHAR,
    PRIMARY KEY (client_id)
);

CREATE TABLE fact_ticket (
    ticket_id INT,
    date_opened INT,
    client_id INT,
    sla_id INT,
    amount DECIMAL,
    PRIMARY KEY (ticket_id)
);

CREATE TABLE fact_resolved (
    ticket_id INT,
    team_id INT,
    receive_time TIMESTAMP,
    solve_time TIMESTAMP,
    is_late BOOLEAN,
    PRIMARY KEY (ticket_id, team_id)
);

CREATE TABLE dim_team (
    team_id INT,
    team_name CHAR,
    manager_name CHAR,
    PRIMARY KEY (team_id)
);

CREATE TABLE client_summary_monthly (
    client_id INT,
    month_year CHAR,
    number_of_ticket INT,
    total_amount DECIMAL,
    PRIMARY KEY (client_id, month_year)
);

CREATE TABLE team_performance (
    team_id INT,
    number_of_request INT,
    total_time_solved DECIMAL,
    mean_time_to_solve DECIMAL,
    PRIMARY KEY (team_id)
);

CREATE TABLE dim_SLA (
    sla_id INT,
    date_affected INT,
    sla_target DECIMAL,
    PRIMARY KEY (sla_id)
);

ALTER TABLE fact_ticket
    ADD FOREIGN KEY (date_opened) REFERENCES dim_date (date_sk);

ALTER TABLE fact_ticket
    ADD FOREIGN KEY (client_id) REFERENCES dim_client (client_id);

ALTER TABLE fact_resolved
    ADD FOREIGN KEY (ticket_id) REFERENCES fact_ticket (ticket_id);

ALTER TABLE client_summary_monthly
    ADD FOREIGN KEY (client_id) REFERENCES dim_client (client_id);

ALTER TABLE fact_resolved
    ADD FOREIGN KEY (team_id) REFERENCES dim_team (team_id);

ALTER TABLE dim_team
    ADD FOREIGN KEY (team_id) REFERENCES team_performance (team_id);

ALTER TABLE fact_ticket
    ADD FOREIGN KEY (sla_id) REFERENCES dim_SLA (sla_id);

ALTER TABLE dim_SLA
    ADD FOREIGN KEY (date_affected) REFERENCES dim_date (date_sk);
