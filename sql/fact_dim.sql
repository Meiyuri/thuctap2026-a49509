SELECT * FROM masked_data.item
SELECT * FROM v_pbi_dim_product 
SELECT * FROM masked_data.invoice
-- total_amount trong id là đã trừ đi discount (giá tiền của 1 sản phẩm x số lượng)
-- total_amount trong i là đã trừ đi discount (giá tiền của cả đơn)
-- và total_amount = actual_amount nếu sale_channel = tại cửa hàng
-- total_item_amount trong i là chưa trừ đi discount

-- [DONE] fact_sales_line
SELECT count(*) FROM masked_data.invoice_detail 
--------------------------------------------------------------------------------------------------------------------
CREATE VIEW fact_sales_line AS 
SELECT detail_key, id.invoice_id, i.invoice_number, i.invoice_type::NUMERIC, i.invoice_date::DATE, i.invoice_date::TIME AS invoice_time, 
	i.customer_id, i.branch_code, i.sale_channel, id.item_code AS sku, id.quantity::NUMERIC, 
	id.unit_price::NUMERIC, id.discount_amount::NUMERIC, id.total_amount::NUMERIC, i.actual_amount::NUMERIC,
	CASE 
		WHEN id.quantity::NUMERIC < 0.0 THEN 1
		ELSE 0
	END AS is_return,
	CASE 
		WHEN id.unit_price::NUMERIC = 0.0 THEN 1 ELSE 0
	END AS is_0dong	
FROM masked_data.invoice_detail id
LEFT JOIN masked_data.invoice i
ON id.invoice_id = i.invoice_id
WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
ORDER BY id.invoice_id
--------------------------------------------------------------------------------------------------------------------

SELECT sku, product_name, quantity, unit_price, id.discount_amount, id.total_amount, actual_amount
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id 
LEFT JOIN masked_data.sku s ON id.item_code = s.sku 
WHERE id.unit_price::NUMERIC = 0.0

-- [DONE] fact_invoice 
--------------------------------------------------------------------------------------------------------------------
CREATE OR REPLACE VIEW fact_invoice AS
SELECT i.invoice_id, i.invoice_number, i.invoice_type, i.invoice_date::DATE, i.invoice_date::TIME AS invoice_time,
	i.branch_code, i.sale_channel,
	CASE 
		WHEN i.customer_id IS NOT NULL THEN i.customer_id
		ELSE 'guest'
	END AS customer_id,	
	i.total_item_amount::NUMERIC, i.discount_amount::NUMERIC, i.actual_amount::NUMERIC,
	CASE 
		 WHEN c.member_level_name IS NOT NULL THEN 1 ELSE 0
	END	AS is_member, i.payment_status, i.payment_status_label 
FROM masked_data.invoice i
LEFT JOIN masked_data.customer c
ON i.customer_id = c.customer_id
WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'

--------------------------------------------------------------------------------------------------------------------
SELECT MAX(invoice_date::DATE) FROM masked_data.invoice
SELECT MIN(invoice_date::DATE) FROM masked_data.invoice

-- [DONE] dim_date
CREATE OR REPLACE VIEW dim_date AS
SELECT
    d::DATE AS date_key,

    EXTRACT(YEAR FROM d)::INT AS year,
    EXTRACT(QUARTER FROM d)::INT AS quarter,
    EXTRACT(MONTH FROM d)::INT AS month,

    TO_CHAR(d, 'TMMonth') AS month_name,
    TO_CHAR(d, 'YYYY-MM') AS year_month,

    EXTRACT(DAY FROM d)::INT AS day,

    -- Thứ trong tuần: 1 = Thứ 2, 7 = Chủ nhật
    EXTRACT(ISODOW FROM d)::INT AS weekday_num,

    TO_CHAR(d, 'TMDay') AS weekday_name,

    -- Tuần trong năm
    EXTRACT(WEEK FROM d)::INT AS week_num,

    -- Cuối tuần
    CASE
        WHEN EXTRACT(ISODOW FROM d) IN (6, 7)
        THEN TRUE
        ELSE FALSE
    END AS is_weekend

FROM GENERATE_SERIES(
    '2024-05-03'::DATE,
    '2026-11-30'::DATE,
    INTERVAL '1 day'
) AS d

-- [DONE] dim_store 
-- k trùng khóa chính

