----------------------------------------------------------------------------------------
--1. Liệt kê các giá trị khác nhau của invoice_type cùng số hóa đơn, tổng actual_amount, số hóa đơn có tiền âm. 
--Dựa vào kết quả, đoán ý nghĩa của từng loại 550, 551, 552, 553
----------------------------------------------------------------------------------------
/*  
		so_lg
---------------
550		230,042
551		6551
552		3204
553		12148

- Trong số hóa đơn âm, 96% là [553], 3% là [550]
   
   DỰ ĐOÁN:
   - 550:
   - 551: 
   - 552: 
   - 553: chứng từ trả hàng
*/

-- Liệt kê invoice_type, invoice_number, actual_amount
SELECT invoice_type, invoice_number, actual_amount 
FROM masked_data.invoice
WHERE CAST(actual_amount AS FLOAT) < 0.0 
LIMIT 10

-- Đếm số hóa đơn của từng loại chứng từ
SELECT invoice_type, COUNT(*)
FROM masked_data.invoice 
GROUP BY invoice_type

-- Kiểm tra trong số hóa đơn âm có những chứng từ nào -> [550, 553]
-- 550	292
-- 553	7914
SELECT invoice_type, 
	COUNT(*) * 100 / (SELECT COUNT(*) FROM masked_data.invoice WHERE actual_amount::NUMERIC < 0)
FROM masked_data.invoice 
WHERE actual_amount::NUMERIC < 0
GROUP BY invoice_type

-- invoice_number [550] không có 'TH'. Kiểm tra 553 xem có k
SELECT *
FROM masked_data.invoice
WHERE actual_amount::NUMERIC < 0 AND invoice_type = '553' AND invoice_number not like '%TH'

-------------------------------------------------------------------------
--1. “Doanh thu tháng này tăng hay giảm bao nhiêu % so với tháng trước?”
-------------------------------------------------------------------------
/*
month	revenue			chenh_lech(%)	aov		discount
------------------------------------------------------------
1		19,516,834,824					624079	1,655,325,471
2		4,257,738,630	-78.18			491940	376,506,056
3		7,022,835,559	64.94			516727	626,601,757
4		11,170,038,157	59.05			529285	1,606,218,691
5		11,636,484,435	4.18			531881	1,436,608,784
6		11,420,971,460	-1.85			596427	1,032,832,532
7		9,290,261,717	-18.66			560938	951,656,546
8		11,657,225,571	25.48			522886	1,630,844,590
9		9,639,014,653	-17.31			474268	1,104,071,972
10		10,417,564,970	8.08			519631	20,267,633,742
11		12,853,781,293	23.39			478369	2,952,195,703
12		13,587,817,352	5.71			453547	2,044,495,214

- Doanh thu tháng 2 so với tháng 1 giảm 78%, AOV tháng 1 chỉ nhỉnh hơn tháng 2 ~ 100k. 
Có thể là do 29/1 là Tết nên nhu cầu mua tăng cao, tháng 2 giảm mạnh có thể do số ngày nghỉ Tết và KH giảm nhu cầu mua
- Từ tháng 3 đến tháng 4, doanh thu phục hồi trở lại, mỗi tháng đều tăng hơn 50%
- Từ tháng 5 đến tháng 7, doanh thu chững lại và giảm dần
- Từ tháng 8 đến tháng 12, doanh thu có biến động nhẹ nhưng có xu hướng tăng dần vào đợt cuối năm
- Tháng 10 có thể có chiến dịch sale nên tổng giảm giá ~ gấp đôi doanh thu
*/

WITH monthly_revenue AS (
	SELECT EXTRACT(MONTH FROM invoice_date::DATE) as month,
		SUM(actual_amount::NUMERIC) as revenue,
		SUM(discount_amount::NUMERIC) AS discount,
		COUNT(*) AS sl_don
	FROM masked_data.invoice
	WHERE is_cancelled = 'false' AND is_revenue_valid = 'true' 
	GROUP BY month	
)
SELECT month, revenue, 
	ROUND((revenue - LAG(revenue) OVER (ORDER BY month))*100/LAG(revenue) OVER (ORDER BY month), 2) AS chenh_lech_dthu,
	ROUND(revenue/sl_don, 0) AS aov,
	discount*100/revenue
