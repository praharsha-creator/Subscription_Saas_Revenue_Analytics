USE subscription_saas_analytics_v2;
SELECT DATABASE();
CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE,
    signup_date DATE NOT NULL,
    country VARCHAR(50),
    customer_segment VARCHAR(30)
);

CREATE TABLE plans (
    plan_id INT PRIMARY KEY AUTO_INCREMENT,
    plan_name VARCHAR(50) NOT NULL,
    monthly_price DECIMAL(10,2) NOT NULL,
    annual_price DECIMAL(10,2) NOT NULL,
    plan_category VARCHAR(30),
    is_active BOOLEAN DEFAULT TRUE
);

CREATE TABLE subscriptions (
    subscription_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    plan_id INT,
    start_date DATE NOT NULL,
    end_date DATE,
    billing_frequency VARCHAR(20) NOT NULL,
    billing_amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL,

    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id),

    FOREIGN KEY (plan_id)
        REFERENCES plans(plan_id)
);

CREATE TABLE subscription_events (
    event_id INT PRIMARY KEY AUTO_INCREMENT,
    subscription_id INT NOT NULL,
    event_type VARCHAR(30) NOT NULL,
    event_date DATE NOT NULL,
    old_plan_id INT,
    new_plan_id INT,
    old_mrr DECIMAL(10,2) DEFAULT 0,
    new_mrr DECIMAL(10,2) DEFAULT 0,
    event_notes VARCHAR(255),

    FOREIGN KEY (subscription_id)
        REFERENCES subscriptions(subscription_id),

    FOREIGN KEY (old_plan_id)
        REFERENCES plans(plan_id),

    FOREIGN KEY (new_plan_id)
        REFERENCES plans(plan_id)
);

CREATE TABLE invoices (
    invoice_id INT PRIMARY KEY AUTO_INCREMENT,
    invoice_number VARCHAR(30) UNIQUE NOT NULL,
    subscription_id INT NOT NULL,
    invoice_date DATE NOT NULL,
    due_date DATE,
    service_period_start DATE,
    service_period_end DATE,
    invoice_amount DECIMAL(10,2) NOT NULL,
    non_recurring_amount DECIMAL(10,2) DEFAULT 0,
    invoice_status VARCHAR(20),

    FOREIGN KEY (subscription_id)
        REFERENCES subscriptions(subscription_id)
);

CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    invoice_id INT NOT NULL,
    payment_date DATE,
    payment_amount DECIMAL(10,2) NOT NULL,
    payment_status VARCHAR(20),
    payment_method VARCHAR(30),

    FOREIGN KEY (invoice_id)
        REFERENCES invoices(invoice_id)
);

SHOW TABLES;

DESCRIBE customers;
DESCRIBE plans;
DESCRIBE subscriptions;
DESCRIBE subscription_events;
DESCRIBE invoices;
DESCRIBE payments;

INSERT INTO customers
(customer_id, customer_name, email, signup_date, country, customer_segment)
VALUES
(1, 'Rahul Sharma', 'rahul@gmail.com', '2026-01-10', 'India', 'Individual'),
(2, 'Priya Reddy', 'priya@gmail.com', '2026-01-15', 'India', 'Business'),
(3, 'Arjun Kumar', 'arjun@gmail.com', '2026-02-05', 'India', 'Individual'),
(4, 'Sneha Patel', 'sneha@gmail.com', '2026-02-12', 'USA', 'Business'),
(5, 'Kiran Rao', 'kiran@gmail.com', '2026-03-01', 'India', 'Enterprise'),
(6, 'Ananya Das', 'ananya@gmail.com', '2026-03-10', 'UK', 'Individual'),
(7, 'Vikram Singh', 'vikram@gmail.com', '2026-04-05', 'USA', 'Business'),
(8, 'Meera Nair', 'meera@gmail.com', '2026-04-15', 'India', 'Individual'),
(9, 'Rohit Verma', 'rohit@gmail.com', '2026-05-01', 'UK', 'Enterprise'),
(10, 'Divya Reddy', 'divya@gmail.com', '2026-05-10', 'India', 'Business');

