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

   Tổng 251,945 (12,144 trả hàng) | Tổng doanh thu = 132,470,568,621

   8206 hóa đơn âm => 550, 553 | doanh thu = -2,615,105,836
   - 7912 hóa đơn TH => [553]
   - 294 hóa đơn còn lại => 550, 553
   
   2331 hóa đơn=0 => đủ cả 4
   - 1879 hóa đơn TH => [553]
   - 452 hóa đơn còn lại => cả 4
   
   241,408 hóa đơn dương => đủ cả 4 
   - 2353 hóa đơn TH => [553] 
   - 239,055 hóa đơn còn lại => cả 4
   
   DỰ ĐOÁN:
   - 550: Chứng từ bán hàng thông thường
   - 551: Chứng từ bán hàng online
   - 552: Chứng từ nhập bù
   - 553: chứng từ đổi/ trả hàng 
*/
SELECT invoice_type, invoice_number, actual_amount 
FROM masked_data.invoice
WHERE CAST(actual_amount AS FLOAT) < 0.0 
LIMIT 10

-- Liệt kê gtri của invoice_type, tổng doanh thu (âm, =0, dương), số lượng hóa đơn âm tiền
/* 551, 552 không có hóa đơn âm tiền
 * 553 có tổng doanh thu âm (-2,111,255,419). 7907/12,132 đơn âm
 * 550 có 292/229,891 đơn âm
*/
SELECT invoice_type, SUM(actual_amount::NUMERIC) AS sum_actual_amount,
	SUM(actual_amount::NUMERIC) FILTER (WHERE actual_amount::NUMERIC < 0.0) AS neg_actual_amount,	
	SUM(actual_amount::NUMERIC) FILTER (WHERE actual_amount::NUMERIC > 0.0) AS pos_actual_amount,
	COUNT(*) FILTER (WHERE actual_amount::NUMERIC = 0.0) AS num_zero_actual_amount,
	COUNT(*) AS cnt_invoice,
	COUNT(*) FILTER (WHERE actual_amount::NUMERIC < 0.0) AS cnt_neg_invoice
FROM masked_data.invoice
WHERE (is_cancelled = 'false') AND (is_revenue_valid = 'true')
GROUP BY invoice_type

-- Kiểm tra trong số hóa đơn âm có nhiu invoice_number là TH (trả hàng) --> đều là 553. 7912 not_at_store, 7710 at_store
SELECT invoice_type, COUNT(invoice_number) AS not_at_store,
	COUNT(invoice_number) FILTER (WHERE sale_channel = 'Tại cửa hàng') AS at_store
FROM masked_data.invoice
WHERE (invoice_number LIKE '%TH%') AND actual_amount::NUMERIC < 0.0
GROUP BY invoice_type

-- Trong những hóa đơn âm TH, 11,534/12,148 đơn quantity < 0
WITH a AS (
	SELECT i.invoice_number, i.invoice_type, i.total_item_amount, i.total_amount, i.actual_amount,
		sale_channel, payment_status, id.quantity 
	FROM masked_data.invoice i
	LEFT JOIN masked_data.invoice_detail id
	ON i.invoice_id = id.invoice_id 
	WHERE (i.invoice_number LIKE '%TH%') AND actual_amount::NUMERIC < 0.0
)
SELECT COUNT(*) FILTER (WHERE quantity::NUMERIC < 0) AS neg_quantity, 
	COUNT(*) FILTER (WHERE quantity::NUMERIC > 0) pos_quantity,
	COUNT(*)
FROM a

-- Tất cả đơn quantity < 0 đều là 553
SELECT invoice_type, count(*)
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id
ON i.invoice_id = id.invoice_id 
WHERE id.quantity::NUMERIC < 0
GROUP BY invoice_type

-- [553] 17,235 quantity < 0, 9653 > 0 
SELECT COUNT(*) FILTER (WHERE quantity::NUMERIC < 0.0) AS neg_quantity, 
	COUNT(*) FILTER (WHERE quantity::NUMERIC > 0.0) pos_quantity,
	COUNT(*)
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id
WHERE i.invoice_type = '553'