FROM monthly_revenue

------------------------------------------------------------------------------------------------------------------------
--2. “Trong từng miền, cửa hàng nào đứng thứ mấy?” — xếp hạng cửa hàng Retail theo doanh thu trong mỗi area bằng RANK()
------------------------------------------------------------------------------------------------------------------------
/*
>>> [North]
branch_name						revenue			rank
----------------------------------------------------
PN - Event Go Bạc Liêu			20892300.0		3
PB - Event Lotte Tây Hồ			32703100.0		6
CÔNG TY TNHH TÂN PHÚ			308833700.0		18
PB - Vincom Việt Trì			553336750.0		21
PB - Aeon T315 Hà Đông			616719650.0		22
PB - Vinatex 25 Bà Triệu		690412000.0		23
PB - Vincom Trần Duy Hưng		722208968.0		24
PB - Vincom Ocean Park			1159421001.0	25
PB - Vincom Bắc Từ Liêm			1448866269.0	27
PB - BigC Thăng Long			1879682210.0	29
PB - Siêu Thị Aeon Hải Phòng	1882931864.0	30
PB - Vincom Hạ Long				2424347520.0	36
PB - Aeon T323 Hà Đông			2838254646.0	41
PB - Aeon T351 Hải Phòng		3102684282.0	43
PB - Vincom Bắc Ninh			3153797340.0	46
PB - Siêu Thị Aeon Hà Đông		3653224588.0	49
PB - Siêu Thị Aeon Long Biên	4059333314.0	52
PB - Aeon T225 Long Biên		4717313470.0	53
PB - Online Hà Nội				12690720095.0	60

>>> [Middle]
branch_name								revenue			rank
------------------------------------------------------------
Middle	PN - Event Nha Trang Center		443605000.0		19
Middle	PN - Vincom Trần Phú Nha Trang	1215735520.0	26
Middle	PN - Vincom Đà Nẵng				6333095489.0	58

>>> [South]
branch_name							revenue			rank
--------------------------------------------------------
PB - Event Go Hạ Long				20168950.0		1
PN - Event Metro Bến Thành			24181300.0		5
PB - Event Lotte Liễu Giai			48652500.0		7
PN - Event Lotte Gò Vấp				57084400.0		8
PN - Go Ninh Thuận					58327850.0		9
PN - Vincom Ninh Thuận				66120950.0		11
PN - Event Sài Gòn Centre			101103300.0		12
PN - Event Emart					108541000.0		13
PN - Cửa hàng Lotte Nam Sài Gòn		131393350.0		14
PN - Cửa hàng Rabity Lotte Mart 	261621050.0		17
Đà Nẵng	
PN - Nguyễn Đình Chiểu				470558320.0		20
PN - 59 Lê Duẩn						1703911570.0	28
PN - Aeon Siêu Thị Bình Dương		2055637290.0	31
PN - Hùng Vương Plaza				2237949269.0	32
PN - Aeon Siêu Thị Bình Tân			2330164518.0	33
PN - Lotte Vũng Tàu					2370683480.0	34
PN - Aeon Siêu Thị Tân Phú			2412981728.0	35
PN - Vincom Biên Hòa				2428542670.0	37
PN - Parc Mall						2436743420.0	38
PN - Aeon Bình Dương F24			2493098871.0	39
PN - Quang Trung					2528203254.0	40
PN - Sc Vivo City Q7				2912974270.0	42
PN - Estella						3133875904.0	44
PN - Nguyễn Thị Thập				3147950100.0	45
PN - Lotte Gò Vấp					3201606420.0	47
PN - Vincom Grand Park				3271082294.0	48
PN - Takashimaya					3829455400.0	50
PN - Aeon Bình Tân S17				3918945564.0	51
PN - Vạn Hạnh						4825102980.0	54
PN - Hai Bà Trưng					5257761018.0	55
PN - Aeon Tân Phú S57				5575843380.0	56
PN - Sense City Phạm Văn Đồng		6203166029.0	57
PN - Online HCM						8517597776.0	59
*/

