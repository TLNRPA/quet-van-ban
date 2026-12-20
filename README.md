# Quét Văn Bản

App Android quét giấy tờ HR (hợp đồng, đơn từ, CCCD), đặt tên file theo barcode/mã nhân viên, xuất PDF/Word/text và gửi email. Mọi xử lý chạy trên máy.

**Build APK bằng GitHub (không cần cài Flutter):**
1. Tạo repo trên GitHub (nên để Private), rồi trong thư mục này chạy: `git init`, `git add .`, `git commit -m "Quet Van Ban"`, `git branch -M main`, `git remote add origin https://github.com/<tài-khoản>/<repo>.git`, `git push -u origin main`. Hoặc trên trang repo chọn **Add file > Upload files** và kéo thả toàn bộ nội dung thư mục (kể cả thư mục `.github`).
2. Mở tab **Actions** của repo, chờ workflow **Build APK** chạy xong (khoảng 10–15 phút). Muốn chạy lại thì bấm **Run workflow**.
3. Bấm vào lần chạy, kéo xuống **Artifacts**, tải `quet-van-ban-<số>` (file .zip), giải nén ra file `.apk`.

**Cài lên Android:** chép file `.apk` vào điện thoại, mở bằng **File của bạn**, cho phép **Cài ứng dụng không rõ nguồn gốc** khi máy hỏi (Samsung: tạm tắt **Trình chặn tự động** nếu bị chặn).

**Lưu ý:** APK ký bằng debug key, chỉ để dùng nội bộ. Thư viện `syncfusion_flutter_pdf` dùng theo giấy phép Syncfusion Community (miễn phí cho cá nhân và công ty doanh thu dưới 1 triệu USD/năm; công ty lớn hơn cần giấy phép riêng). Xem `GIOI_HAN.md` để biết các giới hạn đã biết.
