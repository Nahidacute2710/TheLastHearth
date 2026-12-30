---
name: balance-check
description: "Kiểm tra cân bằng NAMES IN THE ASH (kinh tế, tiến trình Ngọn Lửa Gốc, combat, loot) trên dữ liệu .tres thật, đối chiếu mục tiêu trong docs. Chỉ báo cáo; không sửa số khi chưa được duyệt."
argument-hint: "[economy|progression|combat|loot|đường-dẫn-file-data]"
user-invocable: true
---

# Balance Check

Chuyển thể từ skill `balance-check` của Claude Code Game Studios (MIT, xem `.claude/CREDITS.md`).
`CLAUDE.md` thắng mọi chỗ mâu thuẫn với file này.

**Skill này chỉ đọc và báo cáo.** Không sửa file `.tres`, không đổi giá, không đổi test cho đến khi chủ dự án duyệt từng thay đổi. Mọi số đề xuất đánh dấu 🧪.

## 0. Thiếu dữ liệu thì nói "chưa đánh giá được"

1. Liệt kê các nguồn skill cần đọc (mục 2), ghi `CÓ` hoặc `KHÔNG CÓ` cho từng nguồn. Không giả định nguồn có sẵn.
2. Phần nào thiếu nguồn bắt buộc thì ghi **`CHƯA ĐÁNH GIÁ — THIẾU DỮ LIỆU`**, nêu tên file thiếu. Không ước đoán thay.
3. Giá trị không có mục tiêu ở đâu cả thì không phải "đạt" cũng không phải "lệch": ghi `chưa có mục tiêu — không đánh giá`.

Một lần quét không tìm thấy gì vì không có file để quét thì chưa kiểm chứng được gì. Phải nói rõ là trường hợp nào.

## 1. Xác định mảng

Từ tham số:
- **economy:** nguồn thu và chỗ tiêu vàng, Than Hồng, nấm, giá Súp, số khách mỗi ngày.
- **progression:** nhịp lên cấp Ngọn Lửa Gốc, máu tối đa, nâng cấp né.
- **combat:** máu, sát thương, thời gian lấy đà và hồi chiêu của player và quái.
- **loot:** tỉ lệ rơi, số rơi mỗi chuyến, sức chứa túi và kho.
- **đường dẫn file:** đọc file đó và suy ra mảng.

Không có tham số thì chạy economy + progression (hai mảng đang có mục tiêu bằng số).

## 2. Nguồn đọc (theo cấu trúc trong `CLAUDE.md` mục 4)

Dữ liệu (`the-last-hearth/`):
- `data/hearth/hearth_levels.tres`: giá và hiệu ứng từng cấp lửa.
- `data/customers/*.tres`: tiền khách trả. `data/recipes/*.tres`: công thức, thời gian nấu.
- `data/items/*.tres`, `data/enemies/*.tres` (bảng `loot`), `data/characters/innkeeper.tres`.
- `scenes/dungeon/abandoned_mine.tscn` + `.gd`: số nấm mọc sẵn, số quái, chỗ vỉa, `min_veins`/`max_veins`.
- `scenes/dungeon/ore_vein.tscn`: máu vỉa, số Than Hồng rơi.
- `scripts/core/game_state.gd`: kích thước túi và kho, luật chết.

Mục tiêu (`the-last-hearth/docs/`):
- `ECONOMY_BALANCING.md`: bảng giá, nhịp mục tiêu, giả định 3 cách chơi.
- `GAMEPLAY_SYSTEMS.md`, `VERTICAL_SLICE_PLAN.md`, `DECISION_LOG.md`: quyết định đã chốt và thông số 🧪.

Công cụ có sẵn:
- `scripts/debug/economy_sim.gd` (`EconomySim`): mô phỏng giá trị trung bình của vòng ngày trên dữ liệu thật.
- `tests/economy_report.gd`: in bảng nhịp cho mọi profile:
  `godot --headless --path the-last-hearth -s res://tests/economy_report.gd`