-- [553] Kiểm tra đổi hàng. Qua quan sát, có thể thấy cùng 1 invoice_number,
-- quantity -1 và 1 là sản phẩm khác size, hoặc khác sản phẩm cùng size,...
SELECT i.invoice_number, i.sale_channel, id.quantity, id.item_code, id.product_name, s.size_code, 
	id.unit_price, i.discount_amount, i.total_amount, i.actual_amount
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id
LEFT JOIN masked_data.sku s ON id.item_code = s.sku
LEFT JOIN masked_data.item ON s.item_no = item.item
WHERE i.invoice_type = '553'
ORDER BY invoice_number

-- [550] 292 đơn âm, 435 đơn = 0. 99% là đơn hoàn thành. 
-- Không có đơn nào có quantity < 0. Các kênh bán và số lượng đơn tương ứng:
/*
Adayroi			185
Tại cửa hàng	227634
Tiktok			215
[NULL]			2008
*/
SELECT sale_channel, COUNT(*)
FROM masked_data.invoice i
WHERE i.invoice_type = '550'
GROUP BY sale_channel

-- [550] Kiểm tra các đơn âm và =0 => có thể là quà tặng, túi đựng hoặc ctrinh giảm giá
/* Đơn = 0: 
- sản phẩm là quà tặng / có cả sản phẩm bth với unit_price = 0, 3 cái amount = 0
- discount = total_amount
- có những đơn total_amount = 0 và discount có tồn tại (discount lúc này = tổng unit_price * quantity)
- có những đơn unit_price và 3 cái amount = 0
Đơn âm:
- tất cả 292 đơn đều có discount > total_amount
- có đơn có total_amount = 0, sản phẩm ở đây là quà tặng
*/
SELECT i.invoice_id, item_code, id.product_name, quantity, unit_price, 
	i.total_amount, i.discount_amount, i.actual_amount, i.payment_status_label 
FROM masked_data.invoice i
LEFT JOIN masked_data.invoice_detail id ON i.invoice_id = id.invoice_id
WHERE i.invoice_type = '550' AND actual_amount::NUMERIC = 0.0
ORDER BY i.invoice_id 

-- [552] Check kênh bán: tất cả là 'Tại cửa hàng'. Tổng 3204 đơn
SELECT sale_channel, count(*) FROM masked_data.invoice 
WHERE invoice_type = '552' GROUP BY sale_channel

SELECT * FROM masked_data.invoice 
WHERE invoice_type = '552'

-- [552] có 3204 đơn. trong đó 3203 đơn invoice_number có đuôi NB, 1 đơn đuôi (OFFDC6Q). 
-- Có 1 đơn cũng đuôi NB nhưng thuộc 550 (OFFWNBT)
SELECT invoice_type, COUNT(*)
FROM masked_data.invoice
WHERE invoice_number LIKE '%NB%'
GROUP BY invoice_type

SELECT *
FROM masked_data.invoice
WHERE invoice_type = '552' AND invoice_number NOT LIKE '%NB%'

-- [552] Kiểm tra giờ phát sinh hóa đơn: Nhiều đơn tập trung vào khoảng 9-10h, 21-22h, hoặc 0h.
/* 
Đây là thời điểm vắng khách. Các đơn phát sinh nhiều ở Mall, không có trên Road.
Ở Mall thường bắt buộc xuất hóa đơn và thu tiền qua máy POS của chính Mall đó (để kiểm soát doanh thu và thu tiền chiết khấu).
Máy POS k liên thông với hệ thống quản lý khi. 
Do đó khi KH thanh toán xong, thu ngân phải dùng hóa đơn đó để gõ lại vào hệ thống.
=> Đây là chứng từ nhập bù
*/
SELECT EXTRACT(HOUR FROM invoice_time::TIME) AS hour_of_day,
       COUNT(*) AS invoice_count
FROM masked_data.invoice
WHERE invoice_type = '552'
GROUP BY EXTRACT(HOUR FROM invoice_time::TIME)
ORDER BY hour_of_day;

-- [552] Các đơn phát sinh nhiều nhất ở Mall
SELECT b.door_type, b.channel, COUNT(i.invoice_id) AS cnt_order
FROM masked_data.invoice i
LEFT JOIN masked_data.branch b ON i.branch_code = b.location_code
WHERE i.invoice_type = '550'
GROUP BY b.door_type, b.channel
ORDER BY cnt_order DESC

