# Cài PixelLab cho Claude Code (trên Windows)

> Viết 2026-12-09 cho VS-B. Mục tiêu: Claude Code trên máy Windows của chủ dự án gọi được PixelLab qua MCP để sinh art theo `ASSET_GUIDELINES.md` mục 8. **Token không bao giờ nằm trong repo.**

## Vì sao làm trên Windows, không làm trong máy ảo / cloud

Phiên Claude Code chạy trong máy ảo hoặc trên cloud đi ra Internet qua proxy, và proxy có thể chặn `api.pixellab.ai` (trước đây phiên trên máy đã gặp lỗi proxy 403 khi push GitHub). Hãy cài và dùng PixelLab MCP trong **Claude Code chạy thẳng trên Windows** (PowerShell, trong `D:\Godot_v4.7.2\TheLastHearth`).

## 1. Tạo tài khoản và lấy API token

1. Vào https://pixellab.ai, đăng ký tài khoản.
2. Chọn gói (xem ước tính số lượt tạo ở `ASSET_GUIDELINES.md` mục 8.8: mockup khoảng 60–100 lượt, cả demo khoảng 230–500 lượt).
3. Trong trang tài khoản, mục API (hoặc trang hướng dẫn "vibe coding" / MCP của PixelLab), tạo **API token** và chép lại. Coi nó như mật khẩu.

## 2. Lưu token vào biến môi trường (không vào file)

PowerShell:

```powershell
[Environment]::SetEnvironmentVariable("PIXELLAB_API_TOKEN", "<dán token vào đây>", "User")
```

Đóng hết cửa sổ PowerShell/terminal rồi mở lại để biến có hiệu lực. Kiểm tra (chỉ in 4 ký tự đầu):

```powershell
$env:PIXELLAB_API_TOKEN.Substring(0,4)
```

## 3. Thêm MCP vào Claude Code

Từ thư mục repo `D:\Godot_v4.7.2\TheLastHearth`:

```powershell
claude mcp add --transport http --scope project pixellab https://api.pixellab.ai/mcp --header 'Authorization: Bearer ${PIXELLAB_API_TOKEN}'
```

- Dùng **dấu nháy đơn** để PowerShell **không** thay `${PIXELLAB_API_TOKEN}` bằng token. Lệnh tạo file `.mcp.json` ở gốc repo, trong đó chỉ có chữ `${PIXELLAB_API_TOKEN}`; Claude Code đọc biến môi trường khi khởi động. File này không chứa bí mật, nhưng **mở ra kiểm tra** trước khi commit: nếu thấy token thật thì xóa file và chạy lại lệnh.
- Nếu không muốn có `.mcp.json` trong repo: thay `--scope project` bằng `--scope user` và dùng nháy kép `"Authorization: Bearer $env:PIXELLAB_API_TOKEN"`. Token khi đó được lưu trong `%USERPROFILE%\.claude.json` (ngoài repo, chỉ trên máy bạn).

## 4. Kiểm tra

```powershell
claude mcp list
```

Phải thấy `pixellab ... ✔ Connected`. Nếu `✘ Failed to connect` kèm 401: token sai hoặc biến chưa có (mở lại terminal). `claude mcp get pixellab` cho chi tiết lỗi.

Trong Claude Code gõ `/mcp`: thấy `pixellab` đã kết nối và danh sách công cụ (tạo nhân vật nhiều hướng, thêm animation, tạo tileset...).

## 5. Lưu ý an toàn

- Không dán token vào chat, vào file `.md`, `project.godot`, `.env` hay commit nào.
- Nếu lỡ lộ token: thu hồi ngay trên trang PixelLab, tạo token mới, cập nhật biến môi trường.
- Mỗi lần sinh asset, Claude ghi prompt nguyên văn và tham số vào `assets/CREDITS.md` (không ghi token). Steam yêu cầu khai báo nội dung tạo bằng AI khi phát hành.

## Lịch sử thay đổi

| Ngày | Nội dung |
|---|---|
| 2026-12-09 | Bản đầu (VS-B chuẩn bị) |
