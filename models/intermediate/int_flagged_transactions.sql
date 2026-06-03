WITH base AS (
    SELECT * FROM {{ ref('stg_transactions') }}
),
fraud_logic AS (
    SELECT *,
        CASE WHEN transaction_type = 'TRANSFER' AND amount > 200000 THEN TRUE ELSE FALSE END AS rule_large_transfer,
        CASE WHEN sender_new_balance = 0 AND sender_old_balance > 0 THEN TRUE ELSE FALSE END AS rule_account_drained,
        CASE WHEN transaction_type = 'CASH_OUT' AND amount > 100000 THEN TRUE ELSE FALSE END AS rule_large_cashout,
        CASE WHEN transaction_type = 'TRANSFER' AND receiver_new_balance = receiver_old_balance AND amount > 0 THEN TRUE ELSE FALSE END AS rule_receiver_no_change,
        (
            CASE WHEN transaction_type = 'TRANSFER' AND amount > 200000 THEN 1 ELSE 0 END +
            CASE WHEN sender_new_balance = 0 AND sender_old_balance > 0 THEN 1 ELSE 0 END +
            CASE WHEN transaction_type = 'CASH_OUT' AND amount > 100000 THEN 1 ELSE 0 END +
            CASE WHEN transaction_type = 'TRANSFER' AND receiver_new_balance = receiver_old_balance AND amount > 0 THEN 1 ELSE 0 END
        ) AS risk_score
    FROM base
),
final AS (
    SELECT *,
        CASE WHEN risk_score >= 2 THEN 'HIGH' WHEN risk_score = 1 THEN 'MEDIUM' ELSE 'LOW' END AS risk_segment
    FROM fraud_logic
)
SELECT * FROM final