--[551] Kênh bán: Shopee (6546 đơn), Haravan (4), Tiktok (1)
SELECT sale_channel, COUNT(*)
FROM masked_data.invoice
WHERE invoice_type = '551'
GROUP BY sale_channel

--[551] payment_status_label
/*
da_huy		29
that_bai	34
unknown_5	3
unknown_6	255
unknown_8	6229
unknown_9	1
*/
SELECT payment_status_label, COUNT(*)
FROM masked_data.invoice
WHERE invoice_type = '551'
GROUP BY payment_status_label

-- [551] Check shipping, delivery_date => shipping_parter, delivery_date, is_code chỉ có ở 551
SELECT invoice_type, 
       COUNT(shipping_partner_name) AS cnt_shipping_partner,
       COUNT(delivery_date) AS cnt_delivery_date,
       COUNT(*) FILTER (WHERE is_cod = 'true') AS cnt_is_cod,
       COUNT(*) AS cnt_invoice
FROM masked_data.invoice
GROUP BY invoice_type

----------------------------------------------------------------------------------------
-- 2. Số hóa đơn và doanh thu theo sale_channel. Có bao nhiêu hóa đơn không có kênh bán?
----------------------------------------------------------------------------------------
/*
sale_channel	số hd	doanh thu
---------------------------------------
Adayroi			378		909,469
Haravan			3		947,189
Shopee			6484	2,190,988,906
Tại cửa hàng	242605	128,813,295,797
Tiktok			216		56,890,430
NULL			2021	1,407,536,830

- Có 2021 hóa đơn không có kênh bán
- Doanh thu chủ yếu đến từ bán offline (Tại cửa hàng) ~ 97.2% tổng doanh thu
- Shopee là kênh có doanh thu lớn nhất kênh online ~ 97,4% tổng doanh thu online
- Haravan ra ít đơn nhất (3) nhưng doanh thu cao hơn kênh Adayroi (378)
*/
SELECT sale_channel, COUNT(*), SUM(CAST(actual_amount AS FLOAT)), ((SUM(CAST(actual_amount AS FLOAT)) / 132470568621)*100) AS phan_tram_dthu
FROM masked_data.invoice
WHERE (is_cancelled = 'false') AND (is_revenue_valid = 'true')
GROUP BY sale_channel

-- Tổng doanh thu của kênh online = 2,249,735,994. Phần trăm của từng kênh online / doanh thu đơn online
SELECT sale_channel, COUNT(*), ((SUM(CAST(actual_amount AS FLOAT)) / 2249735994) * 100) AS phan_tram_dthu_onl
FROM masked_data.invoice
WHERE (sale_channel IS NOT NULL) AND (sale_channel NOT LIKE '%Tại cửa hàng%') 
	AND (is_cancelled = 'false') AND (is_revenue_valid = 'true')
GROUP BY sale_channel

-------------------------------------------------------------------------------------------------------------------------------------
--3. 10 hóa đơn có actual_amount lớn nhất: invoice_number, ngày, branch_name, sale_channel, số tiền. Có hóa đơn nào bất thường không?
-------------------------------------------------------------------------------------------------------------------------------------
/*
- Đơn lớn nhất k có nv bán hàng
- Đơn lớn thứ 10 mua hàng qua Shopee, trạng thái thanh toán không rõ (unknown8)
- Đơn thứ 9 branch_name là Online HCM nhưng kênh bán là Tại cửa hàng (sau khi check thì Online HCM có nhiều đơn nhất từ kênh bán Tại cửa hàng)
- Có 3 đơn (đơn thứ 7, 9, 10) tồn tại 1 sản phẩm 0 đồng. Có thể là sale / hàng tặng kèm
 */

-- Liệt kê top 10 đơn (giảm dần)
SELECT invoice_number, invoice_date, branch_name, sale_channel, actual_amount  
FROM masked_data.invoice
ORDER BY actual_amount DESC
LIMIT 10

SELECT * FROM masked_data.invoice
ORDER BY actual_amount DESC
LIMIT 10

SELECT * FROM masked_data.invoice_detail

