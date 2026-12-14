# DaysLeft iOS: Kế hoạch triển khai chi tiết

*Tài liệu này viết để đưa cho Claude Code làm việc. Lưu thành PLAN.md ở thư mục gốc project, và rút gọn phần Quy tắc làm việc thành CLAUDE.md.*

## 1. Tên project và đặt folder

- **Tên folder (codename nội bộ): `daysleft-ios`**
- Tên hiển thị trên App Store có thể đổi sau, nên đừng mất thời gian ở bước này. Khi sẵn sàng submit, chọn tên có từ khóa ASO như countdown, widget, days until.
- Bundle ID tạm: `com.<tên-bạn>.daysleft` (đổi được trước khi submit, nhưng KHÔNG đổi được sau khi đã lên store).
- App Group: `group.com.<tên-bạn>.daysleft`
- Widget bundle ID: `com.<tên-bạn>.daysleft.widget`

Phương án tên khác nếu muốn: `tickdays`, `momently`, `countlo`, `daybeat`.

## 2. Mục tiêu và ràng buộc

**Sản phẩm:** app iOS đếm ngược/đếm xuôi sự kiện, trọng tâm là widget màn hình chính và màn hình khóa có thiết kế đẹp.

**Thị trường:** Mỹ và Anh, giao diện và nội dung 100% tiếng Anh.

**Ràng buộc cứng:**

- Làm một mình, không có server riêng, không tài khoản người dùng.
- Dữ liệu lưu cục bộ, đồng bộ qua iCloud (CloudKit) ở giai đoạn sau.
- Kiếm tiền bằng Pro (subscription và lifetime) và quảng cáo có thưởng. Pro tắt quảng cáo và mở mọi template. Theme `REWARDED` mở trên máy sau khi xem quảng cáo, hết hạn thì widget rơi về theme miễn phí.
- iOS tối thiểu: **iOS 17** (để dùng SwiftData, widget tương tác, containerBackground).
- Cần máy Mac có Xcode bản mới nhất để build.

**Định vị khác biệt (chốt ở Giai đoạn 0):** widget đẹp kiểu aesthetic cho các sự kiện có cảm xúc. Ngách ưu tiên mặc định: **cặp đôi và các cột mốc cá nhân** (ngày yêu, kỷ niệm, ngày gặp lại). Có thể đổi sang mẹ bầu hoặc sinh viên thi cử, nhưng chỉ đổi dữ liệu mẫu, template và copy marketing; kiến trúc giữ nguyên.

## 3. Tech stack

| Thành phần | Lựa chọn |
| --- | --- |
| Ngôn ngữ | Swift 5.9+ |
| UI | SwiftUI |
| Widget | WidgetKit + AppIntents (widget cấu hình được) |
| Lưu dữ liệu | SwiftData, store nằm trong App Group container |
| Đồng bộ | CloudKit qua SwiftData (Giai đoạn 5) |
| Thanh toán | RevenueCat SDK (bao StoreKit 2) |
| Quảng cáo | Google Mobile Ads + UMP (consent). Không quảng cáo trong widget. |
| Catalog | `GET /api/v1/catalog` và `GET /api/v1/config` (ETag, delta). Cache trong App Group. |
| Notification | UserNotifications (local) |
| Quản lý project | XcodeGen (file project.yml) để Claude tạo và sửa target được bằng text |
| Test | XCTest + Swift Testing cho logic, preview cho UI |
| Analytics | TelemetryDeck hoặc không dùng ở v1 (ưu tiên quyền riêng tư) |

**Lý do dùng XcodeGen:** tạo widget extension, App Group, entitlements bằng giao diện Xcode rất khó để Claude Code tự làm. Với project.yml, Claude sinh được toàn bộ file .xcodeproj bằng lệnh `xcodegen generate`. Không commit .xcodeproj, chỉ commit project.yml.

## 4. Cấu trúc thư mục

