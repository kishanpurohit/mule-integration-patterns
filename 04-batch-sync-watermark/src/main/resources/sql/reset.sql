DROP TABLE IF EXISTS CRM_CUSTOMERS;
DROP TABLE IF EXISTS DW_CUSTOMERS;

CREATE TABLE CRM_CUSTOMERS (
    ID          VARCHAR(20)  PRIMARY KEY,
    NAME        VARCHAR(100) NOT NULL,
    EMAIL       VARCHAR(200),
    TIER        VARCHAR(20)  NOT NULL,
    UPDATED_AT  TIMESTAMP    NOT NULL
);

CREATE TABLE DW_CUSTOMERS (
    ID          VARCHAR(20)  PRIMARY KEY,
    NAME        VARCHAR(100) NOT NULL,
    EMAIL       VARCHAR(200) NOT NULL,
    TIER        VARCHAR(20)  NOT NULL,
    UPDATED_AT  TIMESTAMP    NOT NULL,
    SYNCED_AT   TIMESTAMP    NOT NULL
);

INSERT INTO CRM_CUSTOMERS (ID, NAME, EMAIL, TIER, UPDATED_AT) VALUES
    ('C1001', 'Asha Verma',   'asha.verma@example.com',   'GOLD',   TIMESTAMP '2025-11-01 10:15:00'),
    ('C1002', 'Rohan Mehta',  'rohan.mehta@example.com',  'SILVER', TIMESTAMP '2025-11-02 14:40:00'),
    ('C1003', 'Meera Iyer',   'meera.iyer@example.com',   'GOLD',   TIMESTAMP '2025-11-03 08:05:00'),
    ('C1004', 'Kabir Singh',  'kabir.singh@example.com',  'BRONZE', TIMESTAMP '2025-11-04 19:20:00'),
    ('C1005', 'Nisha Rao',    'nisha.rao@example.com',    'SILVER', TIMESTAMP '2025-11-05 09:30:00');