-- Liệt kê sản phẩm trong từng hóa đơn
SELECT * FROM masked_data.invoice_detail id
INNER JOIN masked_data.invoice i
ON id.invoice_id = i.invoice_id 
WHERE i.invoice_id = '20724554-aee0-4f6c-b313-4e40be729f94'

-------------------------------------------------------------------------------------------------------------------
--4. Đếm số điểm bán trong branch theo channel và area. Có bao nhiêu cửa hàng Retail đang hoạt động (status = 'Com')?
-------------------------------------------------------------------------------------------------------------------
/*
channel				area
----------------------------------
Event		12		[NULL]		2
Corp		5		Shopee		2
Warehouse	2		South		44
Ecom		8		WS			36
Wholesales	37		Middle		3
Retail		57		Tiktok		1
					Web			1
					North		31
					Lazada		1
					
Có 66 cửa hàng Retail đang hoạt động
 */

-- Số điểm bán theo channel/area
SELECT area, count(*)
FROM masked_data.branch b
GROUP BY b.area 

-- Số cửa hàng retail
SELECT count(*) FROM masked_data.branch
WHERE status = 'Com'

-------------------------------------------------------------------------------------
--5. Số khách hàng theo member_level_name trong bảng customer, kèm tỷ lệ % trên tổng.
-------------------------------------------------------------------------------------
/*
member_lv_name	count	tỷ lệ membership(%)
-----------------------------
Thỏ Bạc			95223	19.39
Thỏ Bạch Kim	4053	0.83
Thỏ Kim Cương	2033	0.41
Thỏ Nhí			362394	73.79
Thỏ Vàng		27399	5.58
*/

-- Đếm tổng có bao nhiêu KH theo member = 491,102
SELECT count(*) FROM masked_data.customer
WHERE member_level_name IS NOT NULL

-- Đếm từng member và tỷ lệ
SELECT member_level_name, count(*), round((count(*)/491102.0)*100, 2) AS ty_le_membership
FROM masked_data.customer
WHERE member_level_name IS NOT NULL
GROUP BY member_level_name 

--------------------------------------------------------------------------------------
--6. Trong item: số mẫu sản phẩm theo group_cat và gender. Nhóm nào có nhiều mẫu nhất?
--------------------------------------------------------------------------------------
/*
- Theo nhóm sản phẩm, nhóm 1 (Top) nhiều mẫu nhất:
01. Top (áo)					4467
03. Dress (đầm & yếm)			3204
04. Set (bộ)					2599
06. Others						2312
02. Bottom (quần & chân váy)	2216
05. Footwear					808
- Theo giới tính, nhóm bé gái có nhiều mẫu nhất. 
  Tuy nhiên, đây mới chỉ là số liệu theo data gốc, nhóm Unisex và Trẻ em có cả những sản phẩm dành cho bé gái/trai
Bé gái		7532
Bé trai		5078
Trẻ em		1605
Unisex		1164
(blank)		227
*/

SELECT group_cat, count(*) AS so_luong
FROM masked_data.item
GROUP BY group_cat 
ORDER BY so_luong DESC

SELECT gender, count(*) AS so_luong
FROM masked_data.item
GROUP BY gender
ORDER BY so_luong DESC

SELECT product_name, gender FROM masked_data.item
WHERE gender = 'Trẻ em' OR gender = 'Unisex'

------------------------------------------------------------------------------------
--7. Doanh thu, số hóa đơn và giá trị đơn trung bình (AOV) theo từng tháng năm 2025.
------------------------------------------------------------------------------------
/*
thang	tong_doanh_thu		so_hoa_don	aov
-------------------------------------------------
1		19516834824.0		31273		624079.39
2		4257738630.0		8655		491939.76
3		7022835559.0		13591		516726.92
4		11170038157.0		21104		529285.36
5		11636484435.0		21878		531880.63
6		11420971460.0		19149		596426.52
7		9290261717.0		16562		560938.40
8		11657225571.0		22294		522886.23
9		9639014653.0		20324		474267.60
10		10417564970.0		20048		519631.13
11		12853781293.0		26870		478369.23
12		13587817352.0		29959		453547.09

Tháng 12 và 1 có doanh thu lớn nhất (>13, 19 tỷ). Có thể do tính mùa vụ (sale cận tết)
*/