```
daysleft-ios/
  PLAN.md
  CLAUDE.md
  project.yml
  DaysLeft/                 # target app chính
    App/                    # DaysLeftApp.swift, AppRouter
    Features/
      EventList/            # danh sách sự kiện
      EventEditor/          # tạo, sửa sự kiện
      EventDetail/          # chi tiết, chia sẻ ảnh
      ThemePicker/          # chọn giao diện
      Paywall/              # màn hình mua
      Settings/
      Onboarding/
    Resources/              # Assets, Localizable, fonts
  DaysLeftWidget/           # target widget extension
  Shared/                   # code dùng chung app + widget
    Models/                 # Event, Theme, enum
    Persistence/            # ModelContainer, App Group
    Rendering/              # view hiển thị đếm ngược dùng chung
    Utilities/              # DateMath, Formatters
  Tests/
```

Quy tắc: mọi thứ cả app lẫn widget cần dùng phải nằm trong `Shared/` và thuộc cả hai target.

## 5. Mô hình dữ liệu

**Event** (SwiftData @Model). Lưu ý để sau này bật CloudKit: mọi thuộc tính phải có giá trị mặc định hoặc là optional, và không dùng ràng buộc unique.

- id: UUID
- title: String
- targetDate: Date
- includesTime: Bool (có giờ cụ thể hay chỉ theo ngày)
- mode: enum (countdown, countUp, auto). Auto: đếm ngược trước ngày, đếm xuôi sau ngày.
- category: enum (love, family, school, travel, holiday, personal, other)
- emoji: String?
- themeID: String
- backgroundImageData: Data? (ảnh người dùng chọn, nén nhỏ)
- repeatRule: enum (none, yearly, monthly)
- notifyOffsets: \[Int\] (số ngày nhắc trước, ví dụ 7, 1, 0)
- isPinned: Bool
- sortOrder: Int
- createdAt: Date

**Theme** (không lưu DB, định nghĩa trong code): id, tên, isPremium, màu nền hoặc gradient, màu chữ, font, kiểu số (tròn, thanh tiến trình, tối giản).

**Entitlement:** chỉ một trạng thái `isPro` lấy từ RevenueCat, cache vào App Group UserDefaults để widget đọc được mà không phải gọi mạng.

## 6. Các giai đoạn thực hiện

Mỗi giai đoạn có danh sách việc và **tiêu chí hoàn thành**. Claude chỉ chuyển giai đoạn khi tiêu chí đạt.

### Giai đoạn 0: Thiết lập project (1 buổi)

Việc cần làm:

1. Tạo repo git, `.gitignore` chuẩn cho Xcode/Swift.
2. Viết `project.yml` với hai target: app (iOS 17) và widget extension. Khai báo App Group trong entitlements của cả hai. Thêm thư mục Shared vào cả hai target.
3. Thêm RevenueCat qua Swift Package Manager.
4. Chạy `xcodegen generate`, build thành công trên simulator.
5. Tạo file CLAUDE.md (xem mục 12).

Tiêu chí hoàn thành: app trống chạy được, widget extension xuất hiện trong gallery widget của simulator, build không cảnh báo.

Việc bạn phải tự làm (Claude không làm được): đăng ký Apple Developer Program, tạo App ID và App Group trên portal, chọn Team trong Xcode để ký.

### Giai đoạn 1: Lõi dữ liệu và logic ngày (1 tuần)

Việc cần làm:

1. Định nghĩa model Event và Theme ở Shared/Models.
2. Dựng ModelContainer trỏ vào App Group container (dùng ModelConfiguration với groupContainer).
3. Viết `DateMath` trong Shared/Utilities: tính số ngày còn lại, số ngày đã qua, phân rã thành năm, tháng, tuần, ngày, giờ. Xử lý đúng múi giờ, DST, và sự kiện lặp hằng năm (ví dụ sinh nhật 29/2).
4. Viết `NextOccurrence` cho repeatRule.
5. Unit test thật kỹ cho DateMath: qua nửa đêm, DST Mỹ (tháng 3 và tháng 11), năm nhuận, sự kiện đã qua, sự kiện hôm nay.

