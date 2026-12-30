# NAMES IN THE ASH — Tiến độ Lô Chiều Sâu (L0–L5)

> File này để làm tiếp nếu phiên bị ngắt. Cập nhật sau mỗi L. Yêu cầu gốc: chủ dự án, 2026-12-04 (`DECISION_LOG.md`, mục "Lô chiều sâu").
> Quy trình: skill `.claude/skills/checkpoint/SKILL.md`. Riêng lô này: điều kiện dừng 5 được nới (tự chốt thông số cảm giác chơi, đánh 🧪, ghi DECISION_LOG); chỉ dừng với điều kiện 1–4. Chủ dự án chơi thử **một lần** ở cuối lô.

## Trạng thái

| Phần | Nhánh | Trạng thái | Commit cuối trên main |
|---|---|---|---|
| L0 — Cân bằng + đổi vàng lấy than | `depth/l0-balance` | ✅ Xong | (xem `git log`) |
| L1 — Mỏ ngẫu nhiên (VS-C) | `depth/l1-random-mine` | ✅ Xong | (xem `git log`) |
| L2 — 3 quái mới | `depth/l2-enemies` | ✅ Xong | (xem `git log`) |
| L3 — Đòn tụ lực + 3 vũ khí (VS-D phần 1) | `depth/l3-weapons` | ✅ Xong | (xem `git log`) |
| L4 — Boss Quản Đốc Rỗng (VS-D phần 2) | `depth/l4-boss` | ✅ Xong | (xem `git log`) |
| L5 — Quán sâu hơn (VS-E2) | `depth/l5-tavern` | ✅ Xong | (xem `git log`) |
| Cuối lô — balance-check, phím debug, báo cáo | `depth/end-balance` | ✅ Xong, chờ chơi thử | (xem `git log`) |

## Yêu cầu tóm tắt (để không phải đọc lại tin nhắn)

- **L0:** ≥ 3 vỉa mỗi chuyến; cấp 5 cần 25 than; 5 nấm mọc sẵn; panel lò sưởi đổi vàng lấy than (~15 vàng/than, ≤ 3/ngày, vào kho, lưu số lần trong ngày). Giá Súp giữ 30.
- **L1:** ~8 phòng mẫu làm tay + 1 phòng đầu cố định (có thang); mỗi chuyến ghép 4–6 phòng theo seed, in seed ra log; test nhiều seed: đi được từ thang tới mọi phòng và quay về. Một phòng "giàu than" (nhiều vỉa, nhiều quái). Nấm, vỉa, quái phân bố theo phòng. NavigationRegion2D/NavigationAgent2D; quái chỉ thấy player khi có tầm nhìn (raycast layer World); mất dấu → tới vị trí cuối cùng thấy → quay về; test không nhìn xuyên tường. Camera giới hạn theo bố cục ghép; chưa cần minimap.
- **L2:** Dơi Tro (nhanh, ít máu, bầy 3–4, lượn rồi lao có báo trước, rơi Cánh Dơi), Kẻ Ném Đá Rỗng (giữ khoảng cách, vệt ngắm, ném đá là projectile có hitbox, né được, tường chặn, lùi khi player tới gần), Bọ Giáp Than (trâu, chậm, lấy đà rồi húc thẳng, đâm tường thì choáng, rơi 2–3 Than Hồng). Dữ liệu trong EnemyData, dùng chung component; mỗi phòng tổ hợp quái khác nhau; lấy đà thấy và nghe được.
- **L3:** đòn tụ lực cho mọi vũ khí (giữ chuột trái, báo hiệu hình + âm, thả ra mạnh/rộng/đẩy xa hơn, đi chậm khi tụ; bấm nhanh = đòn thường). WeaponData: Cuốc Chim (cân bằng), Dao Phay Bếp (nhanh, ngắn, yếu, đào chậm), Búa Thợ Rèn (chậm, rộng, đẩy mạnh, đào nhanh). Giá treo vũ khí = mua bằng vàng + chọn 1 mang xuống; đã mua giữ vĩnh viễn, lưu, reset khi Chơi mới; chết không mất vũ khí.
- **L4:** phòng boss cố định, luôn sâu nhất, cửa có báo hiệu, có thể quay về trước khi vào. 2 pha (< 50% máu); đập đất (vòng tròn), lao thẳng, gọi 2 Thợ Mỏ Rỗng, đều có báo trước; pha 2 nhanh hơn và kết hợp đòn; thanh máu boss. Hạ lần đầu: công thức mới + đoạn thư mới (gợi tầng hầm) + nhiều than; lần sau chỉ than; lưu trạng thái.
- **L5:** nguyên liệu Cánh Dơi, Rêu Phát Sáng (mọc trong mỏ); 4–5 công thức, mỗi món 1 buff cho chuyến sau (Súp +2 máu; sát thương; tốc độ chạy; hồi máu trong mỏ hoặc giảm hồi chiêu né; món từ boss); 1 món mỗi chuyến; bếp chọn công thức. 3 loại khách (Lữ Khách + 2 mới), thích món khác nhau, giá khác nhau, xuất hiện theo cấp lửa. Chữ mới EN + VI.
- **Cuối lô:** balance-check toàn bộ (nhịp lửa ~2/5/8/12, người giỏi nhanh hơn rõ, vàng luôn có chỗ tiêu), chỉnh số, ghi ECONOMY_BALANCING. Phím debug cho mọi thứ mới. Báo cáo theo skill checkpoint, MỘT danh sách chơi thử ≤ 15 bước như buổi chơi 30–40 phút, kèm 3–4 câu hỏi cảm nhận.