SELECT 
	EXTRACT(MONTH FROM (CAST(invoice_date AS DATE))) AS thang,
	SUM(actual_amount::NUMERIC) AS tong_doanh_thu,
	COUNT(*) AS so_hoa_don,
	ROUND((SUM(actual_amount::NUMERIC)/COUNT(*)), 2) AS aov
FROM masked_data.invoice
WHERE is_cancelled = 'false' and is_revenue_valid = 'true'
GROUP BY thang
ORDER BY tong_doanh_thu

---------------------------------------------------------------------------------
--8. Doanh thu theo thứ trong tuần (EXTRACT(ISODOW ...)). Ngày nào bán tốt nhất?
---------------------------------------------------------------------------------
/*
thu	doanh_thu
-----------------
7	29,002,373,110
6	28,603,586,976
5	16,300,582,026
4	14,698,949,233
3	15,154,687,650
2	14,383,684,509
1	14,326,705,117

Doanh thu lớn nhất rơi vào 2 ngày cuối tuần (t7, CN), gần gấp đôi những ngày còn lại
*/

SELECT 
	EXTRACT(ISODOW FROM CAST(invoice_date as DATE)) AS day_of_week,
	SUM(actual_amount::NUMERIC) AS doanh_thu
FROM masked_data.invoice
WHERE is_cancelled = 'false' AND is_revenue_valid = 'true'
GROUP BY day_of_week
ORDER BY day_of_week DESC

---------------------------------------------------------------------------------------
--9. Số hóa đơn theo khung giờ trong ngày (EXTRACT(HOUR ...)). Giờ cao điểm là giờ nào?
---------------------------------------------------------------------------------------
/*
Giờ cao điểm là khoảng giữa chiều (15h-16h) và tối (20-21h). Cao nhất là 20h
khung_gio	so_hoa_don
20			26414
21			26263
15			25096
16			23753
14			22458
19			20567
11			19262
17			18024
18			16514
13			15954
10			14793
12			11864
9			5412
22			2955
23			1324
8			1066
0			149
7			26
1			17
6			15
3			10
5			4
4			3
2			2
*/

SELECT 
	EXTRACT(HOUR FROM CAST(invoice_time as time)) AS khung_gio, 
	COUNT(*) AS so_hoa_don
FROM masked_data.invoice
GROUP BY khung_gio
ORDER BY so_hoa_don DESC

---------------------------------------------------------------------------------------
--10. Tỷ lệ hóa đơn có customer_id (khách thành viên) so với khách vãng lai, theo tháng.
---------------------------------------------------------------------------------------
/*
- KH vãng lai có nhiều hóa đơn hơn KH thành viên
- Tuy nhiên, nhóm KH thành viên đóng góp phần lớn doanh thu trong 10/12 tháng, đặc biệt là tháng 1.
Điều này cho thấy giá trị đơn của thành viên có xu hướng cao hơn khách vãng lai
	vang_lai	thanh_vien	dthu_vl	dthu_tv
1	50.59		49.41		35.37	64.63
2	63.84		36.16		51.47	48.53
3	60.39		39.61		48.19	51.81
4	59.62		40.38		48.26	51.74
5	60.99		39.01		47.49	52.51
6	59.02		40.98		47.41	52.59
7	63.99		36.01		51.42	48.58
8	59.17		40.83		44.80	55.20
9	63.36		36.64		48.68	51.32
10	59.44		40.56		47.04	52.96
11	57.99		42.01		44.81	55.19
12	68.91		31.09		49.80	50.20
*/

-- Đếm và tính tỷ lệ hóa đơn, doanh thu của 2 nhóm KH theo từng tháng 
SELECT 
	EXTRACT(MONTH FROM CAST(invoice_date AS DATE)) AS thang,
	ROUND(COUNT(CASE WHEN customer_id IS NULL THEN 1 END)* 100.0 /COUNT(*), 2) AS ty_le_don_vang_lai,
	ROUND(COUNT(CASE WHEN customer_id IS NOT NULL THEN 1 END)*100.0 /COUNT(*), 2) AS ty_le_don_tv,
	ROUND(SUM(
		CASE WHEN customer_id IS NULL THEN actual_amount::NUMERIC END)*100.0/SUM(actual_amount::NUMERIC), 2) 
		AS doanh_thu_vang_lai,
	ROUND(SUM(
		CASE WHEN customer_id IS NOT NULL THEN actual_amount::NUMERIC END)*100.0/SUM(actual_amount::NUMERIC), 2) 
		AS doanh_thu_tv
