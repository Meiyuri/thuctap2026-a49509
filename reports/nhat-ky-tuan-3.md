## Nhật ký tuần 3
Đã tìm được ý nghĩa của invoice_type:
- 550: Chứng từ bán hàng thông thường
- 551: Chứng từ bán hàng online
- 552: Chứng từ nhập bù
- 553: chứng từ đổi/ trả hàng
Học được nghiệp vụ mới: thanh toán bằng POS tại TTTM. Ở Mall thường bắt buộc xuất hóa đơn và thu tiền qua máy POS của chính Mall đó (để kiểm soát doanh thu và thu tiền chiết khấu).
Máy POS k liên thông với hệ thống quản lý kho. Do đó khi KH thanh toán xong, thu ngân phải dùng hóa đơn đó để gõ lại vào hệ thống.

Biết cách dùng window function. Window function có thể truy vấn kết quả thành nhiều dòng thay vì 1 dòng như aggregate function 
Biết cách tạo bảng ảo như WITH AS và VIEW. WITH AS tạo bảng tạm thời ở mỗi lần chạy và không lưu vào data gốc. VIEW tạo bảng ảo với 1 lần CREATE, sau đó có thể dùng tiếp mà không cần chạy lại, có thể xóa, sửa và không làm ảnh hưởng đến data gốc.

Học được khái niệm mới:
- AOV: giá trị đơn trung bình = tổng doanh thu / tổng số đơn hàng
- Cohort: nhóm KH có đặc điểm chung nào đó
- RFM (Recency - Frequency - Monetary):
  + Recency: khoảng cách từ ngày mua gần nhất đến hiện tại 
  + Frequency: số lần KH mua hàng trong khoảng tgian nhất định
  + Monetary: tổng số tiền KH đã chi trong khoảng tgian nhất định 
- UPT (Unit Per Transaction): số lượng trung bình của các mặt hàng trong bất kỳ giao dịch nào.
- UPT = số lượng mặt hàng được mua / số lượng giao dịch
Học thêm hàm mới: COALESCE() trả về giá trị đầu tiên nếu không null. self JOIN