## Nhật ký

### L0 — ✅ (2026-12-04)
- Đã làm: 3 vỉa mỗi chuyến, 5 nấm, cấp 5 = 25 than, nút Đổi ở panel lò sưởi (15 vàng/than, 3 lần/ngày, lưu), mô phỏng có đổi than, test `test_ember_trade.gd`. `run_all.gd` nhận `-- <tên file>`.
- Nhịp mô phỏng: bình thường 2/5/8/12, chậm 3/5/8/13, giỏi 2/5/8/12.
- Còn nợ cho cuối lô: người giỏi chưa nhanh hơn (chờ L5 có khách/món mới); than dư ở người chơi bình thường/giỏi (chờ L3–L5 có chỗ dùng).

### L1 — ✅ (2026-12-04)
- Đã làm: `MineLayout` (seed → bố cục cây trên lưới), 8 phòng mẫu + phòng đầu (`scenes/dungeon/rooms/`, nguồn ASCII `tools/gen_mine_rooms.py`), `AbandonedMine.build()` (chép tile, mở cửa, lấp đá, chọn vỉa, bake navigation), seed in ra log + Ctrl+F2 vào lại cùng seed. Lớp `Enemy` dùng chung: tầm nhìn raycast qua World, đuổi bằng NavigationAgent2D, mất dấu → tới chỗ thấy cuối → về chỗ cũ. `HollowMiner` kế thừa `Enemy`. Mô phỏng kinh tế lấy trung bình 400 bố cục.
- Test mới: `test_mine_layout.gd` (40 seed đi được từ thang tới mọi ô sàn và về; cùng seed cùng mỏ; navigation tới mọi phòng; camera), `test_enemy_sight.gd` (không nhìn xuyên tường, thấy qua cửa, tìm rồi về, bị đánh thì quay lại).
- Dành sẵn cho sau: ký tự `B`, `T`, `C`, `G` trong `gen_mine_rooms.py` cho quái L2 và Rêu Phát Sáng L5; `layout.deepest_room()` cho phòng boss L4.
- Ghi chú: 17 Thợ Mỏ/chuyến trung bình; L2 sẽ thay một phần bằng quái mới.

### L2 — ✅ (2026-12-04)
- Đã làm: Dơi Tro (`AshBat`, bầy `AshBatFlock` 3–4 con, lượn rồi lao), Kẻ Ném Đá Rỗng (`HollowThrower` giữ khoảng cách + vệt ngắm, `ThrownRock` bị tường chặn), Bọ Giáp Than (`CoalBeetle` có giáp, húc tường thì choáng, ×2 sát thương khi choáng, rơi 2–3 than). Cánh Dơi (`bat_wing`) trong ItemDB. 5 tiếng tạm mới, sprite tạm phân biệt hình + màu. Tổ hợp quái riêng cho từng phòng mẫu. Phím debug F5/F6/F7.
- Test mới: `test_new_enemies.gd` (9 test: hình/tiếng/tên riêng, tổ hợp phòng, bầy 3–4, lượn → lấy đà → lao, ném + vệt ngắm + lùi, đá bị tường chặn + né được, bọ húc tường choáng, giáp + rơi than, rơi Cánh Dơi).
- Mô phỏng sau L2: mỗi chuyến trung bình 13,3 dơi, 5 Kẻ Ném, 4,4 Thợ Mỏ, 3,8 Bọ Giáp. Bình thường 7,9 nấm + 16,2 than/chuyến; giỏi 10,2 nấm + 20,8 than. **Than dư nhiều** (do Bọ Giáp) → xử lý ở cuối lô khi đã có giá vũ khí và món mới.
- Dành sẵn cho L5: Cánh Dơi chưa có công thức dùng (chỉ nhặt, cất kho, mất khi chết như nấm).