FROM masked_data.invoice
GROUP BY thang
ORDER BY thang

-------------------------------------------------------------------------------------
--11. Doanh thu theo area (North / South / Middle…) bằng cách nối invoice với branch.
-------------------------------------------------------------------------------------
/*
area	doanh_thu_theo_area
---------------------------
Middle	7,992,436,009
North	45,955,683,067
South	78,141,030,175
[NULL]	381419370.0
*/

SELECT b.area, SUM(i.actual_amount::NUMERIC) AS doanh_thu_theo_area
FROM masked_data.invoice i
LEFT JOIN masked_data.branch b 
ON i.branch_code = b.location_code
WHERE i.is_cancelled = 'false' AND i.is_revenue_valid = 'true'
GROUP BY b.area

-------------------------------------------------------------------
--12. Top 10 cửa hàng Retail theo doanh thu, kèm số hóa đơn và AOV.
-------------------------------------------------------------------
/*
cua_hang						doanh_thu		so_hd	aov
-------------------------------------------------------------------
PN - Vincom Đà Nẵng				6333095489.0	8844	71608949.45
PN - Sense City Phạm Văn Đồng	6203166029.0	9342	66400835.25
PN - Aeon Tân Phú S57			5575843380.0	8932	62425474.47
PN - Hai Bà Trưng				5257761018.0	5723	91870714.97
PN - Vạn Hạnh					4825102980.0	7212	66903812.81
PB - Aeon TH225 Long Biên		4717313470.0	8997	52432071.47
PB - Siêu Thị Aeon Long Biên	4059333314.0	4233	95897314.29
PN - Aeon Bình Tân S17			3918945564.0	6382	61406229.46
PN - Takashimaya				3829455400.0	4162	92009980.78
PB - Siêu Thị Aeon Hà Đông		3653224588.0	6352	57512981.55
*/

SELECT b.location_name as cua_hang,
	SUM(i.actual_amount::NUMERIC) AS doanh_thu,
	COUNT(*) AS so_hoa_don,
	ROUND((SUM(i.actual_amount::NUMERIC) * 100.0 / COUNT(*)), 2) AS aov
FROM masked_data.invoice i
LEFT JOIN masked_data.branch b 
ON i.branch_code = b.location_code
WHERE b.status = 'Com' AND i.is_cancelled = 'false' AND i.is_revenue_valid = 'true'
GROUP BY b.location_name
ORDER BY doanh_thu DESC
LIMIT 10

-------------------------------------------------------------------------------------------------------------
--13. Top 10 SKU bán chạy nhất theo tổng số lượng (invoice_detail nối sku): mã SKU, tên, màu, size, số lượng.
-------------------------------------------------------------------------------------------------------------
/*
ma_sku			ten											mau					size		so_luong
----------------------------------------------------------------------------------------------------
70032000		Quà tặng kẹo túi Cham quà bí mật - 70.032	Túi ngẫu nhiên		Free size	3259
33036040		Set 2 quần lót BG 33.036 (size 4)			Màu Ngẫu Nhiên		4Y-14-16kg	3242
33036020		Set 2 quần lót BG 33.036 (size 2)			Màu Ngẫu Nhiên		2Y-11-12kg	3019
33036060		Set 2 quần lót BG 33.036 (size 6)			Màu Ngẫu Nhiên		6Y-19-21kg	2946
22076000		Bao lì xì Rabity 22.076 (5c/tập)			Thỏ cam Rabity		Free size	2923
33036080		Set 2 quần lót BG 33.036 (size 8)			Màu Ngẫu Nhiên		8Y-23-25kg	2295
9710192410002	Túi cói bé gái - 971.019 (Be/Free size)		Be					Free size	2033
70033000		Quà tặng Sticker - 70.033					Sticker ngẫu nhiên	Free size	1765
				Voucher Momy/Kids Club/Member Aeon											1319
33036100		Set 2 quần lót BG 33.036					Màu Ngẫu Nhiên		10Y-27-30kg	1311
*/

