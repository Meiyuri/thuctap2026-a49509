-- 1-4. ĐỐI CHIẾU DASH 1 (Tháng 5/2025 & YoY Tháng 5/2024)
WITH monthly_kpi AS (
    SELECT 
        DATE_TRUNC('month', f.invoice_date)::date AS thang,
        SUM(f.actual_amount) AS doanh_thu_thuan, 
        COUNT(DISTINCT f.invoice_id) AS so_hoa_don
    FROM public.fact_invoice f
    WHERE f.invoice_type <> '553'
      AND f.invoice_date IN (
          SELECT date_key FROM dim_date 
          WHERE (year = 2025 AND month = 5) OR (year = 2024 AND month = 5)
      )
    GROUP BY 1
)
SELECT 
    thang,
    doanh_thu_thuan,
    so_hoa_don,
    ROUND(doanh_thu_thuan / NULLIF(so_hoa_don, 0), 0) AS aov
FROM monthly_kpi
ORDER BY thang;

-- %YoY Doanh thu
SELECT (11790153486.0 - 8147390537.0)/8147390537.0 * 100

-- 4. ĐỐI CHIẾU DASH 2 (Doanh thu Miền Bắc Năm 2025)
SELECT 
    s.area,
    SUM(inv.actual_amount) AS doanh_thu_thuan
FROM (
    SELECT invoice_id, branch_code, invoice_date, actual_amount
    FROM fact_invoice
    WHERE invoice_type <> '553'
      AND EXTRACT(YEAR FROM invoice_date) = 2025
) inv
JOIN public.dim_store s ON inv.branch_code = s.location_code
WHERE s.area = 'North'
GROUP BY s.area;

-- 5. Chênh lệch DT MoM của PB – Online Hà Nội (5/2025)
WITH store_monthly AS (
    SELECT 
        DATE_TRUNC('month', f.invoice_date)::date AS thang,
        SUM(f.actual_amount) AS doanh_thu 
    FROM (
        SELECT invoice_id, branch_code, invoice_date, actual_amount
        FROM public.fact_invoice
        WHERE invoice_type <> '553'
          AND EXTRACT(YEAR FROM invoice_date) = 2025
          AND EXTRACT(MONTH FROM invoice_date) IN (4, 5)
    ) f
    JOIN public.dim_store s ON f.branch_code = s.location_code
    WHERE s.location_name = 'PB - Online Hà Nội'
    GROUP BY 1
)
SELECT 
    MAX(CASE WHEN EXTRACT(MONTH FROM thang) = 5 THEN doanh_thu END) AS dt_thang_5,
    MAX(CASE WHEN EXTRACT(MONTH FROM thang) = 4 THEN doanh_thu END) AS dt_thang_4,
    MAX(CASE WHEN EXTRACT(MONTH FROM thang) = 5 THEN doanh_thu END) 
      - MAX(CASE WHEN EXTRACT(MONTH FROM thang) = 4 THEN doanh_thu END) AS chenh_lech_dt_mom
FROM store_monthly;

-- 6. Doanh thu lũy kế năm PN - Sense City Phạm Văn Đồng
SELECT 
    s.location_name,
    SUM(inv.actual_amount) AS doanh_thu_ytd_t8_2025
FROM (
    SELECT invoice_id, branch_code, invoice_date, actual_amount
    FROM public.fact_invoice
    WHERE invoice_type <> '553'
      AND invoice_date >= '2025-01-01'
      AND invoice_date <= '2025-08-31'
) inv
JOIN public.dim_store s ON inv.branch_code = s.location_code
WHERE s.location_name = 'PN - Sense City Phạm Văn Đồng'
GROUP BY s.location_name;

-- 7. ĐỐI CHIẾU DASH 3 (Ngành hàng Bottom & SKU 941.017 - Năm 2025, Bé gái, Fall-Winter)
WITH a AS (
	SELECT 
	    invoice_id, p.group_cat,
	    MAX(f.actual_amount) AS actual_amount 
	FROM public.fact_sales_line f
	JOIN public.dim_product p ON f.sku = p.sku
	WHERE f.invoice_type <> 553
	  AND EXTRACT(YEAR FROM f.invoice_date) = 2025
	  AND p.gender = 'Bé gái'
	  AND p.season = 'Fall - Winter'
	  AND p.group_cat = '02. Bottom (quần & chân váy)'
	  AND p.licenses IN ('Bản quyền nhân vật', 'Thương hiệu riêng')
	GROUP BY invoice_id, p.group_cat
)
SELECT
    group_cat,
    SUM(actual_amount) AS dt_thuan_theo_sp