Tiêu chí hoàn thành: toàn bộ test DateMath pass, có ít nhất 25 test case, bao gồm các tình huống biên nêu trên.

### Giai đoạn 2: Màn hình app chính (1 đến 1.5 tuần)

Việc cần làm:

1. **Onboarding** 3 màn hình ngắn: giới thiệu giá trị, hướng dẫn thêm widget, xin quyền notification (xin đúng lúc, không xin ngay khi mở app).
2. **EventList**: thẻ sự kiện hiển thị tên, emoji, số ngày lớn, sắp xếp theo ngày gần nhất, ghim lên đầu, vuốt để xóa, trạng thái rỗng có nút tạo sự kiện.
3. **EventEditor**: nhập tên, chọn ngày giờ, chọn danh mục, emoji, chế độ đếm, lặp, nhắc nhở. Validate: tên không rỗng.
4. **EventDetail**: hiển thị lớn kèm phân rã chi tiết (tháng, tuần, ngày), nút sửa, xóa, chia sẻ.
5. **Cơ chế giới hạn miễn phí**: người dùng free tạo tối đa 2 sự kiện. Khi vượt, mở Paywall (chưa cần mua thật, dùng mock).
6. Mọi chuỗi chữ dùng String Catalog (Localizable.xcstrings), dù v1 chỉ có tiếng Anh, để dễ thêm ngôn ngữ sau.
7. Hỗ trợ Dynamic Type, VoiceOver label, Dark Mode.

Tiêu chí hoàn thành: tạo, sửa, xóa, ghim sự kiện hoạt động, dữ liệu còn nguyên sau khi tắt mở app, không crash khi nhập dữ liệu lạ (tên rất dài, ngày xa trong quá khứ hoặc tương lai).

### Giai đoạn 3: Widget (1.5 đến 2 tuần). Đây là phần quan trọng nhất

Việc cần làm:

1. **Cấu hình widget bằng AppIntent**: người dùng chọn sự kiện nào hiển thị (EntityQuery trả về danh sách Event từ SwiftData).
2. **TimelineProvider** (AppIntentTimelineProvider):
   - Với sự kiện theo ngày: tạo timeline có entry cho hôm nay, và entry kế tiếp lúc 00:00 ngày mai (policy `.after(midnight)`).
   - Với sự kiện có giờ và còn dưới 24 giờ: dùng `Text(targetDate, style: .timer)` để hệ thống tự chạy đồng hồ, không cần reload từng phút.
   - TUYỆT ĐỐI không cố refresh mỗi giây hay mỗi phút; hệ thống sẽ giới hạn.
3. **Các kích thước:**
   - Home Screen: systemSmall, systemMedium, systemLarge (large hiển thị nhiều sự kiện).
   - Lock Screen: accessoryCircular, accessoryRectangular, accessoryInline.
   - Hỗ trợ chế độ StandBy (dùng cùng systemSmall, chú ý contrast và containerBackground).
4. Dùng `containerBackground(for: .widget)` đúng chuẩn iOS 17; hỗ trợ chế độ tint của Lock Screen (widgetRenderingMode).
5. **Render dùng chung:** viết view `CountdownView` trong Shared/Rendering nhận (event, theme, family) để app và widget hiển thị y hệt nhau, và để dùng lại cho tính năng chia sẻ ảnh.
6. **Theme:** làm tối thiểu 8 theme (3 free, 5 premium) khác biệt rõ ràng: tối giản sáng, tối giản tối, gradient hoàng hôn, polaroid ảnh, chữ lớn kiểu poster, thanh tiến trình, kiểu giấy lịch, neon. Theme premium bị khóa hiển thị biểu tượng khóa trong ThemePicker.
7. Gọi `WidgetCenter.shared.reloadAllTimelines()` sau mỗi lần tạo, sửa, xóa sự kiện hoặc đổi trạng thái Pro.
8. Ảnh nền người dùng: nén và resize (cạnh dài tối đa khoảng 1000px) trước khi lưu, vì widget có giới hạn bộ nhớ rất chặt.
9. Widget phải có placeholder và snapshot đẹp để hiển thị trong gallery (đây chính là thứ người dùng thấy khi chọn app).