SELECT s.sku AS ma_sku, id.product_name AS ten,
	s.color_name AS mau, s.size_name AS size, 
	COUNT(*) AS so_luong
FROM masked_data.invoice_detail id
LEFT JOIN masked_data.sku s
ON id.item_code = s.sku
WHERE id.product_name NOT LIKE '%đựng hàng%' AND id.product_name NOT LIKE '%Túi giấy%'
GROUP BY s.sku, id.product_name, s.color_name, s.size_name
ORDER BY so_luong DESC
LIMIT 10

---------------------------------------------------------------------------------------------------------
--14. Doanh thu dòng hàng (invoice_detail.total_amount) theo group_cat (nối invoice_detail → sku → item).
---------------------------------------------------------------------------------------------------------
/*
group_cat						doanh_thu
--------------------------------------------
01. Top (áo)					30376820214.0
02. Bottom (quần & chân váy)	23473299969.0
03. Dress (đầm & yếm)			38902499127.0
04. Set (bộ)					19135367833.0
05. Footwear					11749850110.0
06. Others						10605839821.0
[NULL]							1744313.0
*/

SELECT i.group_cat, SUM(id.total_amount::NUMERIC) AS doanh_thu
FROM masked_data.invoice_detail id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku
LEFT JOIN masked_data.item i 
ON s.item_no = i.item
GROUP BY i.group_cat

----------------------------------------------------------------------------------
--15. Doanh thu theo item.gender (Bé gái, Bé trai, Trẻ em, Unisex) và theo season.
----------------------------------------------------------------------------------
/*
gender		doanh_thu
--------------------------
(blank)		236380350.0
[NULL]		910301571.0
Trẻ em		30499034341.0
Unisex		100936478347.0
Bé trai		265826213863.0
Bé gái		418682083510.0

season			doanh_thu
------------------------------
[NULL]			910301571.0
Year-round		54982108323.0
Others			102772053869.0
Fall - Winter	123171535172.0
Spring - Summer	535254493047.0
*/

SELECT item.gender, SUM(i.actual_amount::NUMERIC) AS doanh_thu
FROM masked_data.invoice i 
LEFT JOIN masked_data.invoice_detail id
ON i.invoice_id = id.invoice_id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku 
LEFT JOIN masked_data.item 
ON s.item_no = item.item
WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
GROUP BY item.gender
ORDER BY doanh_thu

SELECT item.season, SUM(i.actual_amount::NUMERIC) AS doanh_thu
FROM masked_data.invoice i 
LEFT JOIN masked_data.invoice_detail id
ON i.invoice_id = id.invoice_id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku 
LEFT JOIN masked_data.item 
ON s.item_no = item.item
WHERE i.is_revenue_valid = 'true' AND i.is_cancelled = 'false'
GROUP BY item.season
ORDER BY doanh_thu

-----------------------------------------------------------------------------------------
--16. Doanh thu theo size (sku.size_name) cho nhóm 01. Top (áo). Size nào bán nhiều nhất?
-----------------------------------------------------------------------------------------
/*
Size 11Y-30-32kg doanh thu cao nhất, cũng là size có số lượng bán nhiều nhất

size_name	doanh_thu		sl
---------------------------------
6Y-19-21kg	43750375150.0	31692
4Y-14-16kg	42871436762.0	30570
8Y-23-25kg	36093774506.0	26351
10Y-27-30kg	29503894380.0	21909
(blank)		21482926555.0	23823
12Y-32-34kg	20303283213.0	15002
2Y-11-12kg	14248456195.0	11197
5Y-17-19kg	9804761344.0	5992
14Y-35-37kg	8731343630.0	5807
3Y-12-13kg	5909959780.0	4403
7Y-21-23kg	2511886715.0	1820
1Y-9-11kg	628682336.0		545
9Y-25-27kg	578369141.0		332
Free size	136978250.0		203
11Y-30-32kg	57273510.0		48
S			34851900.0		25
L			12062750.0		12
M			11815400.0		16
XL			4933600.0		5
13Y-33-35kg	1268000.0		1
*/