INSERT INTO plans
(plan_id, plan_name, monthly_price, annual_price, plan_category, is_active)
VALUES
(1, 'Basic', 500, 5000, 'Starter', TRUE),
(2, 'Professional', 1000, 10000, 'Growth', TRUE),
(3, 'Enterprise', 2000, 20000, 'Premium', TRUE),
(4, 'Team', 1500, 15000, 'Business', TRUE),
(5, 'Legacy', 750, 7500, 'Legacy', FALSE);

INSERT INTO subscriptions
(subscription_id, customer_id, plan_id, start_date, end_date,
 billing_frequency, billing_amount, status)
VALUES
(1, 1, 1, '2026-01-10', NULL, 'Monthly', 500, 'Active'),
(2, 2, 2, '2026-01-15', NULL, 'Monthly', 1000, 'Active'),
(3, 3, 1, '2026-02-05', '2026-08-05', 'Monthly', 500, 'Cancelled'),
(4, 4, 3, '2026-02-12', NULL, 'Annual', 20000, 'Active'),
(5, 5, 3, '2026-03-01', NULL, 'Monthly', 2000, 'Active'),
(6, 6, 2, '2026-03-10', '2026-09-10', 'Monthly', 1000, 'Cancelled'),
(7, 7, 4, '2026-04-05', NULL, 'Monthly', 1500, 'Active'),
(8, 8, 1, '2026-04-15', NULL, 'Annual', 5000, 'Active'),
(9, 9, 3, '2026-05-01', NULL, 'Monthly', 2000, 'Active'),
(10, 10, 2, '2026-05-10', NULL, 'Annual', 10000, 'Active'),
(11, 1, 2, '2026-06-10', NULL, 'Monthly', 1000, 'Active'),
(12, 3, 4, '2026-07-05', '2026-10-05', 'Monthly', 1500, 'Cancelled');

INSERT INTO subscription_events
(event_id, subscription_id, event_type, event_date,
 old_plan_id, new_plan_id, old_mrr, new_mrr, event_notes)
VALUES
(1, 1, 'New', '2026-01-10', NULL, 1, 0, 500, 'New subscription'),
(2, 2, 'New', '2026-01-15', NULL, 2, 0, 1000, 'New subscription'),
(3, 3, 'New', '2026-02-05', NULL, 1, 0, 500, 'New subscription'),
(4, 4, 'New', '2026-02-12', NULL, 3, 0, 20000, 'Annual subscription'),
(5, 5, 'New', '2026-03-01', NULL, 3, 0, 2000, 'New subscription'),
(6, 6, 'New', '2026-03-10', NULL, 2, 0, 1000, 'New subscription'),
(7, 7, 'New', '2026-04-05', NULL, 4, 0, 1500, 'New subscription'),
(8, 1, 'Upgrade', '2026-04-10', 1, 2, 500, 1000, 'Basic to Professional'),
(9, 3, 'Cancellation', '2026-08-05', 1, NULL, 500, 0, 'Customer cancelled'),
(10, 6, 'Cancellation', '2026-09-10', 2, NULL, 1000, 0, 'Customer cancelled'),
(11, 8, 'New', '2026-04-15', NULL, 1, 0, 5000, 'Annual subscription'),
(12, 9, 'New', '2026-05-01', NULL, 3, 0, 2000, 'New subscription'),
(13, 10, 'New', '2026-05-10', NULL, 2, 0, 10000, 'Annual subscription'),
(14, 11, 'New', '2026-06-10', NULL, 2, 0, 1000, 'New subscription'),
(15, 12, 'Cancellation', '2026-10-05', 4, NULL, 1500, 0, 'Customer cancelled');

INSERT INTO invoices
(invoice_id, invoice_number, subscription_id, invoice_date,
 due_date, service_period_start, service_period_end,
 invoice_amount, non_recurring_amount, invoice_status)
