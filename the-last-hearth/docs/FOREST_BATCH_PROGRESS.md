# THE LAST HEARTH — Tiến độ LÔ RỪNG TRO (R0–R5)

> File này để làm tiếp nếu phiên bị ngắt. Cập nhật sau mỗi phần. Yêu cầu gốc: chủ dự án, 2026-12-11 13:15 (`DECISION_LOG.md`, mục "Lô Rừng Tro").
> Quy trình: skill `.claude/skills/checkpoint/SKILL.md`. Mỗi phần một nhánh `forest/r<n>-...`, mỗi mốc 1 commit kèm test, merge fast-forward vào main + push, chạy bot nhanh trước mỗi merge, không chờ giữa các phần. Claude tự chốt cảm giác chơi (🧪, DECISION_LOG); chỉ dừng với điều kiện 1–4.
> **Không sửa** thông số combat, kinh tế hay nội dung của Mỏ và demo hiện tại. Mốc "Hết bản demo" giữ nguyên. **Art hoãn:** không PixelLab; placeholder khác nhau bằng hình và màu (`tools/gen_forest_placeholders.py`); mọi asset mới có spec ở `ASSET_GUIDELINES.md` mục 8.9.

## Trạng thái

| Phần | Nhánh | Trạng thái |
|---|---|---|
| R0 — Bảng bản đồ | `forest/r0-map-board` | ✅ Xong |
| R1 — Rừng Tro: phòng, Sương Tro, Đèn Lồng | `forest/r1-forest` | ○ |
| R2 — Sói Tro, Gốc Rễ Rỗng, Đốm Tro | `forest/r2-enemies` | ○ |
| R3 — Gỗ Tro, Quả Mọng Đêm, Nhựa Cây, Rìu Tiều Phu, món mới | `forest/r3-resources` | ○ |
| R4 — Boss Lão Gạc Tro | `forest/r4-boss` | ○ |
| R5 — Lửa cấp 6–7, phòng trọ, Thợ Săn, nhiệm vụ 2 | `forest/r5-inn` | ○ |
| Cuối lô — bot rừng, balance-check, báo cáo, đồng bộ máy | — | ○ |

## Nhật ký

### R0 — ✅ (2026-12-11)
- `AreaData` (`scripts/data/area_data.gd`), 3 khu ở `data/areas/`: Mỏ Bỏ Hoang (mở từ đầu), Rừng Tro (`locked_hint_key`, mở khi hạ Quản Đốc lần đầu), Tàn Tích (chưa có level → "Chưa mở").
- `MapBoard` (`scenes/interactions/map_board.tscn`) cạnh cửa trước của quán (480, 456); `MapPanel` (`scenes/ui/map_panel.tscn`) trong Main, mở bằng `EventBus.map_board_requested`. Nắp hầm giữ nguyên.
- `GameState.unlocked_areas` (lưu `"unlocked_areas"`, save cũ đã hạ Quản Đốc tự mở rừng, không đổi `save_version`), `unlock_area()` + `EventBus.area_unlocked` + thông báo; `pack_for_area()` lấy Than Hồng từ kho vào túi khi lên đường (dùng ở R1).
- `SceneRouter.has_level()`, `is_expedition()`, `in_expedition()`: luật chết, mang đồ, sang ngày, buff món ăn áp cho mọi khu (trước đây chỉ `DUNGEON`).
- Test: `tests/test_map_board.gd` (5).
