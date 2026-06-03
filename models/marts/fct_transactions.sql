{{ config(materialized='incremental', unique_key='transaction_id', cluster_by=['transaction_date']) }}

WITH base AS (
    SELECT * FROM {{ ref('int_flagged_transactions') }}
)
SELECT
    {{ dbt_utils.generate_surrogate_key(['sender_account', 'transaction_step', 'amount']) }} AS transaction_id,
    transaction_step, transaction_type, amount,
    sender_account, sender_old_balance, sender_new_balance,
    receiver_account, receiver_old_balance, receiver_new_balance,
    is_fraud, is_flagged_fraud,
    rule_large_transfer, rule_account_drained, rule_large_cashout, rule_receiver_no_change,
    risk_score, risk_segment, transaction_timestamp, transaction_date
FROM base
{% if is_incremental() %}
    WHERE transaction_date > (SELECT MAX(transaction_date) FROM {{ this }})
{% endif %}