SELECT s.size_name, SUM(i.actual_amount::NUMERIC) AS doanh_thu, COUNT(*) AS sl
FROM masked_data.invoice i 
LEFT JOIN masked_data.invoice_detail id  
ON i.invoice_id = id.invoice_id 
LEFT JOIN masked_data.sku s
ON id.item_code = s.sku
LEFT JOIN masked_data.item i2 
ON s.item_no = i2.item
WHERE i2.category = '01. Top (áo)'
GROUP BY s.size_name
ORDER BY doanh_thu DESC

--------------------------------------------------------------------------------------
--17. Có bao nhiêu dòng invoice_detail có quantity < 0? Chúng thuộc loại hóa đơn nào?
--------------------------------------------------------------------------------------
/*
invoice_detail có 730,888 dòng. Trong đó có 17,235 dòng có quantity < 0, thuộc loại hóa đơn 553
*/
SELECT i.invoice_type, COUNT(*)
FROM masked_data.invoice_detail id 
LEFT JOIN masked_data.invoice i 
ON id.invoice_id = i.invoice_id 
WHERE id.quantity::NUMERIC < 0
GROUP BY i.invoice_type 

--------------------------------------------------------------------------------------
--18. Tìm các item_code trong invoice_detail không có trong sku (LEFT JOIN … IS NULL). 
--Có bao nhiêu mã, bao nhiêu dòng? Nhìn kỹ các mã đó — có điều gì lạ?
--------------------------------------------------------------------------------------
/*
Các mã item_code không có trong sku: VCMOMY, 67200425-TR-FREESIZE, 68100125-DE-27, 98300924-BA-26
- VCMOMY: mã voucher
- Các mã còn lại, chỉ có 3 dòng tương đương 3 mã, có cấu trúc <mã sp>-<màu>-<size>. 
Có khả năng là dữ liệu nhập sai định dạng, hoặc cấu trúc dữ liệu cũ/mới chưa cập nhập
*/

SELECT DISTINCT(id.item_code)
FROM masked_data.invoice_detail id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku
WHERE s.sku IS NULL

-- Kiểm tra 3 mã còn lại tìm cấu trúc mã
SELECT *
FROM masked_data.invoice_detail id 
LEFT JOIN masked_data.sku s 
ON id.item_code = s.sku
WHERE s.sku IS NULL AND id.item_code != 'VCMOMY'

----------------------------------------------------------------------------------------------------------
--19. Đếm NULL hoặc chuỗi rỗng ở các cột customer_id, sale_channel, member_level, branch_code của invoice.
----------------------------------------------------------------------------------------------------------

/*
customer_id	sale_channel	member_lv	branch_code
151,743		2,023			151,730		0
*/

SELECT 
	COUNT(CASE WHEN customer_id IS NULL THEN 1 END) AS customer_id,
	COUNT(CASE WHEN sale_channel IS NULL THEN 1 END) AS sale_channel,
	COUNT(CASE WHEN member_level IS NULL THEN 1 END) AS member_level,
	COUNT(CASE WHEN branch_code IS NULL THEN 1 END) AS branch_code
FROM masked_data.invoice 

-----------------------------------------------------------------------------------------
--20. So sánh tổng invoice_detail.total_amount với invoice.total_amount trên từng hóa đơn. 
--Bao nhiêu hóa đơn lệch? Lệch nhiều nhất bao nhiêu?
-----------------------------------------------------------------------------------------
/*
Có tổng 74/251,945 hóa đơn lệch. Lệnh nhiều nhất là 2,691,000
*/

SELECT i.total_amount, id.total_amount, ABS(i.total_amount::NUMERIC-id.total_amount::NUMERIC) AS chenh_lech
FROM masked_data.invoice i 
LEFT JOIN (
	SELECT invoice_id, SUM(total_amount::NUMERIC) AS total_amount
	FROM masked_data.invoice_detail id
	GROUP BY invoice_id
) id
ON i.invoice_id = id.invoice_id 
WHERE i.total_amount::NUMERIC != id.total_amount::NUMERIC
ORDER BY chenh_lech DESC