Tiêu chí hoàn thành: thêm được tất cả kích thước vào màn hình chính và màn hình khóa trên máy thật; qua nửa đêm số ngày tự đổi; sửa sự kiện trong app thì widget cập nhật trong vài giây; widget không bị trắng hay crash khi không có sự kiện nào.

### Giai đoạn 4: Notification và chia sẻ (3 đến 4 ngày)

Việc cần làm:

1. Local notification theo notifyOffsets của từng sự kiện; huỷ và lên lịch lại khi sửa hoặc xóa. Với sự kiện lặp, lên lịch cho lần xuất hiện kế tiếp.
2. Lưu ý giới hạn 64 notification chờ của iOS: ưu tiên các thông báo gần nhất.
3. Nội dung thông báo thân thiện, có thể tuỳ biến theo danh mục.
4. **Chia sẻ ảnh:** dùng `ImageRenderer` render CountdownView thành ảnh đẹp (tỷ lệ story 9:16 và vuông), mở ShareLink. Gắn nhẹ tên app ở góc (kênh phát tán miễn phí).

Tiêu chí hoàn thành: nhận được thông báo đúng giờ trên máy thật; chia sẻ ra ảnh đúng theme.

### Giai đoạn 5: Thanh toán và đồng bộ iCloud (1 tuần)

**Thanh toán (RevenueCat):**

1. Tạo sản phẩm trên App Store Connect và cấu hình trên RevenueCat: **monthly**, **yearly** (có free trial 3 đến 7 ngày), **lifetime**. Entitlement tên `pro`.
2. Giá tham khảo, cần chỉnh sau khi xem đối thủ: monthly 2,99 USD, yearly 19,99 USD, lifetime 29,99 USD. Hiển thị giá lấy từ store (đúng tiền tệ từng vùng), không hard-code.
3. **Paywall:** màn hình rõ ràng, hiển thị gói yearly nổi bật, nút Restore Purchases, link Terms và Privacy, mô tả đúng điều khoản gia hạn tự động (Apple từ chối nếu thiếu).
4. Các điểm kích hoạt paywall: tạo sự kiện thứ 3, chọn theme premium, chọn widget large, bật iCloud sync.
5. Cache `isPro` vào App Group UserDefaults để widget biết có khóa theme hay không.
6. Test bằng StoreKit Configuration File trong simulator, sau đó test sandbox trên máy thật.

**Đồng bộ iCloud:**

1. Bật CloudKit capability, cấu hình ModelConfiguration với cloudKitDatabase.
2. Kiểm tra lại model tuân thủ ràng buộc CloudKit (mọi thuộc tính có mặc định, không unique).
3. Chỉ bật sync cho người dùng Pro. Lưu ý trên tài liệu bảo mật: dữ liệu nằm trong iCloud riêng của người dùng, bạn không thấy được.
4. Test trên 2 thiết bị thật cùng Apple ID.

Tiêu chí hoàn thành: mua, restore, hết hạn đều đúng trạng thái; mua xong theme và giới hạn mở ngay cả trong widget; dữ liệu đồng bộ qua hai thiết bị.

### Giai đoạn 6: Hoàn thiện và chuẩn bị lên store (1 tuần)

1. Icon app (1024x1024), đẹp và dễ nhận biết ở kích thước nhỏ.
2. Ảnh store: 6 ảnh iPhone 6.7 inch trở lên, tập trung cho thấy **widget trên màn hình khóa và màn hình chính**, kèm tiêu đề lợi ích ngắn.
3. Preview video 15 đến 30 giây (tuỳ chọn nhưng nên có).
4. Metadata ASO: tên (tối đa 30 ký tự), subtitle (30 ký tự), keyword field (100 ký tự, không lặp từ đã có trong tên), mô tả.
5. Trang Privacy Policy và Terms (host miễn phí trên GitHub Pages hoặc Notion công khai). Khai báo App Privacy trên App Store Connect (nếu không thu thập dữ liệu thì khai báo đúng như vậy).
6. Rà soát hiệu năng và bộ nhớ widget; test trên ít nhất 1 máy cũ nếu có.
7. TestFlight cho vài người bạn, thu thập phản hồi và crash.
8. Checklist Apple Review: không crash, paywall đúng chuẩn, có nút Restore, không nhắc gói thuê bao sai, quyền notification có lý do rõ.