WITH retail_revenue AS (
	SELECT b.area, i.branch_name, 
		SUM(actual_amount::NUMERIC) AS revenue
	FROM masked_data.invoice i
	LEFT JOIN masked_data.branch b
	ON i.branch_code = b.location_code
	WHERE i.is_cancelled = 'false' AND i.is_revenue_valid = 'true'
	GROUP BY area, branch_name
)
SELECT area, branch_name, revenue,
	RANK() OVER (ORDER BY revenue) AS rank
FROM retail_revenue
ORDER BY area, rank

-------------------------------------------------------------------------------------------------------------
--3. “Top 3 sản phẩm của từng ngành hàng?” — top 3 item theo doanh thu trong mỗi group_cat bằng ROW_NUMBER()
-------------------------------------------------------------------------------------------------------------
/*
rank	group_cat						product_name										revenue
---------------------------------------------------------------------------------------------------------
1		01. Top (áo)					Áo thun cổ bẻ ngắn tay bé gái 5.802					635204331.0
2		 								Áo thun cổ bẻ ngắn tay bé gái - 501.009 (Hồng/08)	611403907.0
3										Áo thun dài bé trai 93.748							585067501.0
---------------------------------------------------------------------------------------------------------
1		02. Bottom (quần & chân váy)	Quần sooc bò bé gái - 931.011 (Xanh/10)				844915619.0
2										Quần giả Jean bé trai 92.896						684549070.0
3										Quần sooc bò bé gái - 931.011 (Xanh/06)				668483244.0
---------------------------------------------------------------------------------------------------------
1		03. Dress (đầm & yếm)			Đầm thô SN BG 952.006(Hồng/3)						809323989.0
2										Đầm thô SN BG 952.006(Hồng/5)						786593111.0
3										Đầm thô SN BG 952.006(Hồng/4)						686658178.0
---------------------------------------------------------------------------------------------------------
1		04. Set (bộ)					Bộ thun NT TE 92.474								1106684695.0
2										Bộ thun dài tay trẻ em 92.958						612022496.0
3										Bộ thun dài tay trẻ em 93.808						520906629.0
---------------------------------------------------------------------------------------------------------
1		05. Footwear					Giày búp bê bé gái - 986.002 (Tím nhạt/17)			219419240.0
2										Giày búp bê bé gái - 986.002 (Hồng/17)				201943151.0
3										Giày búp bê bé gái - 986.002 (Hồng/16)				185195800.0
---------------------------------------------------------------------------------------------------------
1		06. Others						Túi đựng hàng Rabity loại nhỏ						29514004659.0
2										Túi đựng hàng Rabity loại vừa						25737826793.0
3										Túi giấy Rabity trung - 992.002						14180820710.0
*/

WITH revenue_group_cat AS (
	SELECT group_cat, id.product_name, SUM(actual_amount::NUMERIC) AS revenue 
	FROM masked_data.invoice i
	LEFT JOIN masked_data.invoice_detail id
	ON i.invoice_id = id.invoice_id 
	LEFT JOIN masked_data.sku s
	ON id.item_code = s.sku
	LEFT JOIN masked_data.item 
	ON s.item_no = item.item
	WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
	GROUP BY group_cat, id.product_name
), rank AS (
	SELECT ROW_NUMBER() OVER (PARTITION BY group_cat ORDER BY revenue DESC) AS rank, group_cat, product_name, revenue
	FROM revenue_group_cat
)
SELECT * FROM rank
WHERE rank <= 3


----------------------------------------------------------------------------------------------
--4. “Đến ngày X chúng ta đã đạt bao nhiêu doanh thu?” — doanh thu lũy kế theo ngày trong năm.
----------------------------------------------------------------------------------------------

/* kqua 5 dòng đầu
date		revenue			cumulative_revenue
----------------------------------------------
2025-01-01	1150664770.0	1150664770.0
2025-01-02	314639475.0		1465304245.0
2025-01-03	422150105.0		1887454350.0
2025-01-04	728611500.0		2616065850.0
2025-01-05	824411103.0		3440476953.0
*/

