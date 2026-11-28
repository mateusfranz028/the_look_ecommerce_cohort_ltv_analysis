CREATE TABLE orders (
	order_id BIGINT,
	user_id BIGINT,
	status VARCHAR(50),
	gender VARCHAR(20),
	created_at TIMESTAMPTZ,
	returned_at TIMESTAMPTZ,
	shipped_at TIMESTAMPTZ,
	delivered_at TIMESTAMPTZ,
	num_of_item VARCHAR(50)
);



COPY
	orders
FROM
	'C:\Users\Public\Documents\Projeto 7\orders.csv'
WITH (
	FORMAT csv,
	HEADER true,
	DELIMITER ','
);



SELECT
	status,
COUNT (*) AS total_orders	
FROM
	orders
GROUP BY
	status



SELECT 
    user_id,
    MIN(created_at) AS first_purchase_date
FROM orders
WHERE status NOT IN ('Cancelled', 'Returned')
GROUP BY user_id;




SELECT
	user_id,
	DATE_TRUNC('month', MIN(created_at)) AS cohort_month
FROM
	orders
WHERE
	status NOT IN ('Cancelled', 'Returned')
GROUP BY
	user_id;



WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', MIN(created_at)) AS cohort_month
    FROM
        orders
    WHERE
        status NOT IN ('Cancelled', 'Returned')
    GROUP BY
        user_id
)
SELECT
    c.user_id,
    c.cohort_month,
    DATE_TRUNC('month', o.created_at) AS order_month,
    o.order_id
FROM
    orders o
JOIN
    user_cohort c ON o.user_id = c.user_id
WHERE
    o.status NOT IN ('Cancelled', 'Returned');




WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', MIN(created_at)) AS cohort_month
    FROM orders
    WHERE status NOT IN ('Cancelled', 'Returned')
    GROUP BY user_id
),
order_activities AS (
    SELECT
        c.user_id,
        c.cohort_month,
        DATE_TRUNC('month', o.created_at) AS order_month,
        -- Calcula a diferença em meses entre a compra e a entrada do cliente
        (EXTRACT(YEAR FROM DATE_TRUNC('month', o.created_at)) - EXTRACT(YEAR FROM c.cohort_month)) * 12 +
        (EXTRACT(MONTH FROM DATE_TRUNC('month', o.created_at)) - EXTRACT(MONTH FROM c.cohort_month)) AS month_number
    FROM orders o
    JOIN user_cohort c ON o.user_id = c.user_id
    WHERE o.status NOT IN ('Cancelled', 'Returned')
)
SELECT
    cohort_month,
    month_number,
    COUNT(DISTINCT user_id) AS active_users
FROM order_activities
GROUP BY cohort_month, month_number
ORDER BY cohort_month, month_number;



CREATE TABLE order_items (
    id BIGINT,
    order_id BIGINT,
    user_id BIGINT,
    product_id BIGINT,
    inventory_item_id BIGINT,
    status VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE,
    shipped_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    returned_at TIMESTAMP WITH TIME ZONE,
    sale_price NUMERIC(10, 2)
);






COPY order_items
FROM 'C:\Users\Public\Documents\Projeto 7\order_items.csv'
WITH (
    FORMAT csv,
    HEADER true,
    DELIMITER ','
);




CREATE TABLE analytics_cohort_ltv AS
WITH user_cohort AS (
    -- 1. Define o mês da primeira compra válida (Safra) de cada cliente
    SELECT
        user_id,
        DATE_TRUNC('month', MIN(created_at))::DATE AS cohort_month
    FROM orders
    WHERE status NOT IN ('Cancelled', 'Returned')
    GROUP BY user_id
),
cohort_sizes AS (
    -- 2. Conta quantos clientes entraram em cada safra (Mês 0)
    SELECT
        cohort_month,
        COUNT(DISTINCT user_id) AS cohort_size
    FROM user_cohort
    GROUP BY cohort_month
),
order_revenue AS (
    -- 3. Soma a receita líquida por pedido (ignorando itens cancelados/devolvidos)
    SELECT
        order_id,
        SUM(sale_price) AS total_revenue
    FROM order_items
    WHERE status NOT IN ('Cancelled', 'Returned')
    GROUP BY order_id
),
cohort_activities AS (
    -- 4. Cruza pedidos válidos, safras e receita, calculando o índice do mês
    SELECT
        c.cohort_month,
        (EXTRACT(YEAR FROM DATE_TRUNC('month', o.created_at)) - EXTRACT(YEAR FROM c.cohort_month)) * 12 +
        (EXTRACT(MONTH FROM DATE_TRUNC('month', o.created_at)) - EXTRACT(MONTH FROM c.cohort_month)) AS month_number,
        COUNT(DISTINCT o.user_id) AS active_users,
        COALESCE(SUM(r.total_revenue), 0) AS monthly_revenue
    FROM orders o
    JOIN user_cohort c ON o.user_id = c.user_id
    LEFT JOIN order_revenue r ON o.order_id = r.order_id
    WHERE o.status NOT IN ('Cancelled', 'Returned')
    GROUP BY c.cohort_month, month_number
)
-- 5. Consolida métricas finais de Retenção e LTV Acumulado por safra
SELECT
    a.cohort_month,
    s.cohort_size,
    a.month_number,
    a.active_users,
    ROUND((a.active_users::NUMERIC / s.cohort_size) * 100, 2) AS retention_rate_pct,
    a.monthly_revenue,
    SUM(a.monthly_revenue) OVER (
        PARTITION BY a.cohort_month 
        ORDER BY a.month_number
    ) AS cumulative_revenue,
    ROUND(
        SUM(a.monthly_revenue) OVER (
            PARTITION BY a.cohort_month 
            ORDER BY a.month_number
        ) / s.cohort_size, 
    2) AS cumulative_ltv
FROM cohort_activities a
JOIN cohort_sizes s ON a.cohort_month = s.cohort_month
ORDER BY a.cohort_month, a.month_number;






SELECT * FROM analytics_cohort_ltv LIMIT 20