CREATE OR REPLACE VIEW dim_store AS 
SELECT location_code, location_name, channel,
	CASE 
		WHEN area IS NULL THEN 'Không xác định' 
		WHEN area IN ('Shopee', 'Lazada', 'Web', 'Tiktok') THEN 'Online'
		WHEN area = 'WS' THEN 'Wholesales'
		ELSE area
	END AS area, 
	CASE 
		WHEN door_type = 'WS' THEN 'Wholesales'
		WHEN door_type IS NULL THEN 'Không xác định'
		ELSE door_type
	END AS door_type, 
	CASE 
		WHEN status IS NULL THEN 'Non-sale'  -- Những mã này đều là mã nội bộ
		ELSE status
	END AS status
FROM masked_data.branch b

-- Mã CH111 là mã cho event (1 mã ứng với nhiều branch_code)
SELECT DISTINCT i.branch_code, COUNT(*) AS so_don
FROM masked_data.invoice i
LEFT JOIN masked_data.branch b 
    ON TRIM(UPPER(i.branch_code)) = TRIM(UPPER(b.location_code))
WHERE b.location_code IS NULL
GROUP BY i.branch_code;

-- Mã CH111 k có trong branch, kiểm tra thời điểm phát sinh đơn thì đây là mã sự kiện,
-- điểm bán thay đổi theo sự kiện 
-- --> thêm mã CH111 vào branch, đặt là Sự kiện
SELECT branch_name,
    DATE_TRUNC('month', invoice_date::DATE)::DATE AS thang, 
    COUNT(invoice_id) AS so_luong_don,
    SUM(actual_amount::NUMERIC) AS tong_doanh_thu
FROM masked_data.invoice
WHERE TRIM(UPPER(branch_code)) = 'CH111'
  AND is_revenue_valid = 'true'
  AND is_cancelled = 'false'
GROUP BY branch_name, DATE_TRUNC('month', invoice_date::DATE)
ORDER BY thang;

SELECT * FROM dim_store
WHERE area = 'Không xác định'

-- [DONE] dim_product
CREATE OR REPLACE VIEW dim_product AS 
SELECT 
	CASE 
		WHEN sku = 'Vcmomy' THEN 'VCMOMY' ELSE sku -- VCMOMY trong invoice_details = Vcmomy trong sku, item => đổi bên sku thành VCMOMY 
	END AS sku, 
	sku_name, item_no, product_name, group_cat, category, subcat, 
	gender, size_name, color_name, season, group_brand, 
	CASE 
		WHEN (sku_name LIKE '%Rabity%' OR product_name LIKE '%Rabity%' OR group_brand = 'Rabity') THEN 'Thương hiệu riêng'
		WHEN (group_brand IN ('Disney', 'Elle', 'WR')) THEN 'Bản quyền nhân vật'
		WHEN licenses IS NULL THEN '(blank)'
		ELSE licenses
	END AS licenses	
FROM masked_data.sku s
LEFT JOIN masked_data.item i
ON s.item_no = i.item
WHERE sku_name <> '0'

-- [DONE] dim_customer

CREATE OR REPLACE VIEW dim_customer AS
WITH customer_clean AS (
    SELECT * FROM (
        SELECT *,
            ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY
            	CASE
                    WHEN member_level_id IS NOT NULL 
                    AND member_level_id <> '00000000-0000-0000-0000-000000000000'
                    THEN 1 ELSE 0
                END DESC,
                ingested_at DESC
            ) AS rn
        FROM masked_data.customer
        WHERE customer_id IS NOT NULL
    ) t
    WHERE rn = 1
)
SELECT DISTINCT(c.customer_id), c.customer_code, 
	CASE 
		WHEN c.member_level_name IS NULL THEN 'Chưa xếp hạng' 
		ELSE c.member_level_name
	END AS member_level_name,
	c.gender, is_inactive, 
	CASE 
		WHEN v.total_point IS NULL THEN 0 ELSE v.total_point::NUMERIC
	END AS total_point,	
	CASE 
		WHEN v.num_order IS NULL THEN 0 ELSE v.num_order
	END AS num_order, 
	total_cost, first_day, last_day, v.r_score, v.f_score, v.m_score,
	CASE 
		WHEN v.num_order = 1 THEN '1 lần'
        WHEN v.num_order = 2 THEN '2 lần'
        WHEN v.num_order = 3 THEN '3 lần'
        WHEN v.num_order = 4 THEN '4 lần'
        WHEN v.num_order >= 5 THEN '>= 5 lần'
	END AS group_num_order	
FROM customer_clean c
LEFT JOIN masked_data.customer_points cp ON c.customer_id = cp.customer_id
LEFT JOIN view_customer_summary v
ON c.customer_id = v.customer_id


SELECT * FROM dim_customer 
