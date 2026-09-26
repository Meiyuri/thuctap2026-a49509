--1. Đếm số dòng của 7 bảng
select 'invoice', count(*) from masked_data.invoice i 
union all 
select 'invoice_detail', count(*) from masked_data.invoice_detail id 
union all
select 'sku', count(*) from masked_data.sku s 
union all
select 'item', count(*) from masked_data.item 
union all
select 'branch', count(*) from masked_data.branch 
union all
select 'customer', count(*) from masked_data.customer
union all
select 'cus_points', count(*) from masked_data.customer_points

/*
invoice_detail 730888
customer       495263
invoice        251945
cus_points     270300
sku	           36109
item	       15606
branch	       121
*/

/*2. Liệt kê tên cột và kiểu dữ liệu của bảng invoice từ information_schema.columns. 
Cột ngày giờ và cột tiền đang lưu kiểu gì? Có cần ép kiểu khi tính toán không? */

-- tất cả cột trong bảng invoice đều có kiểu dữ liệu text
select column_name, data_type from information_schema.columns
where table_name = 'invoice'

-- Cột ngày giờ và tiền đang lưu kiểu text
select invoice_date, invoice_time, total_amount from masked_data.invoice

-- Có cần ép kiểu khi tính toán
select cast(invoice_date as date), cast(invoice_time as time), cast(total_amount as float)
from masked_data.invoice

--3. Lấy 10 dòng mẫu của mỗi bảng và viết 1 câu mô tả “một dòng của bảng này là gì”
select * from masked_data.invoice limit 10 
select * from masked_data.invoice_detail limit 10 
select * from masked_data.sku limit 10 
select * from masked_data.item limit 10 
select * from masked_data.branch limit 10 
select * from masked_data.customer limit 10
select * from masked_data.customer_points limit 10

/* 
 Mỗi dòng trong bảng:
 - invoice: là 1 hóa đơn
 - invoice_detail: là 1 sản phẩm trong hóa đơn
 - sku: là 1 dòng sản phẩm (gồm màu, size)
 - item: là 1 sản phẩm
 - branch: là 1 điểm bán
 - customer: là 1 khách hàng
 - customer_points: là tài khoản tích điểm của khách hàng
 */

--4. Kiểm tra khóa chính: invoice_id trong invoice và sku trong sku có duy nhất không?
-- Output hiện kết quả trống -> Có
select invoice_id, count(*) from masked_data.invoice
group by invoice_id
having count(*) > 1

select sku, count(*) from masked_data.sku
group by sku
having count(*) > 1

/*5. Kiểm tra quan hệ: bao nhiêu % dòng invoice_detail tìm được sku tương ứng? 
Bao nhiêu % invoice tìm được branch? */

-- 99.82%
select count(s.sku) * 100.0 / count(*) 
from masked_data.invoice_detail id
left join masked_data.sku s
on id.item_code = s.sku

select count(*) from masked_data.invoice_detail

--6. Ngày hóa đơn sớm nhất và muộn nhất là ngày nào
select max(cast(invoice_date as date)) as max_date, min(cast(invoice_date as date)) as min_date
from masked_data.invoice 

--max_date: 2025-12-30, min_date: 2025-01-01
