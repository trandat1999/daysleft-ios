# DaysLeft — quy tắc làm việc

Đọc `PLAN.md` trước khi sửa code. Làm từng giai đoạn; không nhảy giai đoạn khi tiêu chí hoàn thành chưa đạt và chưa được xác nhận.

## Việc đã chốt

- Bundle ID: `com.datnuclear.daysleft`
- App Group: `group.com.datnuclear.daysleft`
- Widget: `com.datnuclear.daysleft.widget`
- iOS tối thiểu: 17. Giao diện tiếng Anh. Trao đổi với chủ project: tiếng Việt. Comment trong code: tiếng Anh.
- Ngách mặc định: cặp đôi và cột mốc cá nhân. Ngày 29/2 lặp lại rơi vào 28/2 ở năm không nhuận.
- Store dùng chung tên `DaysLeft` trong App Group. Không đặt `@Attribute(.unique)`. Mọi thuộc tính SwiftData có giá trị mặc định.

## Quy tắc

- Commit nhỏ, thông điệp kiểu Conventional Commits. Không commit `.xcodeproj`; chỉ commit `project.yml`.
- Không thêm thư viện ngoài danh sách trong `PLAN.md` (SwiftUI, WidgetKit, SwiftData, RevenueCat, UserNotifications) nếu chưa hỏi.
- Không commit khóa bí mật. Khóa RevenueCat public SDK nằm trong `DaysLeft/Config/AppConfig.swift` và được đánh dấu là public. Khi giá trị còn chứa `REPLACE`, app dùng StoreKit 2 trực tiếp để test bằng file StoreKit.
- Không hard-code giá. Lấy `displayPrice` / `localizedPriceString` từ StoreKit hoặc RevenueCat.
- Logic ngày giờ nằm ở `Shared/Utilities` và phải có unit test. Không sửa test cho qua mà không giải thích.
- Code dùng chung app và widget chỉ đặt trong `Shared/`.
- Không reload widget mỗi giây hoặc mỗi phút. Timeline có mốc nửa đêm; sự kiện có giờ và còn dưới 24 giờ dùng `Text(_:style: .timer)`.
- Ảnh nền: cạnh dài tối đa 1000px, JPEG, trước khi lưu.
- Trước khi báo hoàn thành trên máy Mac: `xcodegen generate`, build cả hai target, chạy test. Nêu rõ phần chưa kiểm được trên máy thật (widget, notification, CloudKit, sandbox mua hàng).
- Khi gặp lựa chọn sản phẩm chưa được chốt, hỏi thay vì tự đổi hướng.

## Lệnh

```bash
xcodegen generate
xcodebuild -scheme DaysLeft -destination 'platform=iOS Simulator,name=iPhone 16' build
xcodebuild -scheme DaysLeft -destination 'platform=iOS Simulator,name=iPhone 16' test
```

Chọn Team ký trong Xcode trước khi chạy trên máy thật. App Group và App ID phải được tạo trên Developer Portal.
