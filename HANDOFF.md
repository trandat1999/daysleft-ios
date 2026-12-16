# Bàn giao sang MacBook (16/12/2026)

Ghi chú để tiếp tục trên Mac, từ phiên review "sẵn sàng lên store" chạy trên Windows. Đọc file này cùng `CLAUDE.md` và `PLAN.md`. Xóa file này khi các mục bên dưới đã xong.

## Trạng thái ba repo

Mọi thay đổi đã được merge vào nhánh chính.

| Repo | Nhánh chính | Đã merge gần đây |
|---|---|---|
| daysleft-android | `master` | #4 sửa lỗi sync (`storeUrl: null`), crash theme một màu, gán theme bị khóa khi thêm ngày lễ. #5 chỉnh giao diện trước khi lên store, ẩn "Watch ad" khi quảng cáo tắt. |
| daysleft-admin | `main` | #3 migration `V5__launch_defaults.sql`: tắt thông báo seed viết cho dev, hạ `softMinVersion` xuống 1.0.0. **Chưa chạy thử. Cần deploy rồi kiểm tra.** |
| daysleft-ios | `main` | #3 `PresetTheme.id` có thêm tham số `canUse`: thêm ngày lễ không còn gán theme bị khóa. **Chưa build.** |

Backend tạm chạy trong mạng LAN ở cổng 8180 trên server LAN, truy cập qua SSH tunnel do chủ project tự mở. Sau này sẽ chuyển sang Cloudflare Tunnel. Trên simulator iOS, `127.0.0.1` trỏ tới chính máy Mac. Vì vậy chỉ cần mở tunnel trên Mac và đặt `DAYSLEFT_API_BASE_URL` trong `Config/Shared.xcconfig`. Không commit giá trị thật.

## Việc cần làm trên Mac, theo thứ tự

1. **Build và chạy test lần đầu**
   - Chạy `xcodegen generate`, sau đó build cả hai target và chạy test (lệnh có trong `CLAUDE.md`).
   - Test mới cần qua: `CatalogTests.lockedPresetThemeFallsBack`.
   - iOS chưa từng được build sau các thay đổi về catalog và quảng cáo. Có lỗi biên dịch thì sửa trước.

2. **Kiểm tra bản sửa gán theme trên simulator**
   - Thêm ngày lễ "New Year's Day" (theme gợi ý là `midnight`, loại cần xem quảng cáo).
   - Sự kiện phải dùng theme mặc định và không hiện báo "theme đã hết hạn".

3. **Ẩn "Watch ad" khi không có quảng cáo (giống Android #5)**
   - **Lỗi:** server hiện để tắt mọi vị trí quảng cáo, nhưng `ThemePickerView` (badge `.rewarded` → "Watch ad") và `RewardPromptView` vẫn mời xem quảng cáo. Bấm vào thì không có quảng cáo nào.
   - **Cách sửa:** chỉ hiện "Watch ad" khi có vị trí rewarded đang bật cho đúng loại mở khóa, tức `config.ads.masterEnabled`, `placement.enabled` và có ad unit. Có thể tái dùng logic `rewardedPlacement` / `unitID` trong `AdCenter`. Nếu không có thì hiện "Pro" và mở paywall.
   - **Áp dụng cho:** thẻ theme, gói sticker, hộp thoại theme hết hạn, nút xóa dấu DaysLeft khi chia sẻ, widget lớn, ô sự kiện thêm.
   - Trên Android, hàm tương ứng là `offersRewarded` trong `domain/config/PlacementMatch.kt`.

4. **Khai báo quyền riêng tư (PrivacyInfo và ATT chưa khớp)**
   - `Shared/PrivacyInfo.xcprivacy` đang ghi `NSPrivacyTracking = false` và không khai báo loại dữ liệu thu thập nào.
   - Trong khi đó app dùng AdMob và xin quyền theo dõi qua ATT (`NSUserTrackingUsageDescription`).
   - Cần khai báo đúng: tracking, các domain dùng để tracking, và các loại dữ liệu (định danh thiết bị, dữ liệu quảng cáo, dữ liệu sử dụng, chẩn đoán).
   - Đây là lựa chọn ảnh hưởng tới nhãn quyền riêng tư trên App Store. **Hỏi chủ project trước khi chốt.**

5. **Đối chiếu giao diện với Android**
   - Android vừa có: onboarding có hình minh họa; màn chi tiết đưa Ghim và Sửa lên thanh trên cùng và bỏ dòng số ngày lặp; thẻ theme có số đếm mẫu; Settings chia nhóm.
   - Xem iOS còn thiếu gì. Mọi thay đổi giao diện phải hỏi chủ project trước khi làm.

## Đã kiểm tra, không cần làm lại

- Mã AdMob test chỉ dùng ở bản Debug. `AdCenter.unitID` trả về `nil` ở Release khi ad unit còn trống.
- Model Swift khai báo `storeUrl` là optional, nên iOS không gặp lỗi `storeUrl: null` như Android.

## Việc còn lại trước khi lên store (chung cả hai nền tảng)

- **API public chạy HTTPS** (Cloudflare Tunnel) để thay cho tunnel trong mạng LAN.
- **Quảng cáo:** cần AdMob app id và ad unit thật, rồi bật các vị trí trên admin.
- **RevenueCat:** cần khóa public SDK, sản phẩm `com.datnuclear.daysleft.monthly`, `.yearly`, `.lifetime`, và entitlement `pro`.
- **Tài sản store:**
  - Icon hiện khác nhau giữa iOS và Android.
  - Icon 512px, feature graphic, ảnh chụp màn hình.
- **Google Play:** chạy closed testing với 12 tester trong 14 ngày.
- **Trang pháp lý** đã có trên GitHub Pages (`daysleft-legal`). Email liên hệ: daysleft.nuclear@gmail.com.

## Quy tắc làm việc với chủ project

- Trả lời bằng tiếng Việt. Giao diện bằng tiếng Anh, comment trong code bằng tiếng Anh.
- Chỉ commit khi được yêu cầu. Dùng Conventional Commits, mỗi việc một nhánh riêng, mở PR vào `main`.
- Không commit `.xcodeproj`, khóa bí mật, hoặc URL server thật.