- `tests/test_economy.gd`: test giữ nhịp mục tiêu.

Ghi lại mọi file đã đọc; chúng vào mục "Nguồn dữ liệu" của báo cáo.

## 3. Phân tích

**Mọi mảng:** so từng giá trị có tên với mục tiêu của nó. Giá trị nằm ngoài mục tiêu là một dòng trong bảng "Giá trị lệch".

**Economy:**
- Lập bảng nguồn thu và chỗ tiêu, kèm tốc độ mỗi ngày / mỗi chuyến.
- Chạy `economy_report.gd`, lấy ngày đạt từng cấp cho cả 3 profile, so với `ECONOMY_BALANCING.md`.
- Tìm vòng lặp tài nguyên vô hạn, thứ không bao giờ đáng mua, tài nguyên tích mãi không có chỗ tiêu (nhất là sau cấp tối đa).
- Xác định yếu tố chặn nhịp (vàng, than hay nấm) cho từng profile.

**Progression:**
- Khoảng ngày giữa các cấp: có quãng "chết" (không có gì mới quá lâu) không?
- Bước nhảy sức mạnh đột ngột (ví dụ +1 máu so với 5 máu gốc là +20%).
- Chơi "cày" hoặc chơi giỏi có phá nhịp không? Chơi chậm có kẹt không?

**Combat:** máu player so với sát thương quái (số đòn chịu được), thời gian giết quái, cửa sổ né so với thời gian lấy đà của quái.

**Loot:** số chuyến để đủ một mốc, áp lực túi/kho so với tốc độ nhặt.

Số liệu phải tính từ dữ liệu thật hoặc output của `EconomySim`, không lấy từ trí nhớ. Nếu đổi giả định profile để thử, ghi rõ giả định mới và đừng sửa `PROFILES` trong code.

## 4. Báo cáo (tiếng Việt)

```
## Balance Check: [mảng]

### Nguồn dữ liệu
- [file đã đọc, lệnh đã chạy]

### Kết luận: [CHƯA ĐÁNH GIÁ / ỔN / CẦN CHÚ Ý / VẤN ĐỀ NGHIÊM TRỌNG]

### Giá trị lệch
| Giá trị | Mục tiêu | Thực tế | Vấn đề |

### Chiến thuật lệch (degenerate)
- [mô tả và vì sao có hại]

### Phân tích tiến trình
[bảng ngày đạt cấp theo profile, yếu tố chặn]

### Đề xuất (🧪, chưa áp dụng)
| Ưu tiên | Vấn đề | Đề xuất sửa | Ảnh hưởng |

### Giá trị cần để ý
[giá trị chưa có mục tiêu, giả định mô phỏng đáng nghi]
```

Chọn kết luận theo phát hiện nặng nhất:
- **VẤN ĐỀ NGHIÊM TRỌNG:** một lựa chọn áp đảo mọi lựa chọn khác, tiến trình không thể hoàn thành, hoặc vòng tài nguyên không có chỗ tiêu.
- **CẦN CHÚ Ý:** giá trị lệch hay đường cong có vấn đề mà một lần chỉnh số sửa được.
- **CHƯA ĐÁNH GIÁ:** thiếu dữ liệu hoặc thiếu mục tiêu cho một phần; nêu phần nào.
- **ỔN:** mọi giá trị đã so với mục tiêu, không lệch, không chiến thuật lệch.

## 5. Sau báo cáo

- Dừng ở báo cáo. Không tự sửa số.
- Khi chủ dự án duyệt một đề xuất: sửa trong file `.tres` (không hard-code), chạy lại `economy_report.gd` và `run_all.gd`, cập nhật `ECONOMY_BALANCING.md` (bảng + lịch sử thay đổi) và ghi `DECISION_LOG.md`. Làm theo skill `checkpoint`.
- Muốn lưu báo cáo thì thêm vào `ECONOMY_BALANCING.md` (mục mới), không tạo thư mục `design/`.