### Giai đoạn 7: Phát hành và vòng lặp (liên tục)

- Submit, theo dõi review. Nếu bị từ chối, đọc kỹ lý do và sửa đúng điểm đó.
- Sau ra mắt, mỗi 2 tuần ra một bản cập nhật nhỏ: theme mới, tính năng được yêu cầu.
- Theo dõi: số lượt tải, tỷ lệ trial sang trả phí, tỷ lệ giữ chân ngày 1 và ngày 7, đánh giá.
- Ý tưởng phiên bản sau: Live Activity và Dynamic Island, widget tương tác, theme theo mùa (Valentine, Giáng sinh), Apple Watch complication, bản Android sau khi có doanh thu.

## 7. Kế hoạch marketing song song (bạn làm, không phải Claude)

- Từ giai đoạn 3 trở đi, quay video ngắn cho thấy widget trên màn hình khóa, đăng TikTok, Reels, Shorts mỗi tuần.
- Chia sẻ trên r/iOSsetups, r/widgets, r/iOSThemes khi đã có bản TestFlight hoặc đã lên store (đọc kỹ luật từng subreddit trước khi đăng).
- Hỏi xin đánh giá 5 sao đúng thời điểm (sau khi người dùng tạo sự kiện thành công và dùng được vài ngày), dùng SKStoreReviewController.
- Đọc đánh giá 1 đến 3 sao của đối thủ (Days Until, Countdown+, Widgetsmith...) để biết điểm đau nên giải quyết.

## 8. Rủi ro và cách xử lý

| Rủi ro | Cách xử lý |
| --- | --- |
| Widget không cập nhật đúng | Dùng Text style timer, timeline có mốc nửa đêm, reload sau mỗi thay đổi; test trên máy thật |
| Widget vượt giới hạn bộ nhớ | Nén ảnh, tránh view nặng, dùng ảnh đã resize sẵn |
| SwiftData + CloudKit lỗi migration | Giữ model đơn giản ngay từ đầu, tránh đổi tên thuộc tính sau khi phát hành |
| Bị Apple từ chối vì paywall | Làm đúng hướng dẫn Review Guidelines mục subscription, thông tin gia hạn rõ ràng |
| Cạnh tranh đông | Chọn ngách, đầu tư thiết kế widget, marketing hình ảnh |
| Phụ thuộc iOS 17+ làm mất người dùng cũ | Tỷ lệ máy dưới iOS 17 đã nhỏ; chấp nhận để giữ code gọn |

## 9. Việc chỉ bạn làm được

- Đăng ký Apple Developer Program (99 USD/năm) và hoàn tất thông tin thuế, ngân hàng trên App Store Connect.
- Tạo App ID, App Group, Identifier trên Developer Portal; chọn Team ký trong Xcode.
- Tạo tài khoản RevenueCat, tạo sản phẩm IAP trên App Store Connect.
- Test trên máy thật (widget và notification cần máy thật để đánh giá chính xác).
- Thiết kế icon và ảnh store (có thể dùng Figma, hoặc nhờ AI hỗ trợ ý tưởng rồi tinh chỉnh).
- Marketing và phản hồi người dùng.

## 10. Thứ tự ưu tiên khi thiếu thời gian

Nếu quỹ thời gian eo hẹp, giữ lại theo thứ tự: (1) lõi dữ liệu + DateMath, (2) widget chất lượng cao với 8 theme, (3) paywall và RevenueCat, (4) notification, (5) chia sẻ ảnh, (6) iCloud sync, (7) Live Activity. Cắt từ dưới lên.

## 11. Prompt khởi động cho Claude Code

Dán nguyên văn vào Claude Code sau khi đã đặt PLAN.md trong thư mục gốc:

