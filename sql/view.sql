-- View customer summary

CREATE VIEW view_customer_summary AS
SELECT c.customer_id, c.member_level_name, cp.total_point,
    COUNT(DISTINCT i.invoice_id) AS num_order, 
    SUM(i.actual_amount::NUMERIC) AS total_cost,
    MIN(i.invoice_date::DATE) AS first_day, 
    MAX(i.invoice_date::DATE) AS last_day
FROM masked_data.invoice i 
LEFT JOIN masked_data.customer c 
ON c.customer_id = i.customer_id  AND i.is_revenue_valid = 'true'  AND i.is_cancelled = 'false'
LEFT JOIN masked_data.customer_points cp  ON c.customer_id = cp.customer_id 
GROUP BY c.customer_id, c.member_level_name,  cp.total_point


-- View sales line: Mỗi dòng bán hàng đã làm sạch: ngày, cửa hàng, kênh, khách, SKU, item, ngành hàng, size, số lượng, doanh thu dòng

CREATE VIEW view_sales_line AS
SELECT i.invoice_date::DATE AS sales_date, i.branch_code, i.branch_name, i.sale_channel,
    i.customer_id, id.item_code AS sku, s.item_no, item.group_cat,
    s.size_code, size_name, id.quantity, id.total_amount::NUMERIC AS line_revenue
FROM masked_data.invoice i
JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id
LEFT JOIN masked_data.sku s ON id.item_code = s.sku
LEFT JOIN masked_data.item ON s.item_no = item.item
WHERE i.is_cancelled = false AND i.is_revenue_valid = true 

-- View daily sales: Doanh thu, số hóa đơn, số khách theo ngày × cửa hàng

CREATE VIEW view_daily_sales AS
SELECT invoice_date::DATE AS sales_date, branch_code, branch_name, door_type, area,
    SUM(actual_amount::NUMERIC) AS total_revenue,
    COUNT(DISTINCT invoice_id) AS num_invoices,
    COUNT(DISTINCT customer_id) AS num_member,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS num_guest
FROM masked_data.invoice i
LEFT JOIN masked_data.branch b ON i.branch_code = b.location_code 
WHERE i.is_cancelled = false AND i.is_revenue_valid = true 
GROUP BY invoice_date::DATE, branch_code, branch_name, door_type, area