FROM a
GROUP BY group_cat;

-- 8. Số lượng bán & Doanh thu SKU Quần jean dài bé gái - 941.017 (Năm 2025):
WITH invoice_revenue AS (
    SELECT
        f.invoice_id,
        MAX(f.actual_amount) AS actual_amount
    FROM public.fact_sales_line f
    WHERE f.invoice_type <> 553
      AND EXTRACT(YEAR FROM f.invoice_date) = 2025
      AND f.invoice_id IN (
          SELECT DISTINCT f2.invoice_id
          FROM public.fact_sales_line f2
          JOIN public.dim_product p2
              ON f2.sku = p2.sku
          WHERE f2.invoice_type <> 553
            AND EXTRACT(YEAR FROM f2.invoice_date) = 2025
            AND p2.product_name = 'Quần jean dài bé gái - 941.017'
      )
    GROUP BY f.invoice_id
),
product_quantity AS (
    SELECT
        p.product_name,
        SUM(f.quantity) AS sl_ban
    FROM public.fact_sales_line f
    JOIN public.dim_product p
        ON f.sku = p.sku
    WHERE f.invoice_type <> 553
      AND EXTRACT(YEAR FROM f.invoice_date) = 2025
      AND p.product_name = 'Quần jean dài bé gái - 941.017'
    GROUP BY p.product_name
)
SELECT
    q.product_name,
    q.sl_ban,
    (SELECT SUM(actual_amount) FROM invoice_revenue) AS doanh_thu_hoa_don_chua_san_pham
FROM product_quantity q;

-- 9. ĐỐI CHIẾU DASH 4 (Tỷ lệ khách quay lại Năm 2025)
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(DISTINCT invoice_id) AS num_order
    FROM public.fact_invoice
    WHERE invoice_type <> '553'
        AND EXTRACT(YEAR FROM invoice_date) = 2025
        AND customer_id IS NOT NULL
        AND customer_id <> 'guest'
    GROUP BY customer_id
)

SELECT
    COUNT(*) FILTER (WHERE num_order >= 2)::numeric
    / NULLIF(COUNT(*), 0) * 100 AS ty_le_khach_quay_lai
FROM customer_orders;

-- 10. Tỷ lệ giữ chân khách hàng (2025-01) tại tháng thứ 1 và tháng thứ 3
WITH customer_activity AS (
    SELECT DISTINCT
        f.customer_id,
        TO_CHAR(c.first_day, 'YYYY-MM') AS cohort_month,
        (EXTRACT(YEAR FROM f.invoice_date) - EXTRACT(YEAR FROM c.first_day)) * 12
        + (EXTRACT(MONTH FROM f.invoice_date) - EXTRACT(MONTH FROM c.first_day)) AS month_index
    FROM public.fact_sales_line f
    JOIN public.dim_customer c ON f.customer_id = c.customer_id
    WHERE f.invoice_type <> 553
      AND f.customer_id <> 'guest'
      AND TO_CHAR(c.first_day, 'YYYY-MM') = '2025-01'
),
cohort_size AS (
    SELECT COUNT(DISTINCT customer_id) AS base_customers
    FROM customer_activity
    WHERE month_index = 0
)
SELECT 
    ca.cohort_month,
    ca.month_index,
    COUNT(DISTINCT ca.customer_id) AS so_khach_quay_lai,
    cs.base_customers AS quy_mo_cohort_goc,
    ROUND(COUNT(DISTINCT ca.customer_id)::numeric / NULLIF(cs.base_customers, 0) * 100, 2) AS ty_le_retention_pct
FROM customer_activity ca
CROSS JOIN cohort_size cs
WHERE ca.month_index IN (0, 1, 3)
GROUP BY ca.cohort_month, ca.month_index, cs.base_customers
ORDER BY ca.month_index;