### L3 — ✅ (2026-12-04)
- L3a: đòn tụ lực (giữ/thả chuột trái, thanh + 3 tiếng tạm `charge_up`, `charge_ready`, `swing_heavy`, đi chậm, né/bị đánh mất lực); `WeaponData` thêm tầm, bán kính, màu vệt, `mining_damage`, chỉ số tụ lực, giá, mô tả; vỉa 6 máu; máu quái và sát thương ×2. Test `test_charge_attack.gd`.
- L3b: Dao Phay Bếp (60 vàng) và Búa Thợ Rèn (150 vàng), giá vũ khí rộng 3 chỗ + bảng `WeaponPanel`, `GameState.owned_weapons` (lưu, giữ khi chết, mất khi Chơi mới), Shift+F5 sở hữu mọi vũ khí. Test `test_weapon_rack.gd`.
- Còn nợ cuối lô: giá vũ khí là chỗ tiêu vàng mới (210 vàng tổng) → đưa vào mô phỏng kinh tế khi cân bằng.

### L4 — ✅ (2026-12-04)
- Đã làm: phòng boss gắn sau phòng sâu nhất (`MineLayout.boss_room`), cổng cảnh báo (`BossGate`: 2 lò lửa, thông báo, tù và), `HollowForeman` (đập đất / lao / gọi 2 Thợ Mỏ, pha 2, giáp, choáng khi đâm tường), `BossBar` trên HUD, phần thưởng lần đầu (10 than + `LETTER_FOREMAN` + `foreman_defeated`), lần sau 4–5 than; 6 tiếng tạm boss; Ctrl+F3 tới cửa boss.
- Test mới: `test_boss.gd` (10 test: 300 seed boss sâu nhất 1 cửa, cổng cảnh báo + boss không ra ngoài, thanh máu vào/ra, đập đất, lao + choáng, gọi quân, pha 2 + combo, thưởng lần đầu/lần sau, lưu/chơi mới + đoạn thư ở lò sưởi, phím debug).
- Dành cho L5: `GameState.foreman_defeated` / `EventBus.foreman_defeated` để mở công thức từ boss. Mô phỏng kinh tế bỏ qua phòng boss (chưa tính than boss).

### L5 — ✅ (2026-12-04)
- L5a+b: Rêu Phát Sáng (4/8 phòng; cuối lô: 1 rêu/bụi), 4 món mới + `ItemData` nhóm buff, `GameState.food_buff` (1 món/chuyến, lưu, save cũ → Súp), `CookPanel` chọn món ở bếp, icon món trên HUD, Lẩu Than Hồng khóa tới khi hạ boss. Test `test_food_dishes.gd` (11 test); test bếp cũ chuyển sang bấm nút trong bảng (`cook_in_panel()` trong `test_case.gd`).
- L5c: Thợ Mỏ Già (Xiên, cấp 2), Người Đưa Thư Đường Tro (Trà, cấp 4); giá chốt ở cuối lô: 50 và 20 vàng; `CustomerData.min_hearth_level`, `prompt_key`. Phím debug Shift+F6/F7, Ctrl+F4/F5. Test `test_customer_types.gd` (5 test).
- Còn nợ cuối lô: đưa món mới, khách mới, rêu, giá vũ khí và than từ boss vào mô phỏng kinh tế; kiểm tra nhịp 2/5/8/12 và người giỏi nhanh hơn.

### Cuối lô — ✅ (2026-12-04, chờ chủ dự án chơi thử)
- Mô phỏng kinh tế viết lại cho 3 khách, 5 món, rêu, Cánh Dơi, giá vũ khí (`ECONOMY_BALANCING.md` mục 6). Chỉnh: Cánh Dơi 10%, 1 rêu/bụi, Thợ Mỏ Già 50 vàng, Người Đưa Thư 20 vàng. Nhịp: bình thường 2/4/8/11, giỏi 2/3/7/9, chậm 2/4/9/12. `test_economy.gd` kiểm tra người giỏi sớm hơn ≥ 2 ngày.
- Còn mở cho chủ dự án: than dư khoảng 100 ở cấp 5 (do quyết định đã duyệt), sau cấp 5 vàng chỉ còn Dao Phay Bếp để tiêu, Cánh Dơi 10% có thể thấy keo kiệt.
- Phím debug đầy đủ: `CLAUDE.md` mục 12 và đầu file `scenes/main/debug_tools.gd`.
