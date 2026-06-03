WITH source AS (
    SELECT *
    FROM {{ source('raw', 'raw_transactions') }}
),
cleaned AS (
    SELECT step AS transaction_step,
        UPPER(type) AS transaction_type,
        ROUND(amount, 2) AS amount,
        nameOrig AS sender_account,
        ROUND(oldbalanceOrg, 2) AS sender_old_balance,
        ROUND(newbalanceOrig, 2) AS sender_new_balance,
        nameDest AS receiver_account,
        ROUND(oldbalanceDest, 2) AS receiver_old_balance,
        ROUND(newbalanceDest, 2) AS receiver_new_balance,
        CASE WHEN isFraud = 1 THEN TRUE ELSE FALSE END AS is_fraud,
        CASE WHEN isFlaggedFraud = 1 THEN TRUE ELSE FALSE END AS is_flagged_fraud,
        DATEADD('hour', step, '2024-01-01') AS transaction_timestamp,
        DATE(DATEADD('hour', step, '2024-01-01')) AS transaction_date
    FROM source
    WHERE amount > 0 AND type IS NOT NULL
)
SELECT * FROM cleaned
