# Giới hạn đã biết

1. **Cần Google Play Services.** Trình quét tài liệu (bắt 4 mép giấy, lọc ảnh) của ML Kit chạy qua Google Play Services và tải module lần đầu dùng. Máy không có Play Services thì không quét bằng camera được, nhưng vẫn dùng được Nhập ảnh.
2. **Giao diện màn hình chụp là của Google.** Khi bấm nút chụp, app mở trình quét ML Kit (giao diện theo ngôn ngữ máy). App không tự vẽ khung camera riêng.
3. **Khổ giấy** (A4, Letter, CCCD, Tự do) quyết định khổ trang PDF. Ảnh được đặt vừa khổ, giữ tỉ lệ; không cắt theo khổ.
4. **OCR chỉ chữ Latin/tiếng Việt in.** Chữ viết tay, con dấu, bảng biểu phức tạp nhận dạng kém. File Word giữ thứ tự đoạn văn, không giữ định dạng, bảng, hình.
5. **PDF nhập từ máy:** không xem được ảnh thu nhỏ từng trang và không OCR được PDF dạng ảnh scan; chỉ lấy được chữ có sẵn trong PDF dạng chữ. Sắp xếp/xoá trang PDF hiển thị theo số trang.
6. **Chất lượng ảnh** (trang Tôi) chỉ áp dụng cho ảnh nhập từ thư viện. Ảnh chụp bằng trình quét giữ chất lượng của máy. Trang xoay sẽ được lưu dạng PNG nên file có thể lớn hơn.
7. **Gửi email** mở Gmail/Outlook với file đính kèm sẵn; bạn tự bấm Gửi. Nếu máy không có app mail, app mở bảng Chia sẻ thay thế. Một số app mail giới hạn dung lượng đính kèm (Gmail ~25 MB).
8. **Sao lưu .zip** được tạo trong bộ nhớ; kho tài liệu quá lớn (vài trăm MB) có thể chậm hoặc thiếu bộ nhớ.
9. **Biến {stt}** là bộ đếm tăng dần chung cho cả app, không reset theo ngày.
10. **Chưa thử trên điện thoại thật.** Code đã qua `flutter analyze` và kiểm thử phần tạo PDF/Word/đặt tên trên máy tính, nhưng chưa build APK hay chạy thử trên máy Android.
