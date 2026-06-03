WITH transactions AS (
    SELECT * FROM {{ ref('int_flagged_transactions') }}
),
customer_stats AS (
    SELECT sender_account AS account_id,
        COUNT(*) AS total_transactions,
        ROUND(SUM(amount), 2) AS total_amount_sent,
        ROUND(AVG(amount), 2) AS avg_transaction_amount,
        MAX(transaction_date) AS last_transaction_date,
        SUM(CASE WHEN is_fraud THEN 1 ELSE 0 END) AS fraud_count,
        MAX(risk_score) AS max_risk_score
    FROM transactions
    GROUP BY sender_account
),
final AS (
    SELECT account_id, total_transactions, total_amount_sent, avg_transaction_amount,
        last_transaction_date, fraud_count, max_risk_score,
        CASE WHEN max_risk_score >= 2 THEN 'HIGH RISK' WHEN max_risk_score = 1 THEN 'MEDIUM RISK' ELSE 'LOW RISK' END AS customer_risk_category
    FROM customer_stats
)
SELECT * FROM final