VALUES
(1, 'INV001', 1, '2026-01-10', '2026-01-15', '2026-01-10', '2026-02-09', 500, 0, 'Paid'),
(2, 'INV002', 2, '2026-01-15', '2026-01-20', '2026-01-15', '2026-02-14', 1000, 0, 'Paid'),
(3, 'INV003', 3, '2026-02-05', '2026-02-10', '2026-02-05', '2026-03-04', 500, 0, 'Paid'),
(4, 'INV004', 4, '2026-02-12', '2026-02-17', '2026-02-12', '2027-02-11', 20000, 0, 'Paid'),
(5, 'INV005', 5, '2026-03-01', '2026-03-06', '2026-03-01', '2026-03-31', 2000, 0, 'Pending'),
(6, 'INV006', 6, '2026-03-10', '2026-03-15', '2026-03-10', '2026-04-09', 1000, 0, 'Paid'),
(7, 'INV007', 7, '2026-04-05', '2026-04-10', '2026-04-05', '2026-05-04', 1500, 0, 'Paid'),
(8, 'INV008', 8, '2026-04-15', '2026-04-20', '2026-04-15', '2027-04-14', 5000, 0, 'Paid'),
(9, 'INV009', 9, '2026-05-01', '2026-05-06', '2026-05-01', '2026-05-31', 2000, 0, 'Overdue'),
(10, 'INV010', 10, '2026-05-10', '2026-05-15', '2026-05-10', '2027-05-09', 10000, 0, 'Paid'),
(11, 'INV011', 11, '2026-06-10', '2026-06-15', '2026-06-10', '2026-07-09', 1000, 0, 'Paid'),
(12, 'INV012', 12, '2026-07-05', '2026-07-10', '2026-07-05', '2026-08-04', 1500, 0, 'Pending'),
(13, 'INV013', 1, '2026-02-10', '2026-02-15', '2026-02-10', '2026-03-09', 500, 100, 'Paid'),
(14, 'INV014', 2, '2026-02-15', '2026-02-20', '2026-02-15', '2026-03-14', 1200, 200, 'Paid'),
(15, 'INV015', 5, '2026-04-01', '2026-04-06', '2026-04-01', '2026-04-30', 2000, 0, 'Pending');

INSERT INTO payments
(payment_id, invoice_id, payment_date, payment_amount, payment_status, payment_method)
VALUES
(1, 1, '2026-01-11', 500, 'Success', 'UPI'),
(2, 2, '2026-01-16', 1000, 'Success', 'Card'),
(3, 3, '2026-02-06', 500, 'Success', 'UPI'),
(4, 4, '2026-02-13', 20000, 'Success', 'Bank Transfer'),
(5, 5, NULL, 0, 'Pending', 'UPI'),
(6, 6, '2026-03-11', 1000, 'Success', 'Card'),
(7, 7, '2026-04-06', 1500, 'Success', 'UPI'),
(8, 8, '2026-04-16', 5000, 'Success', 'Bank Transfer'),
(9, 9, NULL, 0, 'Failed', 'Card'),
(10, 10, '2026-05-11', 10000, 'Success', 'Bank Transfer'),
(11, 11, '2026-06-11', 1000, 'Success', 'UPI'),
(12, 12, NULL, 0, 'Pending', 'Card'),
(13, 13, '2026-02-11', 600, 'Success', 'UPI'),
(14, 14, '2026-02-16', 1200, 'Success', 'Card'),
(15, 15, NULL, 0, 'Pending', 'UPI');

SELECT 'customers' AS table_name, COUNT(*) AS total_records FROM customers
UNION ALL
SELECT 'plans', COUNT(*) FROM plans
UNION ALL
SELECT 'subscriptions', COUNT(*) FROM subscriptions
UNION ALL
SELECT 'subscription_events', COUNT(*) FROM subscription_events
UNION ALL
SELECT 'invoices', COUNT(*) FROM invoices
UNION ALL
SELECT 'payments', COUNT(*) FROM payments;