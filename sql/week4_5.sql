
/* >>> DATA PROFILING VIEW_SALES_LINE <<< */

-- Check xem total_amount có đúng công thức không
/* Hầu hết đều đúng với công thức này, có vài dòng (số lượng nhỏ) không đúng vì chứa null (ở quantity, hoặc unit_price) 
 * và total_amount ở những dòng này có hiện giá khác nhau
*/
with a as (
	select product_name, ABS(quantity::numeric) as quantity, unit_price::numeric,
		discount_amount::numeric, abs(total_amount::numeric) as total_amount,
		(abs(quantity::NUMERIC*unit_price::NUMERIC) - abs(discount_amount::numeric)) as check_a
	from masked_data.invoice_detail
	order by invoice_id
), b as (
	select *, case when total_amount = check_a then 0 else 1 end as he
	from a
)
select * 
from b
where he = 1 
and quantity is not null

-- Tìm hiểu nguyên nhân: 
-- quantity null vì "Khách không lấy tiền thừa"
-- Còn lại 4 dòng discount_amount = 2, total_amount = 1 không rõ lý do
select * from view_sales_line
where quantity is null

-- Check % thiếu
SELECT 
    ROUND(COUNT(*) FILTER (WHERE sales_date IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_sales_date,
    ROUND(COUNT(*) FILTER (WHERE branch_code IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_branch_code,
    ROUND(COUNT(*) FILTER (WHERE branch_name IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_branch_name,
    ROUND(COUNT(*) FILTER (WHERE sale_channel IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_sale_channel,
    ROUND(COUNT(*) FILTER (WHERE customer_id IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_customer_id,
    ROUND(COUNT(*) FILTER (WHERE sku IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_sku,
    ROUND(COUNT(*) FILTER (WHERE item_no IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_item_no,
    ROUND(COUNT(*) FILTER (WHERE group_cat IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_group_cat,
    ROUND(COUNT(*) FILTER (WHERE product_name IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_product_name,
    ROUND(COUNT(*) FILTER (WHERE size_code IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_size_code,
    ROUND(COUNT(*) FILTER (WHERE size_name IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_size_name,
    ROUND(COUNT(*) FILTER (WHERE quantity IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_quantity,
    ROUND(COUNT(*) FILTER (WHERE line_revenue IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_line_revenue
FROM view_sales_line;

-- 1. Top 5 Kênh bán hàng
SELECT sale_channel, COUNT(*) AS so_luong 
FROM view_sales_line 
GROUP BY sale_channel 
ORDER BY so_luong DESC LIMIT 5;

-- 2. Top 5 Cửa hàng (Branch)
SELECT branch_name, COUNT(*) AS so_luong 
FROM view_sales_line 
GROUP BY branch_name 
ORDER BY so_luong DESC LIMIT 5;

-- 3. Top 5 Nhóm ngành hàng (Group Category)
SELECT group_cat, COUNT(*) AS so_luong 
FROM view_sales_line 
GROUP BY group_cat 
ORDER BY so_luong DESC LIMIT 5;

-- 4. Top 5 Sản phẩm xuất hiện nhiều nhất
SELECT product_name, COUNT(*) AS so_luong 
FROM view_sales_line 
GROUP BY product_name 
ORDER BY so_luong DESC LIMIT 5;

-- 5. Top 5 Size được mua nhiều nhất
SELECT size_name, COUNT(*) AS so_luong 
FROM view_sales_line 
GROUP BY size_name 
ORDER BY so_luong DESC LIMIT 5;

-- Top 5 dòng có số lượng (quantity) lớn nhất
SELECT sales_date, branch_name, product_name, quantity 
FROM view_sales_line 
where quantity is not null
ORDER BY quantity DESC LIMIT 5;

-- Top 5 dòng có doanh thu (line_revenue) cao nhất
SELECT sales_date, branch_name, product_name, line_revenue 
FROM view_sales_line 
ORDER BY line_revenue DESC LIMIT 5;

/* >>> DATA PROFILING VIEW_CUSTOMER_SUMMARY <<< */

select min(total_cost), max(total_cost)
from view_customer_summary

SELECT 
    ROUND(COUNT(*) FILTER (WHERE customer_id IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_customer_id,
    ROUND(COUNT(*) FILTER (WHERE member_level_name IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_member_level_name,
    ROUND(COUNT(*) FILTER (WHERE total_point IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_total_point,
    ROUND(COUNT(*) FILTER (WHERE num_order IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_num_order,
    ROUND(COUNT(*) FILTER (WHERE total_cost IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_total_cost,
    ROUND(COUNT(*) FILTER (WHERE first_day IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_first_day,
    ROUND(COUNT(*) FILTER (WHERE last_day IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_last_day
FROM view_customer_summary;

-- Top 5 Hạng thành viên phổ biến nhất
SELECT member_level_name, COUNT(*) AS so_luong_khach
FROM view_customer_summary
GROUP BY member_level_name
ORDER BY so_luong_khach DESC LIMIT 5;

-- Top 5 khách có Điểm tích lũy cao nhất
SELECT customer_id, member_level_name, total_point
FROM view_customer_summary
ORDER BY total_point DESC NULLS LAST LIMIT 5;

-- Top 5 khách mua Nhiều đơn hàng nhất
SELECT customer_id, member_level_name, num_order
FROM view_customer_summary
ORDER BY num_order DESC LIMIT 5;

-- Top 5 khách Chi tiêu nhiều tiền nhất (Top Spenders)
SELECT customer_id, member_level_name, total_cost
FROM view_customer_summary
ORDER BY total_cost DESC NULLS LAST LIMIT 5;

-- Top 5 ngày phát sinh giao dịch đầu tiên sớm nhất (Khách lâu năm)
SELECT customer_id, first_day
FROM view_customer_summary
WHERE first_day IS NOT NULL
ORDER BY first_day ASC LIMIT 5;

-- Top 5 ngày mua hàng gần đây nhất (Khách mới giao dịch gần đây)
SELECT customer_id, last_day
FROM view_customer_summary
WHERE last_day IS NOT NULL
ORDER BY last_day DESC LIMIT 5;

/* >>> DATA PROFILING VIEW_DAILY_SALES <<< */
SELECT 
    ROUND(COUNT(*) FILTER (WHERE sales_date IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_sales_date,
    ROUND(COUNT(*) FILTER (WHERE branch_id IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_branch_id,
    ROUND(COUNT(*) FILTER (WHERE branch_name IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_branch_name,
    ROUND(COUNT(*) FILTER (WHERE total_revenue IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_total_revenue,
    ROUND(COUNT(*) FILTER (WHERE num_invoices IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_num_invoices,
    ROUND(COUNT(*) FILTER (WHERE num_customers IS NULL) * 100.0 / COUNT(*), 2) AS pct_null_num_customers
FROM view_daily_sales;

-- 1. Top 5 Điểm bán (Branch) xuất hiện nhiều nhất theo số ngày ghi nhận
SELECT branch_id, branch_name, COUNT(*) AS so_ngay_hoat_dong
FROM view_daily_sales
GROUP BY branch_id, branch_name
ORDER BY so_ngay_hoat_dong DESC
LIMIT 5;

-- 2. Top 5 Ngày có tổng doanh thu toàn hệ thống cao nhất
SELECT sales_date, SUM(total_revenue) AS tong_doanh_thu_ngay
FROM view_daily_sales
GROUP BY sales_date
ORDER BY tong_doanh_thu_ngay DESC
LIMIT 5;

-- 3. Top 5 Kỷ lục Doanh thu trong 1 ngày của 1 Cửa hàng (Highest Daily Revenue)
SELECT sales_date, branch_name, total_revenue
FROM view_daily_sales
ORDER BY total_revenue DESC NULLS LAST
LIMIT 5;

-- 4. Top 5 Kỷ lục Số lượng Hóa đơn trong 1 ngày của 1 Cửa hàng
SELECT sales_date, branch_name, num_invoices
FROM view_daily_sales
ORDER BY num_invoices DESC
LIMIT 5;

-- 5. Top 5 Kỷ lục Số lượng Khách hàng mua trong 1 ngày của 1 Cửa hàng
SELECT sales_date, branch_name, num_customers
FROM view_daily_sales
ORDER BY num_customers DESC
LIMIT 5;

/* >>> CHECKLIST 5 <<< */

-- SO SÁNH TỔNG DÒNG CHI TIẾT VS HEADER HÓA ĐƠN
WITH detail_summary AS (
    SELECT 
        invoice_id,
        SUM(COALESCE(quantity::NUMERIC * unit_price::NUMERIC, 0)) AS detail_total_before_discount,
        SUM(COALESCE(discount_amount::NUMERIC, 0)) AS detail_discount_amount,
        SUM(COALESCE(total_amount::NUMERIC, 0)) AS detail_total_after_discount
    FROM masked_data.invoice_detail
    GROUP BY invoice_id
)
SELECT i.invoice_id, i.invoice_number, i.invoice_type,
    i.total_amount::NUMERIC AS header_total_amount,
    i.actual_amount::NUMERIC AS header_actual_amount,
    d.detail_total_after_discount,    
    -- Chênh lệch Detail Total vs Invoice Total
    ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.total_amount::NUMERIC)), 2) AS diff_vs_header_total,    
    -- Chênh lệch Detail Total vs Invoice Actual
    ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.actual_amount::NUMERIC)), 2) AS diff_vs_header_actual
FROM masked_data.invoice i
LEFT JOIN detail_summary d ON i.invoice_id = d.invoice_id
WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
ORDER BY diff_vs_header_actual DESC;

-- 17424 đơn chênh lệch do sai công thức, actual_amount ở đây bằng total_item_amount trừ đi 2 lần discount
WITH detail_summary AS (
    SELECT 
        invoice_id,
        SUM(COALESCE(quantity::NUMERIC * unit_price::NUMERIC, 0)) AS detail_total_before_discount,
        SUM(COALESCE(discount_amount::NUMERIC, 0)) AS detail_discount_amount,
        SUM(COALESCE(total_amount::NUMERIC, 0)) AS detail_total_after_discount
    FROM masked_data.invoice_detail
    GROUP BY invoice_id
), b AS (
	SELECT i.invoice_id, i.invoice_number, i.invoice_type,
	    i.total_amount::NUMERIC, i.actual_amount::NUMERIC, detail_discount_amount,
	    d.detail_total_after_discount,    
	    -- Chênh lệch Detail Total vs Invoice Total
	    ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.total_amount::NUMERIC)), 2) AS diff_vs_total,    
	    -- Chênh lệch Detail Total vs Invoice Actual
	    ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.actual_amount::NUMERIC)), 2) AS diff_vs_actual
	FROM masked_data.invoice i
	LEFT JOIN detail_summary d ON i.invoice_id = d.invoice_id
	WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false' 
	AND ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.actual_amount::NUMERIC)), 2) <> 0
)	
SELECT COUNT(*)
FROM b
WHERE (total_amount - detail_discount_amount) = actual_amount

-- 17424 đơn chênh lệch do sai công thức, actual_amount ở đây bằng total_item_amount trừ đi 2 lần discount
-- Trong đó 16648 đơn có số tiền thực tế khách trả bằng total_amount, tức là khách không được giảm giá
WITH detail_summary AS (
    SELECT 
        invoice_id,
        SUM(COALESCE(quantity::NUMERIC * unit_price::NUMERIC, 0)) AS detail_total_before_discount,
        SUM(COALESCE(discount_amount::NUMERIC, 0)) AS detail_discount_amount,
        SUM(COALESCE(total_amount::NUMERIC, 0)) AS detail_total_after_discount
    FROM masked_data.invoice_detail
    GROUP BY invoice_id
), b AS (
	SELECT i.invoice_id, i.invoice_number, i.invoice_type,
	    i.total_amount::NUMERIC AS total_amount, 
	    i.actual_amount::NUMERIC AS actual_amount, 
	    i.discount_amount::NUMERIC AS invoice_discount_amount,
	    i.cash_amount::NUMERIC AS cash_amount,
        i.card_amount::NUMERIC AS card_amount,
	    d.detail_discount_amount,
        d.detail_total_after_discount,   
	    -- Chênh lệch Detail Total vs Invoice Total
	    ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.total_amount::NUMERIC)), 2) AS diff_vs_total,    
	    -- Chênh lệch Detail Total vs Invoice Actual
	    ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.actual_amount::NUMERIC)), 2) AS diff_vs_actual,
	    -- Tổng tiền thanh toán bằng tiền mặt và thẻ
        (COALESCE(i.cash_amount::NUMERIC, 0) + COALESCE(i.card_amount::NUMERIC, 0)) AS total_cash_card
	FROM masked_data.invoice i
	LEFT JOIN detail_summary d ON i.invoice_id = d.invoice_id
	WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false' 
	AND ROUND(ABS(ABS(d.detail_total_after_discount) - ABS(i.actual_amount::NUMERIC)), 2) <> 0
)	
SELECT COUNT(*),
	-- Số đơn lệch dính lỗi Double Discounting
    COUNT(*) FILTER (
        WHERE ABS((total_amount - detail_discount_amount) - actual_amount) < 1
    ) AS count_double_discount_bug,
    
    -- Số đơn KHẲNG ĐỊNH 100% LỖI ETL (Trừ lặp discount VÀ Tiền khách trả tại quầy = total_amount)
    COUNT(*) FILTER (
        WHERE ABS((total_amount - detail_discount_amount) - actual_amount) < 1
          AND ABS(total_cash_card - total_amount) < 1
    ) AS count_proven_etl_bug_with_cash_card
FROM b
WHERE (total_amount - detail_discount_amount) = actual_amount

-- Lọc bỏ 17k dòng trên để kiểm tra tiếp. Những đơn còn lại chênh lệch bao nhiêu? 
-- Có nhiều đơn chênh lệch theo số tròn (30k, 50k, 40k,...)
WITH a AS (
	SELECT invoice_id,
		SUM(discount_amount::NUMERIC) AS detail_discount_amount
	FROM masked_data.invoice_detail
	GROUP BY invoice_id 
), b AS (
	SELECT i.invoice_id,
        (i.total_amount::NUMERIC - i.actual_amount::NUMERIC) AS diff_amount
    FROM masked_data.invoice i
    JOIN a ON i.invoice_id = a.invoice_id
    WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
      -- Loại bỏ 17,424 đơn 
    AND ABS((i.total_amount::NUMERIC - a.detail_discount_amount) - i.actual_amount::NUMERIC) >= 1
)
SELECT diff_amount,
    COUNT(*) AS so_lan_xuat_hien
FROM b
GROUP BY diff_amount
ORDER BY so_lan_xuat_hien DESC

-- KH đang được giảm giá bao nhiêu phần trăm ở những đơn này.
-- Có 1932 đơn KH được giảm giá cố định ở tỷ lệ 0.8889 (8/9)
WITH a AS (
    SELECT invoice_id, SUM(COALESCE(discount_amount::NUMERIC, 0)) AS detail_discount_amount
    FROM masked_data.invoice_detail GROUP BY invoice_id
), b AS (
    SELECT 
        i.invoice_id,
        i.total_amount::NUMERIC AS total_amount,
        i.actual_amount::NUMERIC AS actual_amount
    FROM masked_data.invoice i
    JOIN a d ON i.invoice_id = d.invoice_id
    WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
    AND i.total_amount::NUMERIC <> i.actual_amount::NUMERIC
    AND ABS((i.total_amount::NUMERIC - d.detail_discount_amount) - i.actual_amount::NUMERIC) >= 1
)
SELECT 
    ROUND(actual_amount / NULLIF(total_amount, 0), 4) AS ty_le_thuc_thu,
    COUNT(*) AS so_lan_xuat_hien
FROM b
GROUP BY ROUND(actual_amount / NULLIF(total_amount, 0), 4)
ORDER BY so_lan_xuat_hien DESC
LIMIT 10;

-- 4007 đơn chênh lệch do giảm giá theo mệnh giá tròn (10k, 20k, 100k,...) trên total_amount
-- 1932 đơn chiết khấu theo tỷ lệ 8/9 (~0.8889). Có thể là chương trình ưu đãi đặc biệt hoặc giảm giá theo hạng thành viên
-- 1140 đơn còn lại chênh lệch chưa rõ nguyên nhân

WITH a AS (
    SELECT invoice_id, SUM(COALESCE(discount_amount::NUMERIC, 0)) AS detail_discount_amount
    FROM masked_data.invoice_detail GROUP BY invoice_id
),b AS (
    SELECT i.invoice_id,
        i.total_amount::NUMERIC AS total_amount, 
        i.actual_amount::NUMERIC AS actual_amount, 
        (i.total_amount::NUMERIC - i.actual_amount::NUMERIC) AS diff_amount,
        ROUND(i.actual_amount::NUMERIC / NULLIF(i.total_amount::NUMERIC, 0), 4) AS ratio
    FROM masked_data.invoice i
    JOIN a d ON i.invoice_id = d.invoice_id
    WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false' 
    AND i.total_amount::NUMERIC <> i.actual_amount::NUMERIC
    AND ABS((i.total_amount::NUMERIC - d.detail_discount_amount) - i.actual_amount::NUMERIC) >= 1
)
SELECT 
    CASE 
        WHEN ratio = 0.8889 THEN 'Chiết khấu theo tỷ lệ 8/9'
        WHEN diff_amount % 1000 = 0 THEN 'Voucher giảm giá tròn tiền'
        ELSE 'Chênh lệch khác'
    END AS nhom_nguyen_nhan,
    COUNT(*) AS so_luong_don,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS ty_le_pct
FROM b
GROUP BY 1
ORDER BY so_luong_don DESC

-- Check: sku xuất hiện ở hóa đơn nhưng k có trong bảng SKU: Có 4 mã và 1 NULL (15 dòng invoice_detail không có mã sku)
SELECT id.item_code, COUNT(DISTINCT id.invoice_id) AS num_inv,	
	SUM(id.total_amount::NUMERIC) AS total_revenue
FROM masked_data.invoice_detail id
LEFT JOIN masked_data.sku s ON id.item_code = s.sku
WHERE s.sku IS NULL
GROUP BY id.item_code
ORDER BY num_inv DESC

-- 3 mã 3 đơn khác nhau
SELECT * 
FROM masked_data.invoice i
JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id  
WHERE item_code IN ('67200425-TR-FREESIZE', '68100125-DE-27', '98300924-BA-26')

-- [không có] Sku có trong bảng sku nhưng không nối sang bảng item
SELECT 
    s.sku,
    s.item_no,
    COUNT(*) AS num_skus_affected
FROM masked_data.sku s
LEFT JOIN masked_data.item i ON s.item_no = i.item
WHERE i.item IS NULL
GROUP BY s.sku, s.item_no;

-- Những đơn có item_code = VCMOMY đều được dùng Tại cửa hàng (có NULL nhưng check điểm bán là Aeon Siêu thị Bình Dương)
WITH a AS (
	SELECT DISTINCT invoice_id	
	FROM masked_data.invoice_detail
	WHERE item_code = 'VCMOMY'
)
SELECT DISTINCT(i.branch_name)
FROM masked_data.invoice i
JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id 
JOIN a ON a.invoice_id = id.invoice_id
WHERE i.sale_channel IS NULL  

-- Tất cả đơn có item_code = 'VCMOMY' đều có mua kèm sản phẩm khác
WITH a AS (
	SELECT invoice_id, COUNT(*) AS num_inv, 
		COUNT(*) FILTER (WHERE item_code <> 'VCMOMY' OR item_code IS NULL) AS not_voucher
	FROM masked_data.invoice_detail
	WHERE invoice_id IN (
		SELECT DISTINCT(invoice_id)
		FROM masked_data.invoice_detail
		WHERE item_code = 'VCMOMY'
	)
	GROUP BY invoice_id
)
SELECT *
FROM a 
WHERE (num_inv - not_voucher) = 0

-- [Không có] Check hóa đơn thiếu thông tin cửa hàng
SELECT branch_id, branch_code, branch_name, COUNT(*) AS num_invoices,
    SUM(actual_amount::NUMERIC) AS total_actual_amount
FROM masked_data.invoice
WHERE branch_id IS NULL OR branch_code IS NULL OR branch_name IS NULL
GROUP BY branch_id, branch_code, branch_name

-- Kiểm tra mâu thuẫn 1-1 (1 branch_id lại dính với nhiều branch_code hoặc tên khác nhau)
-- Có 7 id liên kết với nhiều branch_name 
SELECT branch_id, COUNT(DISTINCT branch_code), COUNT(DISTINCT branch_name)
FROM masked_data.invoice
GROUP BY branch_id
HAVING COUNT(DISTINCT branch_code) > 1 OR COUNT(DISTINCT branch_name) > 1

-- Liệt kê
SELECT branch_id, branch_name, COUNT(*)
FROM masked_data.invoice 
WHERE branch_id IN (
	SELECT branch_id
	FROM masked_data.invoice
	GROUP BY branch_id
	HAVING COUNT(DISTINCT branch_code) > 1 OR COUNT(DISTINCT branch_name) > 1
)
GROUP BY branch_id, branch_name

/* >>> CHECKLIST 6 <<< */

SELECT 'invoice_detail' AS table_name, 'item_code' AS column_name, item_code AS raw_value, LENGTH(item_code) AS string_len, COUNT(*) AS occurrences
FROM masked_data.invoice_detail
WHERE item_code ~ '[^a-zA-Z0-9\-_]' OR item_code LIKE '% %' OR TRIM(item_code) <> item_code
GROUP BY item_code, LENGTH(item_code)

UNION ALL

SELECT 'sku' AS table_name, 'sku' AS column_name, sku AS raw_value, LENGTH(sku) AS string_len, COUNT(*) AS occurrences
FROM masked_data.sku
WHERE sku ~ '[^a-zA-Z0-9\-_]' OR sku LIKE '% %' OR TRIM(sku) <> sku
GROUP BY sku, LENGTH(sku)

UNION ALL

SELECT 'item' AS table_name, 'item' AS column_name, item AS raw_value, LENGTH(item) AS string_len, COUNT(*) AS occurrences
FROM masked_data.item
WHERE item ~ '[^a-zA-Z0-9\-_]' OR item LIKE '% %' OR TRIM(item) <> item
GROUP BY item, LENGTH(item)

ORDER BY table_name, occurrences DESC;

/* >>> CHECKLIST 7 <<< */
SELECT 
    COUNT(*) AS total_rows,
    
    -- Cột thông tin giao nhận
    ROUND(COUNT(*) FILTER (WHERE shipping_partner_name IS NULL OR TRIM(shipping_partner_name) = '') * 100.0 / COUNT(*), 2) AS pct_missing_shipping_partner,
    ROUND(COUNT(*) FILTER (WHERE delivery_date IS NULL) * 100.0 / COUNT(*), 2) AS pct_missing_delivery_date,
    
    -- Cột thông tin khách hàng
    ROUND(COUNT(*) FILTER (WHERE customer_id IS NULL OR TRIM(customer_id) = '') * 100.0 / COUNT(*), 2) AS pct_missing_customer_id,
    ROUND(COUNT(*) FILTER (WHERE member_level IS NULL OR TRIM(member_level) = '') * 100.0 / COUNT(*), 2) AS pct_missing_member_level,
    
    -- Cột giá vốn & tài chính
    ROUND(COUNT(*) FILTER (WHERE cost_amount IS NULL OR cost_amount::NUMERIC = 0) * 100.0 / COUNT(*), 2) AS pct_missing_or_zero_cost_amount,
    
    -- Cột nhân viên
    ROUND(COUNT(*) FILTER (WHERE sale_staff IS NULL OR TRIM(sale_staff) = '') * 100.0 / COUNT(*), 2) AS pct_missing_sale_staff
FROM masked_data.invoice;

SELECT 
    COUNT(*) AS total_rows,
    
    -- Cột thông tin giao nhận
    ROUND(COUNT(*) FILTER (WHERE shipping_partner_name IS NULL OR TRIM(shipping_partner_name) = '') * 100.0 / COUNT(*), 2) AS pct_missing_shipping_partner,
    ROUND(COUNT(*) FILTER (WHERE delivery_date IS NULL) * 100.0 / COUNT(*), 2) AS pct_missing_delivery_date,
    
    -- Cột thông tin khách hàng
    ROUND(COUNT(*) FILTER (WHERE customer_id IS NULL OR TRIM(customer_id) = '') * 100.0 / COUNT(*), 2) AS pct_missing_customer_id,
    ROUND(COUNT(*) FILTER (WHERE member_level IS NULL OR TRIM(member_level) = '') * 100.0 / COUNT(*), 2) AS pct_missing_member_level,
    
    -- Cột giá vốn & tài chính
    ROUND(COUNT(*) FILTER (WHERE cost_amount IS NULL OR cost_amount::NUMERIC = 0) * 100.0 / COUNT(*), 2) AS pct_missing_or_zero_cost_amount,
    
    -- Cột nhân viên
    ROUND(COUNT(*) FILTER (WHERE sale_staff IS NULL OR TRIM(sale_staff) = '') * 100.0 / COUNT(*), 2) AS pct_missing_sale_staff
FROM masked_data.invoice;

-- Kiểm tra giá trong danh mục Item
SELECT 
    COUNT(*) AS total_items,
    ROUND(COUNT(*) FILTER (WHERE unit_price IS NULL OR unit_price::NUMERIC = 0) * 100.0 / COUNT(*), 2) AS pct_missing_or_zero_price,
--    ROUND(COUNT(*) FILTER (WHERE cost_amount IS NULL OR cost_amount::NUMERIC = 0) * 100.0 / COUNT(*), 2) AS pct_missing_or_zero_cost
FROM masked_data.item;
SELECT * FROM masked_data.item

/* >>> CHECKLIST 8 <<< */

-- Trùng customer_id trong bảng customer: Có 9 id KH trùng lặp (2 dòng) 
SELECT customer_id, COUNT(*) AS num_rows
FROM masked_data.customer
GROUP BY customer_id 
HAVING COUNT(*) > 1
ORDER BY num_rows DESC

-- Chi tiết
SELECT * 
FROM masked_data.customer
WHERE customer_id IN (
	SELECT customer_id
	FROM masked_data.customer
	GROUP BY customer_id
	HAVING COUNT(*) > 1
)
ORDER BY customer_id

-- Check invoice_detail
SELECT invoice_id, item_code, quantity, unit_price, total_amount, 
    COUNT(*) AS num_duplicates
FROM masked_data.invoice_detail
GROUP BY invoice_id, item_code, quantity, unit_price, total_amount
HAVING COUNT(*) > 1
ORDER BY num_duplicates DESC

-- 492 dòng thuộc 465 hóa đơn có cùng 1 mã sản phẩm
WITH a AS (
	SELECT invoice_id, item_code, 
	    COUNT(*) AS num_lines,
	    SUM(quantity::NUMERIC) AS total_quantity,
	    SUM(total_amount::NUMERIC) AS total_line_revenue
	FROM masked_data.invoice_detail
	GROUP BY invoice_id, item_code
	HAVING COUNT(*) > 1
	ORDER BY item_code 
)
SELECT COUNT(*), COUNT(DISTINCT(invoice_id)) FROM a

-- Trùng hóa đơn: có 1 invoice_number
SELECT invoice_number, 
    COUNT(*) AS num_occurrences,
    COUNT(DISTINCT invoice_id) AS num_distinct_ids
FROM masked_data.invoice
GROUP BY invoice_number
HAVING COUNT(*) > 1

-- Trong 2 đơn trùng nhau, mã đơn 1e09b44f-ec9f-42df-9a4f-dc993f56785b khớp với đơn bị lẻ ra ở check 5 
SELECT * 
FROM masked_data.invoice
WHERE invoice_number = '039-2410200341'

/* >>> CHECKLIST 9 <<< */

-- Có 2023 hóa đơn thiếu sale_channel
SELECT COUNT(*)
FROM masked_data.invoice
WHERE sale_channel IS NULL

-- 4 đơn thiếu sale_channel, card_amount và cash_amount = 0. Trong đó có 2 đơn da_huy, 2 đơn đổi hàng (553)
SELECT *
FROM masked_data.invoice
WHERE sale_channel IS NULL AND (cash_amount::NUMERIC = 0.0 AND card_amount::NUMERIC = 0.0) 
	
-- Check 2 đơn đổi hàng xem có đúng k. 
-- Yes. Đơn đầu tiên đổi 1 sản phẩm, đơn thứ 2 đổi 2 sản phẩm (Giá tiền đơn hàng đổi = đơn hàng cũ)
SELECT * 
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id 
WHERE i.invoice_id IN ('6290c8a3-4082-423d-9f53-e97d94e7c9b6', '7f0de0ca-fcf2-48e8-b477-213491f56a2c')

-- Có 16687 hóa đơn có điểm bán đã đóng (status = closed). Không có closed_date
-- Trong đó 1149 đơn có điểm bán mới (branch_name <> location_name)
WITH closed_branch AS (
	SELECT * FROM masked_data.branch
	WHERE status = 'Com (closed)'
), a AS (
	SELECT i.invoice_id, i.invoice_date::DATE AS invoice_date, invoice_type, 
		i.total_amount::NUMERIC AS total_amount, 
		i.actual_amount::NUMERIC AS actual_amount, 
		i.cash_amount::NUMERIC AS cash_amount, 
		i.card_amount::NUMERIC AS card_amount, 
		i.payment_status_label, i.branch_id, i.branch_code, c.location_code, i.branch_name, c.location_name 
	FROM masked_data.invoice i
	RIGHT JOIN closed_branch c ON i.branch_code = c.location_code 
)
SELECT branch_code, branch_name, location_name
FROM a 
WHERE branch_name <> location_name
GROUP BY branch_code, branch_name, location_name

-- Lấy danh sách branch_name = location_name để kiểm tra ngày đóng cửa
WITH closed_branch AS (
    SELECT location_code, location_name
    FROM masked_data.branch
    WHERE status = 'Com (closed)'
)
SELECT 
    i.branch_code,
    c.location_name,
    TO_CHAR(i.invoice_date::DATE, 'YYYY-MM') AS year_month,
    COUNT(i.invoice_id) AS cnt_monthly_inv,
    SUM(i.total_amount::NUMERIC) AS monthly_revenue
FROM masked_data.invoice i
JOIN closed_branch c ON i.branch_code = c.location_code
WHERE c.location_name IN (
	'PB - Event Lotte Tây Hồ',
	'PB - Vincom Bắc Từ Liêm',
	'PB - Vincom Ocean Park',
	'PB - Vincom Trần Duy Hưng',
	'PB - Vincom Việt Trì',
	'PN - 59 Lê Duẩn',
	'PN - Event Emart',
	'PN - Event Lotte Gò Vấp',
	'PN - Event Nha Trang Center',
	'PN - Go Ninh Thuận',
	'PN - Nguyễn Đình Chiểu',
	'PN - Quang Trung',
	'PN - Vincom Ninh Thuận'
)
GROUP BY i.branch_code, c.location_name, TO_CHAR(i.invoice_date::DATE, 'YYYY-MM')
ORDER BY c.location_name, year_month

--
WITH branch_timeline AS (
    SELECT 
        i.branch_code,
        i.branch_name,
        MIN(i.invoice_date::DATE) AS start_date,
        MAX(i.invoice_date::DATE) AS end_date,
        COUNT(i.invoice_id) AS total_invoices,
        SUM(i.total_amount::NUMERIC) AS total_revenue
    FROM masked_data.invoice i
    GROUP BY i.branch_code, i.branch_name
)
SELECT 
    t1.branch_code,
    t1.branch_name AS diem_ban_1,
    t1.start_date AS bat_dau_1,
    t1.end_date AS ket_thuc_1,
    t1.total_invoices AS so_don_1,
    
    t2.branch_name AS diem_ban_2,
    t2.start_date AS bat_dau_2,
    t2.end_date AS ket_thuc_2,
    t2.total_invoices AS so_don_2,
    
    CASE 
        WHEN t1.end_date < t2.start_date OR t2.end_date < t1.start_date 
             THEN '1. Nối tiếp (Cửa hàng cũ đóng rồi mới mở điểm mới)'
        ELSE '2. SONG SONG / CHỒNG CHÉO (Lỗi cài chung mã POS!)'
    END AS ket_luan_audit
FROM branch_timeline t1
JOIN branch_timeline t2 
  ON t1.branch_code = t2.branch_code 
 AND t1.branch_name < t2.branch_name -- Tránh lặp cặp trùng lặp
ORDER BY t1.branch_code, t1.start_date;
