## Giải thích DAX Measures

### 1. Nhóm chỉ số kinh doanh 

| Measure | Công thức DAX | Giải thích ý nghĩa |
| :--- | :--- | :--- |
| Doanh thu thuần | `CALCULATE(SUM('public fact_invoice'[actual_amount]), 'public fact_invoice'[invoice_type] <> 553)` | Tổng doanh thu thực thu sau chiết khấu từ các hóa đơn bán hàng hợp lệ (loại trừ chứng từ trả hàng 553). |
| DT thuần theo sp | `CALCULATE(SUMX(VALUES('public fact_sales_line'[invoice_id]), CALCULATE(AVERAGE('public fact_sales_line'[actual_amount]))), 'public fact_sales_line'[invoice_type] <> 553)` | Doanh thu thuần sử dụng cho trang sản phẩm (do bảng fact_invoice không có quan hệ trực tiếp với dim_product) |
| Số hóa đơn | `CALCULATE(DISTINCTCOUNT('public fact_invoice'[invoice_id]), 'public fact_invoice'[invoice_type] <> 553)` | Tổng số đơn hàng phát sinh thành công, đếm duy nhất theo mã hóa đơn. |
| Số lượng bán | `CALCULATE(SUM('public fact_sales_line'[quantity]), 'public fact_sales_line'[quantity] > 0, 'public fact_sales_line'[invoice_type] <> 553)` | Tổng số đơn vị sản phẩm đã bán ra (`quantity > 0`). |
| Số lượng trả | `CALCULATE(ABS(SUM('public fact_sales_line'[quantity])), 'public fact_sales_line'[quantity] < 0)` | Tổng số đơn vị sản phẩm bị khách hoàn trả (`quantity < 0`), lấy trị tuyệt đối để hiển thị số dương. |
| Tổng giảm giá | `CALCULATE(SUM('public fact_invoice'[discount_amount]), 'public fact_invoice'[invoice_type] <> 553)` | Tổng giá trị tiền chiết khấu, khuyến mãi đã áp dụng trên các hóa đơn bán hàng. |

### 2. Nhóm chỉ số hiệu suất đơn hàng và vận hành

| Measure | Công thức DAX | Giải thích ý nghĩa |
| :--- | :--- | :--- |
| AOV <br>*(Average Order Value)* | `DIVIDE([Doanh thu thuần], [Số hóa đơn])` | Giá trị trung bình của một hóa đơn |
| UPT <br>*(Units Per Transaction)* | `DIVIDE([Số lượng bán], [Số hóa đơn])` | Số lượng sản phẩm trung bình khách mua trên mỗi hóa đơn |
| ASP <br>*(Average Selling Price)* | `DIVIDE([Doanh thu thuần], [Số lượng bán])` | Đơn giá bán trung bình của một sản phẩm |
| Tỷ lệ trả hàng | `DIVIDE([Số lượng trả], [Số lượng bán])` | Tỷ trọng số lượng hàng bị hoàn trả trên tổng số lượng hàng bán ra |
| Tỷ lệ giảm giá | `DIVIDE([Tổng giám giá], [Tổng tiền hàng gốc])` | Tỷ trọng số tiền chiết khấu trên tổng giá trị hàng hóa niêm yết ban đầu |

### 3. Nhóm công thức tính thời gian

| Measure | Công thức DAX | Giải thích ý nghĩa |
| :--- | :--- | :--- |
| DT tháng trước | `CALCULATE([Doanh thu thuần], DATEADD('public dim_date'[date_key], -1, month))` | Doanh thu thuần của kỳ liền kề trước đó 1 tháng |
| Chênh lệch DT MoM | `[Doanh thu thuần] - [DT tháng trước]` | Mức chênh lệch doanh thu tuyệt đối (tính bằng đồng) giữa tháng hiện tại và tháng trước |
| DT lũy kế năm | `TOTALYTD([Doanh thu thuần], 'public dim_date'[date_key])` | Doanh thu cộng dồn từ ngày đầu năm đến thời điểm đang xét |
| DT trung bình động 7 ngày | `AVERAGEX(DATESINPERIOD('public dim_date'[date_key], LASTDATE('public dim_date'[date_key]), -7, day), [Doanh thu thuần])` | Doanh thu bình quân trong 7 ngày gần nhất |
| KPI_... tháng trước <br> (8 measures) | `CALCULATE([<Chỉ số gốc>], DATEADD('public dim_date'[date_key], -1, MONTH))` | Nhóm measure trung gian lưu trữ giá trị tháng trước của 8 chỉ số (`% DT thành viên`, `AOV`, `ASP`, `Số hóa đơn`, `Số khách`, `Tỷ lệ giảm giá`, `Tỷ lệ trả hàng`, `UPT`) để phục vụ tính toán biến động `MoM` |

