# Star Schema – Green Shop

## Grain dự kiến
Một dòng sản phẩm trong một đơn hàng (order line). Chỉ chốt sau khi
kiểm tra tính duy nhất của `Mã đơn hàng` + `Mã mặt hàng`. Nếu một đơn
có thể có nhiều dòng cùng mặt hàng, cần tìm khóa dòng chi tiết khác.

## Dimension dự kiến
- `DIM_DATE`: ngày, tháng, quý, năm, thứ.
- `DIM_CUSTOMER`: mã khách hàng và thuộc tính khách hàng.
- `DIM_PRODUCT`: mã mặt hàng, tên mặt hàng, mã/tên nhóm hàng.
- `DIM_TIME`: ca, giờ; chỉ tách riêng nếu có giá trị phân tích.
- `DIM_CUSTOMER_SEGMENT`: chỉ tách nếu danh mục phân khúc cần quản lý độc lập.

## Fact dự kiến
- `FACT_SALES`: khóa dimension, mã đơn hàng (degenerate dimension),
  số lượng, đơn giá và measures đã được xác minh.

## Chưa chốt
Các trường tổng hợp, `F1`, `TG`, `Box`, giá nhập và lợi nhuận cần
kiểm tra định nghĩa, grain và công thức trước khi đưa vào Fact.
