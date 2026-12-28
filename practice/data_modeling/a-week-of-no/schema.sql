CREATE TABLE dim_date (
    date_sk INT,
    day INT,
    month INT,
    year INT,
    PRIMARY KEY (date_sk)
);

CREATE TABLE dim_merchant (
    merchant_id INT,
    name CHAR,
    address CHAR,
    phone CHAR,
    email CHAR,
    PRIMARY KEY (merchant_id)
);

CREATE TABLE dim_customer (
    customer_id INT,
    name CHAR,
    address CHAR,
    phone CHAR,
    email CHAR,
    PRIMARY KEY (customer_id)
);

CREATE TABLE fact_payment (
    payment_id INT,
    date_created INT,
    date_updated INT,
    customer_id INT,
    merchant_id INT,
    latest_status CHAR,
    amount DECIMAL,
    payment_method CHAR,
    PRIMARY KEY (payment_id)
);

CREATE TABLE payment_status_history (
    payment_id INT,
    status CHAR,
    updated_at TIMESTAMP,
    PRIMARY KEY (payment_id, status)
);

CREATE TABLE merchant_summary_detail (
    check_date INT,
    merchant_id INT,
    total_payment INT,
    total_reject_payment DECIMAL,
    total_amount INT,
    total_reject_amount DECIMAL,
    PRIMARY KEY (check_date, merchant_id)
);

ALTER TABLE fact_payment
    ADD FOREIGN KEY (merchant_id) REFERENCES dim_merchant (merchant_id);

ALTER TABLE fact_payment
    ADD FOREIGN KEY (customer_id) REFERENCES dim_customer (customer_id);

ALTER TABLE fact_payment
    ADD FOREIGN KEY (date_updated) REFERENCES dim_date (date_sk);

ALTER TABLE fact_payment
    ADD FOREIGN KEY (date_created) REFERENCES dim_date (date_sk);

ALTER TABLE payment_status_history
    ADD FOREIGN KEY (payment_id) REFERENCES fact_payment (payment_id);

ALTER TABLE merchant_summary_detail
    ADD FOREIGN KEY (merchant_id) REFERENCES dim_merchant (merchant_id);

ALTER TABLE merchant_summary_detail
    ADD FOREIGN KEY (check_date) REFERENCES dim_date (date_sk);