### 4. Nhóm MoM và YoY

| Measure | Công thức DAX | Giải thích ý nghĩa |
| :--- | :--- | :--- |
| Tăng trưởng tương đối (`% MoM` – Tỷ lệ) | • `MoM Doanh thu = MoM_Perc([Doanh thu thuần])`<br>• `% MoM DT lũy kế năm = MoM_Perc([DT lũy kế năm])`<br>• `% MoM DTT theo sp = MoM_Perc([DT thuần theo sp])`<br>• `% MoM AOV`, `% MoM ASP`, `% MoM Số hóa đơn`, `% MoM UPT` (`DIVIDE(Hiện tại - Trước, Trước)`) | Tính phần trăm tăng/giảm tương đối so với tháng trước cho các chỉ số dạng số lượng và tiền tệ. |
| Biến động điểm phần trăm (`% MoM` – Chênh lệch) | • `% MoM % DT thành viên = [% DT thành viên] - [KPI_% DT thành viên tháng trước]`<br>• `% MoM Tỷ lệ giảm giá = [Tỷ lệ giảm giá] - [KPI_Tỷ lệ giảm giá tháng trước]`<br>• `% MoM Tỷ lệ trả hàng = [Tỷ lệ trả hàng] - [KPI_Tỷ lệ trả hàng tháng trước]` | Tính chênh lệch tuyệt đối (điểm phần trăm) giữa hai tháng đối với các chỉ số vốn đã ở dạng tỷ lệ `%`. |
| Tăng trưởng cùng kỳ (`% YoY`) | • `% YoY Doanh thu = YoY_Perc([Doanh thu thuần])`<br>• `% YoY AOV = YoY_Perc([AOV])`<br>• `% YoY ASP = YoY_Perc([ASP])`<br>• `% YoY Số hóa đơn = YoY_Perc([Số hóa đơn])`<br>• `% YoY UPT = YoY_Perc([UPT])` | Đo lường mức tăng trưởng so với đúng khoảng thời gian đó của năm trước (`EDATE -12`), giúp loại bỏ yếu tố mùa vụ. |

### 5. Nhóm phân tích hành vi khách hàng (lọc bỏ khách vãng lai)

| Measure | Công thức DAX | Giải thích ý nghĩa |
| :--- | :--- | :--- |
| Tổng số khách | `CALCULATE(DISTINCTCOUNT('public fact_invoice'[customer_id]), 'public fact_invoice'[invoice_type] <> 553, 'public fact_invoice'[customer_id] <> "guest")` | Tổng số khách hàng thành viên có phát sinh giao dịch trong kỳ lọc |
| Số khách RFM | `CALCULATE(DISTINCTCOUNT('public dim_customer'[customer_id]), 'public dim_customer'[customer_id] <> "guest")` | Tổng số khách hàng thành viên được phân nhóm theo mô hình RFM |
| DT khách thành viên | `CALCULATE([Doanh thu thuần], 'public fact_invoice'[customer_id] <> "guest")` | Tổng doanh thu đóng góp bởi nhóm khách hàng thành viên |
| % DT thành viên | `DIVIDE([DT khách thành viên], [Doanh thu thuần])` | Tỷ trọng doanh thu từ khách thành viên trên tổng doanh thu toàn hệ thống |
| Số khách quay lại | `CALCULATE(COUNTROWS(FILTER(VALUES('public fact_invoice'[customer_id]), [Số hóa đơn] >= 2)), 'public fact_invoice'[customer_id] <> "guest", 'public fact_invoice'[invoice_type] <> 553)` | Số lượng khách hàng thành viên phát sinh từ 2 hóa đơn trở lên trong giai đoạn phân tích |
| Tỷ lệ khách quay lại | `DIVIDE([Số khách quay lại], [Tổng số khách])` | Tỷ lệ phần trăm khách hàng quay lại mua sắm nhiều lần trên tổng số khách thành viên. |
| % DT khách quay lại | `VAR DT_QuayLai = CALCULATE([Doanh thu thuần], 'public dim_customer'[num_order] >= 2, 'public dim_customer'[customer_id] <> "guest") RETURN DIVIDE(DT_QuayLai, [DT khách thành viên])` | Tỷ trọng doanh thu mà nhóm khách hàng trung thành (mua từ 2 đơn trở lên) đóng góp trong tổng doanh thu thành viên |
| Tỷ lệ giữ chân | `DIVIDE(SoKhachHienTai, QuyMoCohortGoc)` *(so sánh số khách hoạt động tại `Kcach từ tháng mua đầu tiên = n` với tập khách gốc tại tháng `0`)* | Đo lường tỷ lệ phần trăm khách hàng của từng nhóm tháng mua đầu tiên (`Cohort Month`) tiếp tục quay lại giao dịch sau `n` tháng. |

