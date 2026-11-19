|KPI                   |Công thức                                 |Điều kiện | 
|----------------------|------------------------------------------|----------------------------------------------------------------------|
|Doanh thu thuần       |`SUM(actual_amount)`                      |`is_cancelled = false & is_revenue_valid = true & invoice_type <> 553`                        |
|Số hóa đơn            |`COUNT(DISTINCT(invoice_id))`             |Điều kiện tương tự Doanh thu thuần|
|AOV                   |Doanh thu thuần / Số hóa đơn bán          |
|UPT                   |Tổng số lượng bán / số hóa đơn bán <br> Tổng số lượng bán = `SUM(quantity)`|`quantity > 0 & invoice_type <> 553`
|Tỷ lệ trả hàng        |Số lượng trả / số lượng bán * 100 <br> số lượng trả / bán = `ABS(SUM(quantity))`|số lượng trả (lọc quantity < 0) <br>Điều kiện số lượng bán giống cách tính ở UPT
|Tỷ lệ giảm giá        |`SUM(discount_amount)` / `SUM(total_item_amount)` * 100|điều kiện tương tự Doanh thu thuần|
|% doanh thu thành viên|Doanh thu có customer_id / doanh thu thuần * 100| Doanh thu có customer_id tính tương tự Doanh thu thuần và lọc `customer_id IS NOT NULL` 
|Tỷ lệ khách quay lại  |Số khách có ≥ 2 hóa đơn / số khách có hóa đơn * 100|Xét trong kỳ đang lọc, công thức tính giống Số hóa đơn và lọc `customer_id IS NOT NULL` <br> Điều kiện khách có 2 hóa đơn: `num_order >= 2`