WITH revenue_per_day AS (
	SELECT invoice_date::DATE as date, SUM(actual_amount::NUMERIC) AS revenue
	FROM masked_data.invoice
	WHERE is_revenue_valid = 'true' AND is_cancelled = 'false'
	GROUP BY invoice_date::DATE
	ORDER BY invoice_date::DATE
)
-- Ví dụ ngày X = ngày thứ 100
SELECT date, revenue, SUM(revenue) OVER (PARTITION BY date) AS sum_revenue
FROM revenue_per_day 

-- ChatGPT dạy cách tối ưu hơn: SUM() OVER

WITH revenue_per_day AS (
	SELECT invoice_date::DATE as date, SUM(actual_amount::NUMERIC) as revenue 
	FROM masked_data.invoice 
	WHERE is_revenue_valid ='true' AND is_cancelled = 'false'
	GROUP BY date
	ORDER BY date
)
SELECT date, revenue,
	SUM(revenue) OVER (ORDER BY date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue
FROM revenue_per_day 
ORDER BY date

--------------------------------------------------------------------------------------------
--5. “Xu hướng doanh thu có đang đi lên?” — trung bình động 7 ngày của doanh thu toàn chuỗi. 
--Chỉ ra các đợt tăng/giảm mạnh và đoán nguyên nhân (Tết, 1/6, tựu trường, Black Friday…)
--------------------------------------------------------------------------------------------
/*
- Giai đoạn từ 8/1 đến 24/1 trung bình động 7 ngày tăng mỗi ngày từ 503tr - 864tr, sau đó giảm dần. 
29/1 là Tết âm lịch nên có thể càng gần Tết KH càng chi mạnh tay để sắm Tết (có thể thấy ở số lượng đơn hầu hết các ngày > 1000)
- Cuối tháng 1 đến đầu tháng 2 (28/1-3/2) là khoảng thời gian nghỉ Tết nên doanh thu có xu hướng giảm mạnh, 4/6 ngày giảm ~100tr
- Giai đoạn cận Tết thiếu nhi (24/5 - 1/6) trung bình động doanh thu tăng nhanh từ 351tr - 513tr. 
9 ngày sau đó thì giảm nhanh (504tr - 389tr), có thể do KH đã dồn vào mua hàng trước 1/6 (lượng đơn bán ra trước ngày 1/6 đều cao, có ngày ~ hoặc hơn 1000 đơn)
- Giai đoạn cận khai giảng (28/8 - 2/9), trung bình động doanh thu tăng mạnh (406tr - 515tr), 6 ngày sau đó cũng giảm mạnh
- 21/11 - 24/11 (các ngày cuối tuần) trung bình động doanh thu tăng mạnh, số lượng đơn ~ chạm mốc 2000. Có thể có chiến dịch marketing hoặc sale
*/

-- Tạo 1 cột lịch 2025 để tránh có ngày nào không phát sinh doanh thu
WITH calendar_2025 AS (
	SELECT generate_series(
		'2025-01-01'::DATE, 
		'2025-12-31'::DATE, 
		'1 day'::INTERVAL
	)::DATE AS date
), invoice_2025 AS (		
	SELECT c.date, COUNT(*) AS invoice_cnt, SUM(i.actual_amount::NUMERIC) AS revenue
	FROM calendar_2025 c
	LEFT JOIN masked_data.invoice i
	ON c.date = i.invoice_date::DATE AND is_revenue_valid = 'true' AND is_cancelled = 'false'
	GROUP BY c.date
	ORDER BY c.date	
), revenue_moving AS (
	SELECT date, invoice_cnt, revenue, 
		ROUND(AVG(revenue) OVER (ORDER BY date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 0) AS moving_avg_7d
	FROM invoice_2025 
)
SELECT date, invoice_cnt, revenue, moving_avg_7d, 
	moving_avg_7d - LAG(moving_avg_7d) OVER (ORDER BY date) AS fluctuation 
FROM revenue_moving

------------------------------------------------------------------------------------------------------------------------
--6. Với mỗi customer_id: số hóa đơn, tổng chi, ngày mua đầu tiên, ngày mua gần nhất. Lưu thành view v_customer_summary.
------------------------------------------------------------------------------------------------------------------------

CREATE VIEW view_customer_summary AS
SELECT c.customer_id, c.member_level_name, COUNT(*) OVER (PARTITION BY c.customer_id) AS num_order, 
	SUM(actual_amount::NUMERIC) OVER (PARTITION BY c.customer_id ) AS total_cost,
	invoice_date::DATE,
	MIN(invoice_date::DATE) OVER (PARTITION BY c.customer_id) AS first_day, 
	MAX(invoice_date::DATE) OVER (PARTITION BY c.customer_id) AS last_day
FROM masked_data.invoice i
LEFT JOIN masked_data.customer c ON i.customer_id = c.customer_id
WHERE c.customer_id IS NOT NULL AND (i.is_revenue_valid = 'true' AND i.is_cancelled = 'false')
ORDER BY c.customer_id, invoice_date

------------------------------------------------------------------------------------------------------------------
--7. “Bao nhiêu % khách quay lại mua lần 2?” — phân bố số lần mua (1, 2, 3, 4, 5+ lần) và tỷ lệ khách mua ≥ 2 lần.
------------------------------------------------------------------------------------------------------------------
/*
Không tính số khách vãng lai:
- 25.59% KH mua ≥ 2 lần
- 15.56% KH quay lại mua lần 2
- 5.17% KH quay lại mua lần 3
- 2.24% KH quay lại mua lần 4
- 2.62% KH quay lại mua lần 5 trở lên

*/

WITH repeat_pur_ratio AS (
	SELECT customer_id, num_order,
		(CASE 
			WHEN num_order = 1 THEN '1 lần'
			WHEN num_order = 2 THEN '2 lần'
			WHEN num_order = 3 THEN '3 lần'
			WHEN num_order = 4 THEN '4 lần'
			ELSE '5+ lần'
		END) AS order_cnt_cat	
	FROM view_customer_summary 
	GROUP BY customer_id, num_order
	ORDER BY customer_id
) 
SELECT ROUND((COUNT(num_order) FILTER (WHERE num_order >= 2))*100.0/COUNT(*), 2) AS ty_le_mua_2l_tro_len,
	ROUND((COUNT(num_order) FILTER (WHERE num_order = 2))*100.0/COUNT(*), 2) AS ty_le_mua_lan_2,
	ROUND((COUNT(num_order) FILTER (WHERE num_order = 3))*100.0/COUNT(*), 2) AS ty_le_mua_lan_3,
	ROUND((COUNT(num_order) FILTER (WHERE num_order = 4))*100.0/COUNT(*), 2) AS ty_le_mua_lan_4,
	ROUND((COUNT(num_order) FILTER (WHERE num_order >= 5))*100.0/COUNT(*), 2) AS ty_le_mua_5l_tro_len
FROM repeat_pur_ratio

-------------------------------------------------------------------------------------------------------------------------------
--8. “Khách quay lại sau bao lâu?” — khoảng cách trung bình (ngày) giữa hai lần mua liên tiếp, so sánh giữa các hạng thành viên
-------------------------------------------------------------------------------------------------------------------------------
/* >>>>>>>>>>>>>>>>>>> COI LẠI CÂU NÀY, PHÂN TÍCH KỸ HƠN
Khoảng cách trung bình giữa 2 lần mua liên tiếp là 77 ngày
Khoảng cách trung bình giữa 2 lần mua liên tiếp của từng hạng thành viên:

member_level_name	khoang_cach_tb_2l_mua
-----------------------------------------
Thỏ Bạc				97
Thỏ Vàng			85
Thỏ Nhí				82
Thỏ Bạch Kim		69
Thỏ Kim Cương		44
[NULL]				5

nô nô chưa đủ dữ kiện để so sánh, vì còn phụ thuộc vào 
số lượng KH theo từng hạng KH nữa, tui nên nhận xét gì bây giờ
*/

WITH customer_come_back AS (
	SELECT customer_id, member_level_name, invoice_date, 
		LAG(invoice_date) OVER (PARTITION BY customer_id ORDER BY customer_id) AS before_invoice_date 
	FROM view_customer_summary
), interval_2day AS ( 
	SELECT customer_id, member_level_name, invoice_date, before_invoice_date,
		(invoice_date - before_invoice_date) AS interval_between_2d 
	FROM customer_come_back 
	WHERE invoice_date != before_invoice_date AND before_invoice_date IS NOT NULL 
)
SELECT member_level_name, SUM(interval_between_2d)/COUNT(*) AS khoang_cach_tb_2l_mua
FROM interval_2day 
GROUP BY member_level_name
ORDER BY khoang_cach_tb_2l_mua DESC

---------------------------------------------------------------------------------------------------------
--9. Cohort: nhóm khách theo tháng mua đầu tiên; với mỗi cohort, tính % khách còn mua ở tháng +1, +2, +3.
---------------------------------------------------------------------------------------------------------
/*
first_month	cohort_size		month_1	month_2	month_3
---------------------------------------------------
1			13218			2.97	4.47	6.31
2			2438			6.40	6.56	7.01
3			4049			7.43	5.16	5.36
4			6026			5.59	5.23	3.98
5			5904			4.86	3.27	4.81
6			5319			3.72	3.99	3.55
7			3822			4.50	3.19	4.21
8			5858			4.11	3.82	5.41
9			4640			4.14	4.38	3.97
10			4672			5.01	4.35	0.00
11			6357			3.85	0.00	0.00
12			4977			0.00	0.00	0.00

Với KH mua đơn hàng đầu tiên vào tháng 1/2025:
- ~3% trong nhóm mua lần đầu tháng 1 sẽ quay lại vào tháng tiếp theo
- ~4.5% trong nhóm này mua hàng vào tháng thứ 2
- ~6.3% trong nhóm này mua hàng vào tháng thứ 3
Tương tự với các tháng còn lại. Riêng tháng 10, 11 và 12, do dữ liệu giới hạn trong năm 2025 nên chưa thể kết luận
*/

WITH month_order AS (
	SELECT DISTINCT customer_id, EXTRACT(MONTH FROM invoice_date) AS month_order, 
	EXTRACT (MONTH FROM first_day) AS first_month,
	(EXTRACT(MONTH FROM invoice_date) - EXTRACT (MONTH FROM first_day)) AS chenh_lech
	FROM view_customer_summary 
), customer_month_order AS (
	SELECT customer_id, first_month,
		MAX(CASE WHEN chenh_lech = 1 THEN 1 ELSE 0 END) AS month_1,
		MAX(CASE WHEN chenh_lech = 2 THEN 1 ELSE 0 END) AS month_2,
		MAX(CASE WHEN chenh_lech = 3 THEN 1 ELSE 0 END) AS month_3		
	FROM month_order 
	GROUP BY customer_id, first_month
)
SELECT first_month, COUNT(*) AS cohort_size,
	ROUND(SUM(month_1)*100.0/COUNT(*), 2) AS month_1,
	ROUND(SUM(month_2)*100.0/COUNT(*), 2) AS month_2,
	ROUND(SUM(month_3)*100.0/COUNT(*), 2) AS month_3
FROM customer_month_order
GROUP BY first_month
ORDER BY first_month

--------------------------------------------------------------------------------------------------------------------------------
--10. Chấm điểm RFM: dùng NTILE(5) cho Recency, Frequency, Monetary (tính đến 31/12/2025), rồi đếm số khách theo từng nhóm điểm.
--------------------------------------------------------------------------------------------------------------------------------
/*
Recency = khoảng cách từ ngày mua gần nhất đến hiện tại 
Frequency = số lần KH mua hàng trong khoảng tgian nhất định
Monetary = tổng số tiền KH đã chi trong khoảng tgian nhất định 
*/

WITH rfm AS (
	SELECT DISTINCT(customer_id), ('2025-12-31'::DATE - last_day) AS recency,
		num_order AS frequency,
		total_cost AS monetary 
	FROM view_customer_summary 
), b AS (
	SELECT *, NTILE(5) OVER (ORDER BY recency) AS r_score,
		NTILE(5) OVER (ORDER BY frequency) AS f_score,
		NTILE(5) OVER (ORDER BY monetary) AS m_score
	FROM rfm
)
SELECT r_score, f_score, m_score, COUNT(*) 
FROM b 
GROUP BY r_score, f_score, m_score
ORDER BY r_score, f_score, m_score

-----------------------------------------------------------------------------------------------------------
--11. Tỷ lệ trả hàng (số lượng trả / số lượng bán) theo group_cat và theo size. Nhóm nào bị trả nhiều nhất?
-----------------------------------------------------------------------------------------------------------
-- Nhóm Dress (đầm và yếm) size 4 tuổi 14-16kg trả hàng nhiều nhất
SELECT group_cat, size_name,
	COALESCE(ABS(
		SUM(quantity::NUMERIC) FILTER (WHERE i.invoice_type = '553' AND quantity::NUMERIC < 0.0)
	), 0) AS so_lg_tra,
	SUM(quantity::NUMERIC) FILTER (WHERE quantity::NUMERIC > 0.0) AS so_lg_ban,
	ROUND(
		ABS(SUM(quantity::NUMERIC) FILTER (WHERE i.invoice_type = '553' AND quantity::NUMERIC < 0.0))
		*100.0/(SUM(quantity::NUMERIC) FILTER (WHERE quantity::NUMERIC > 0.0)), 2
		)
	AS ty_le_tra_hang
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id
ON i.invoice_id = id.invoice_id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku 
LEFT JOIN masked_data.item 
ON s.item_no = item.item
WHERE i.is_cancelled = 'false' AND i.is_revenue_valid = 'true'
GROUP BY group_cat, size_name
ORDER BY so_lg_tra DESC

-----------------------------------------------------------------------------------------------------------------------------------------
--12. Giỏ hàng: số sản phẩm trung bình mỗi hóa đơn (UPT), và 10 cặp group_cat hay được mua cùng nhau nhất (self-join trên invoice_detail)
-----------------------------------------------------------------------------------------------------------------------------------------
-- Tính UPT
SELECT item_code, group_cat, id.product_name, SUM(quantity::NUMERIC)/COUNT(DISTINCT(invoice_id)) AS upt
FROM masked_data.invoice_detail id
JOIN masked_data.sku s ON id.item_code = s.sku 
JOIN masked_data.item ON s.item_no = item.item
WHERE quantity::NUMERIC > 0.0
GROUP BY item_code, group_cat, id.product_name
ORDER BY upt DESC 

-- 10 cặp group_cat
/*
01. Top (áo)					06. Others						65559
03. Dress (đầm & yếm)			06. Others						55987
02. Bottom (quần & chân váy)	06. Others						47652
01. Top (áo)					02. Bottom (quần & chân váy)	43799
04. Set (bộ)					06. Others						33417
01. Top (áo)					03. Dress (đầm & yếm)			23878
05. Footwear					06. Others						21158
01. Top (áo)					04. Set (bộ)					17813
02. Bottom (quần & chân váy)	03. Dress (đầm & yếm)			16616
02. Bottom (quần & chân váy)	04. Set (bộ)					13240
*/
WITH group_list AS (
    -- Mỗi group_cat chỉ xuất hiện một lần
    SELECT DISTINCT item.group_cat
    FROM masked_data.item
), group_id AS (
    SELECT group_cat, ROW_NUMBER() OVER (ORDER BY group_cat) AS cat_id
    FROM group_list
), invoice_gr AS (
	SELECT DISTINCT invoice_id, item.group_cat, cat_id
	FROM masked_data.invoice_detail id
	JOIN masked_data.sku s ON id.item_code = s.sku 
	JOIN masked_data.item ON s.item_no = item.item
	JOIN group_id ON item.group_cat = group_id.group_cat
)
SELECT A.group_cat, B.group_cat, COUNT(*) AS so_lg_mua_cung
FROM invoice_gr A JOIN invoice_gr B
ON A.invoice_id = B.invoice_id AND A.cat_id < B.cat_id
GROUP BY A.group_cat, B.group_cat 
ORDER BY so_lg_mua_cung DESC 
LIMIT 10

-----------------------------------------------------------------------------------------------------
--13. So sánh đơn online (Shopee, Tiktok…) với đơn tại cửa hàng: AOV, UPT, tỷ lệ giảm giá, tỷ lệ COD.
-----------------------------------------------------------------------------------------------------
-- online = Adayroi, Haravan, Shopee, Tiktok
/*
onl_off	total_invoice	aov			upt		discount_rate	cod_rate
--------------------------------------------------------------------
offline	242605			530958.95	3.08	21.19			0.00
onl		7081			317714.45	1.58	18.92			91.57
*/
WITH invoice_detail_ AS (
	SELECT invoice_id, SUM(quantity::NUMERIC) AS total_quantity
	FROM masked_data.invoice_detail 
	WHERE quantity::NUMERIC > 0.0
	GROUP BY invoice_id 
), onl_off_compare AS (
	SELECT i.invoice_id,
		CASE 
			WHEN sale_channel = 'Tại cửa hàng' THEN 'offline'
			ELSE 'onl'
		END AS onl_off,
		i.actual_amount::NUMERIC AS actual_amount, 
		i.discount_amount::NUMERIC AS discount_amount, 
		i.total_item_amount::NUMERIC AS total_item_amount, is_cod, total_quantity
	FROM masked_data.invoice i
	LEFT JOIN invoice_detail_ id ON i.invoice_id = id.invoice_id
	WHERE i.sale_channel IS NOT NULL AND i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
)
SELECT onl_off, COUNT(*) AS total_invoice, ROUND(SUM(actual_amount)/COUNT(*), 2) AS aov,
	ROUND(SUM(total_quantity)/COUNT(*), 2) AS upt,
	ROUND(SUM(discount_amount)*100.0/SUM(total_item_amount), 2) AS discount_rate,
	ROUND((COUNT(*) FILTER (WHERE is_cod = 'true'))*100.0/COUNT(*), 2) AS cod_rate
FROM onl_off_compare 
GROUP BY onl_off 

---------------------------------------------------------------------------------------------------------------------------------------
--14. Tỷ lệ doanh thu từ sản phẩm có bản quyền nhân vật (licenses, group_brand như Disney, Hello Kitty…) so với hàng thương hiệu riêng.
---------------------------------------------------------------------------------------------------------------------------------------

WITH product_revenue AS (
    SELECT id.item_code, SUM(i.actual_amount::NUMERIC) AS actual_amount
    FROM masked_data.invoice i
    JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id
    WHERE i.is_cancelled = 'false' AND i.is_failed = 'false' AND i.is_revenue_valid = 'true' AND id.quantity::NUMERIC > 0
    GROUP BY id.item_code
), product_group AS (
    SELECT pr.item_code, pr.actual_amount, item.licenses, item.group_brand,
        CASE
            WHEN item.licenses IN ('Bản quyền', 'Bản Quyền Khác') THEN 'Bản quyền'
            WHEN item.group_brand = 'Rabity' THEN 'Rabity'
            ELSE 'Khác'
        END AS product_type
    FROM product_revenue pr
    LEFT JOIN masked_data.sku s ON pr.item_code = s.sku
    LEFT JOIN masked_data.item ON s.item_no = item.item
)
SELECT product_type, SUM(actual_amount) AS revenue,
    ROUND(SUM(actual_amount)*100.0/NULLIF(SUM(SUM(actual_amount)) OVER (), 0), 2) AS revenue_share_pct
FROM product_group
GROUP BY product_type
ORDER BY revenue

---------------------------------------------------------------------------------------------------------
--15. Tối ưu: chạy EXPLAIN ANALYZE cho câu 14 (Tuần 2). Chỗ nào tốn thời gian nhất? 
--Đề xuất index nào sẽ giúp nhanh hơn và giải thích vì sao (chỉ đề xuất, không tạo index trên bảng chung)
---------------------------------------------------------------------------------------------------------
/*
Thời gian thực thi tốn nhất ở bước nối bảng invoice_detail với sku do hệ thống phải đọc lượng lớn dữ liệu từ ổ cứng.
Giải pháp đề xuất: 
	Sử dụng Covering index để tạo 1 1 file index chứa đúng cột cần truy vấn.
	Việc đọc dữ liệu sẽ nhanh hơn vì không phải đọc bảng dữ liệu gốc.
*/
EXPLAIN ANALYZE
SELECT i.group_cat, SUM(id.total_amount::NUMERIC) AS doanh_thu
FROM masked_data.invoice_detail id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku
LEFT JOIN masked_data.item i 
ON s.item_no = i.item
GROUP BY i.group_cat