### 6. Nhóm công thức xếp hạng và công thức hỗ trợ trực quan hóa

| Measure | Công thức DAX | Giải thích ý nghĩa |
| :--- | :--- | :--- |
| Hạng cửa hàng | `IF(ISINSCOPE('public dim_store'[location_name]) && NOT(ISBLANK([Doanh thu thuần])), RANKX(ALLSELECTED('public dim_store'[location_name]), [Doanh thu thuần], , DESC, DENSE))` | Xếp hạng tự các chi nhánh từ cao xuống thấp theo doanh thu thuần trong phạm vi bộ lọc đang chọn |
| Hạng sản phẩm | `IF(ISINSCOPE('public dim_product'[product_name]) && NOT(ISBLANK([DT thuần theo sp])), RANKX(ALLSELECTED('public dim_product'[product_name]), [DT thuần theo sp], , DESC, DENSE))` | Xếp hạng thứ tự các mã sản phẩm bán chạy nhất theo doanh thu thuần |
| DT Top N Sản phẩm | `IF([Hạng sản phẩm] <= 'Top N'[Top N Value], [DT thuần theo sp])` | Chỉ hiển thị doanh thu của nhóm `N` sản phẩm dẫn đầu dựa trên tham số `Top N` người dùng nhập trên giao diện |
| DT Bottom N Sản phẩm | `VAR HangNguoc = IF(ISINSCOPE('public dim_product'[product_name]) && [DT thuần theo sp] > 0, RANKX(FILTER(ALLSELECTED('public dim_product'[product_name]), [DT thuần theo sp] > 0), [DT thuần theo sp], , ASC, DENSE)) RETURN IF(HangNguoc <= 'Top N'[Top N Value], [DT thuần theo sp])` | Xếp hạng ngược từ thấp lên cao (loại bỏ sản phẩm doanh thu bằng 0) để lọc ra `N` sản phẩm có doanh thu thấp nhất. |
| Tên điểm bán | `VAR TenCH = SELECTEDVALUE('public dim_store'[location_name], "Nhiều điểm bán") VAR KhuVuc = SELECTEDVALUE('public dim_store'[area], "") VAR MatBang = SELECTEDVALUE('public dim_store'[door_type], "") RETURN TenCH & " (" & KhuVuc & " - " & MatBang & ")"` | Tạo tiêu đề động trên trang Chi tiết điểm bán, tự động ghép tên cửa hàng kèm khu vực và loại mặt bằng |
| Tô màu cuối tuần | `IF(SELECTEDVALUE('public dim_date'[is_weekend]) = TRUE(), "#4B49AC", "#7DA0FA")` | Trả về mã màu tím đậm (`#4B49AC`) cho Thứ 7, Chủ Nhật và xanh nhạt (`#7DA0FA`) cho ngày thường để làm nổi bật nhịp mua sắm cuối tuần trên biểu đồ cột |