> Đọc kỹ PLAN.md và CLAUDE.md. Chúng ta sẽ làm theo từng giai đoạn. Bắt đầu với Giai đoạn 0. Trước khi viết code, hãy tóm tắt lại bạn hiểu gì về giai đoạn này và liệt kê các việc bạn sẽ làm, các giả định, và những việc bạn cần tôi làm thủ công. Sau khi tôi đồng ý, hãy thực hiện. Khi xong, chạy build và test, rồi báo cáo đối chiếu với tiêu chí hoàn thành. Không sang giai đoạn tiếp theo cho đến khi tôi xác nhận.

## 12. Nội dung gợi ý cho CLAUDE.md

**Quy tắc làm việc:**

- Ngôn ngữ giao diện: tiếng Anh. Trao đổi với tôi: tiếng Việt. Comment trong code: tiếng Anh.
- Làm theo PLAN.md, mỗi lần một giai đoạn; commit nhỏ, thông điệp commit rõ ràng (kiểu Conventional Commits).
- Không thêm thư viện bên thứ ba ngoài danh sách trong mục Tech stack nếu chưa hỏi tôi.
- Không commit khóa API, dùng file cấu hình riêng bị gitignore. Khóa RevenueCat công khai (public SDK key) được đặt trong file Config và đánh dấu rõ.
- Mọi logic ngày giờ phải có unit test; không sửa test cho pass mà không giải thích.
- Code dùng chung giữa app và widget chỉ đặt trong thư mục Shared.
- Không hard-code giá tiền, lấy từ RevenueCat/StoreKit.
- Không refresh widget quá thường xuyên; tuân thủ ngân sách timeline của hệ thống.
- Trước khi báo hoàn thành: chạy `xcodegen generate`, build cả hai target, chạy test, nêu rõ những gì chưa kiểm chứng được (ví dụ cần máy thật).
- Khi gặp lựa chọn thiết kế không rõ, hỏi tôi thay vì tự quyết định lớn.

**Lệnh thường dùng:**

- Tạo project: `xcodegen generate`
- Build: `xcodebuild -scheme DaysLeft -destination 'platform=iOS Simulator,name=iPhone 15' build`
- Test: `xcodebuild -scheme DaysLeft -destination 'platform=iOS Simulator,name=iPhone 15' test`

## 13. Catalog, template và quảng cáo

Hợp đồng nằm ở repo `daysleft-admin` (`docs/public-api.md`, `docs/template-schema.md`). App iOS:

- Đồng bộ catalog và config với ETag và `since`. Không có `since` thì thay cả cache. Có `since` thì xóa `removed` trước, rồi upsert theo `id`. Config `unchanged: true` thì giữ cache.
- 20 template seed (7 layout cũ) nằm trong `Shared/Resources/catalog-fallback.json` cho lần mở đầu và khi offline. Sắp `sortOrder` rồi tới tên. `schemaVersion` khác 1 hoặc `layout` lạ thì vẽ layout `minimal`.
- Placement dùng `format` và `unlockable`. Cache cũ không có hai trường này thì đoán theo id. Category có emoji và SF Symbol. Preset dùng `defaultTemplateId` nếu slug có trong catalog. `actionUrl` là `https` (Safari) hoặc `daysleft://`.
- Tier `FREE`, `REWARDED`, `PRO`. Thời gian mở khóa rewarded lưu trong App Group, không có tài khoản. Hết hạn thì widget và app vẽ template free (ưu tiên `minimal-light`) và app mời xem lại quảng cáo.
- Cùng cơ chế cho widget lớn, thêm 1 sự kiện, và ảnh chia sẻ không watermark. Số ngày lấy từ `rewardedUnlocks`.
- Banner, interstitial và rewarded chỉ theo placement bật sẵn và trần tần suất. Không đặt quảng cáo trong widget.
- Campaign theo `[startsAt, endsAt]`, preset theo vùng máy, category từ API, announcement đóng được, cập nhật bắt buộc hoặc gợi ý.
