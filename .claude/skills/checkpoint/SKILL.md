---
name: checkpoint
description: "Quy trình checkpoint chuẩn của NAMES IN THE ASH: chia mốc, mỗi mốc 1 commit kèm test, kiểm tra headless (ERROR = trượt), DECISION_LOG, 🧪, push fast-forward, 5 điều kiện dừng và mẫu báo cáo cuối. Dùng khi làm bất kỳ checkpoint/mốc nào."
argument-hint: "[tên checkpoint, ví dụ VS-B]"
user-invocable: true
---

# Checkpoint

Quy trình riêng của dự án (chủ dự án chốt 2026-11-27, bổ sung đến 2026-12-01). `CLAUDE.md` trỏ tới file này; nếu hai nơi khác nhau thì báo chủ dự án.

## 1. Trước khi bắt đầu

- `git pull` trên `main`; làm trên nhánh chủ dự án chỉ định (mặc định `feature/<tên>`).
- Đọc phạm vi checkpoint trong tài liệu (`VERTICAL_SLICE_PLAN.md`, quyết định đã duyệt trong `DECISION_LOG.md`) và quy tắc `CLAUDE.md` mục 5–11.
- Chia thành các **mốc** nhỏ, mỗi mốc kiểm chứng được. Đăng danh sách mốc làm checklist.
- Được tự quyết không cần hỏi: tên node, cấu trúc scene, thông số khởi đầu (đánh 🧪), placeholder (`_placeholder`), UI tạm, phím debug (chỉ khi `OS.is_debug_build()`, không trùng phím đã gán, không dùng F11). Được sửa `project.godot` khi thuộc checkpoint, nhưng phải ghi trong báo cáo.

## 2. Mỗi mốc

1. Viết code + **test** cho phần logic kiểm tra được: `the-last-hearth/tests/test_<đối tượng>.gd`, kế thừa `res://tests/test_case.gd`, hàm `test_*`.
   - Test làm đổi trạng thái game (ngày, vàng, túi, kho, máu, buff, cấp lửa, save/load, chơi mới...) phải kiểm tra **cả HUD/UI hiển thị**, không chỉ dữ liệu (quy tắc BUG-001).
   - Test cho một bug phải được thấy **fail trước khi sửa**.
   - Lỗi engine cố ý gây ra trong test: thêm chuỗi con vào `allowed_errors`.
   - Mọi danh sách giữ tham chiếu node (minion, mục tiêu, ứng viên tương tác...) phải có test "node trong danh sách bị free giữa chừng" rồi chạy tiếp vài khung hình (BUG-002). Không lọc mảng node bằng lambda/vòng lặp có tham số khai kiểu; kiểm tra `is_instance_valid` trước.
2. Chạy 3 lệnh (từ `the-last-hearth/`), đọc toàn bộ output:
   ```powershell
   & "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
   & "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 120
   & "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_all.gd
   ```
   **Bất kỳ `ERROR`, `SCRIPT ERROR`, `Parse Error` hay `FAIL` nào đều là trượt.** `WARNING` mới phải xem và giải thích. Mã thoát của `run_all.gd` khác 0 là trượt.
3. Cập nhật tài liệu theo `CLAUDE.md` mục 11 (`GAMEPLAY_SYSTEMS`, `TECHNICAL_ARCHITECTURE`, `ECONOMY_BALANCING`, `CHANGELOG`, `DEVELOPMENT_ROADMAP`..., kèm dòng "Lịch sử thay đổi").
4. Ghi quyết định nhỏ tự chốt vào `the-last-hearth/docs/DECISION_LOG.md`: ngày, mốc, quyết định, lý do. Thông số chưa chắc đánh **🧪**.
5. **Một commit** cho mốc (Conventional Commits tiếng Anh, `git commit` thường, kèm trailer phiên làm việc). Không commit `.godot/`, secret, API key.
6. Push nhánh, **chỉ fast-forward**, không bao giờ force push. Không chờ duyệt giữa các mốc.

## 3. Chỉ dừng giữa checkpoint khi

1. Cần đổi kiến trúc đã chốt, hoặc làm khác GDD / `MVP_SPECIFICATION` / quyết định đã duyệt.
2. Cần addon hay dependency mới.
3. Cần xóa file không phải placeholder, hoặc viết lại hệ thống đã có.
4. Headless vẫn lỗi sau **2 lần sửa**.
5. Quyết định thiết kế ảnh hưởng cảm giác chơi mà tài liệu chưa nói tới.

Khi dừng: nói rõ điều kiện nào, đã thử gì, các lựa chọn và lựa chọn khuyên dùng. Ngoài 5 điều kiện trên thì tự quyết và ghi DECISION_LOG.

## 4. Kết thúc checkpoint

- Chạy lại đủ 3 lệnh ở mục 2 trên commit cuối. Không tuyên bố đã test nếu chưa thực sự chạy.
- **Trước MỖI lần merge vào `main`: chạy bot nhanh** (lô bot, 2026-12-06), khoảng 1 phút, 3 ván (thường seed 1–2 + 1 ván CHAOS). Mã thoát khác 0 (ván dừng giữa chừng, ERROR/SCRIPT ERROR, kẹt, xuyên tường, mất đồ, save/tải lệch...) là trượt; báo cáo ở `user://bot_runs/BOT_REPORT_quick.md`:
  ```powershell
  & "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=quick
  ```
  Bản đầy đủ (giỏi/thường/kém × 8 seed + 4 CHAOS, vài phút, ghi `the-last-hearth/docs/BOT_REPORT.md`) chạy khi đổi nhịp/độ khó/kinh tế và cuối mỗi lô: `-- preset=full`.
- Merge vào `main` bằng fast-forward khi chủ dự án yêu cầu (hoặc phạm vi checkpoint nói vậy), push `main`.
- Đồng bộ bản trên máy chủ dự án nếu có quyền truy cập thư mục.
- **Lưu báo cáo cuối** (mỗi lô, mỗi checkpoint) vào thư mục `D:\Thanh\Báo cáo TLH` trên máy chủ dự án, tên file `<ngày>_<tên lô>.md` (ví dụ `2026-12-09_vsb-chuan-bi.md`; ngày theo giờ Asia/Saigon). Chủ dự án chốt 2026-12-10. Cũng giữ một bản trong thư mục báo cáo của project.
- Cập nhật `CLAUDE.md` mục 12 (trạng thái giai đoạn, phím debug mới).

## 5. Mẫu báo cáo cuối (tiếng Việt, rồi DỪNG chờ kết quả chơi thử)

```
**[Checkpoint] xong — [số] test đạt, headless sạch.**

### Commit
| Hash | Message |

### Quyết định đã tự chốt (trích DECISION_LOG)
- ...

### Lệnh kiểm tra (PowerShell, từ the-last-hearth/)
& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 120
& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/run_all.gd
& "D:\Godot_v4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://tests/bot/run_bots.gd -- preset=quick

### Chơi thử (≤ 12 bước)
1. ... (ít nhất một bước chơi thật không dùng phím debug)
...

### Thông số 🧪
| Thông số | Giá trị | File | Vì sao chưa chắc |

### Rủi ro / cần kiểm tra thủ công trong editor
- ...
```

Báo cáo nói rõ cái gì là placeholder và cái gì chưa kiểm chứng được qua headless.
