# NAMES IN THE ASH — Hệ thống Gameplay

> Phiên bản: 0.20 · Cập nhật: 2026-12-06
> Quy ước nhãn: **✅ ĐÃ CHỐT** = chủ dự án đã xác nhận · **ĐỀ XUẤT** = gợi ý, chưa duyệt · **🧪 CẦN THỬ NGHIỆM** = chốt qua playtest/mockup · **❓** = câu hỏi mở.
> Mỗi hệ thống ghi rõ: mục đích · đầu vào · đầu ra · liên kết · phạm vi MVP.

---

## 1. Bản đồ liên kết hệ thống

```
                          ┌───────────────┐
                          │  NGỌN LỬA GỐC │ (sau MVP)
                          └──────┬────────┘
                       mở khóa độ sâu / sức chứa quán
          ┌──────────────────────┼──────────────────────┐
          ▼                      │                      ▼
  ┌──────────────┐               │              ┌──────────────┐
  │   DUNGEON    │               │              │     QUÁN     │
  │ ┌──────────┐ │  tài nguyên   │              │ ┌──────────┐ │
  │ │ Chiến đấu│─┼──────────────▶│ INVENTORY ◀──┼─│ Nấu ăn   │ │
  │ └──────────┘ │               │      │       │ └────┬─────┘ │
  │ ┌──────────┐ │               │      │       │      ▼       │
  │ │ Rơi đồ   │─┼───────────────┘      │       │ ┌──────────┐ │
  │ └──────────┘ │                      │       │ │ Khách    │ │
  └──────▲───────┘                      │       │ └────┬─────┘ │
         │       buff món ăn / vũ khí    │       │      ▼ tiền  │
         └──────────────────────────────┴───────┼─ KINH TẾ     │
                                                └──────────────┘
                  NHIỆM VỤ & HỘI THOẠI bao trùm cả hai phía
```

---

## 2. Hệ thống nền tảng

### 2.1 Di chuyển (Movement)
- **Mục đích:** Điều khiển nhân vật mượt, chính xác.
- **Chi tiết:** `CharacterBody2D`, 8 hướng, có gia tốc và giảm tốc ngắn để có cảm giác "nặng" vừa phải. Tốc độ lấy từ biến export, không hard-code.
- **Thông số khởi đầu (✅ đã chơi thử 2026-11-28, từ B4 nằm trong `data/characters/innkeeper.tres`, Resource `PlayerData`):** `max_speed` 80 px/s (khoảng 5 tile/giây), `acceleration` 800 px/s² (đạt tốc độ tối đa sau khoảng 0,1 giây), `friction` 1000 px/s² (dừng sau khoảng 0,08 giây). Hướng đọc bằng `Input.get_vector()` nên đi chéo không nhanh hơn đi thẳng. Camera trong Player, `position_smoothing` tắt ở 1.2.
- **Liên kết:** Chiến đấu (đứng khựng khi tấn công), Tương tác.
- **MVP:** ✅ Đi bộ 8 hướng (mốc 1.2). ✅ Né (`dodge`, Space) ở mốc B4 (✅ ĐÃ CHỐT 2026-11-27): lướt ngắn theo hướng đang di chuyển, đứng yên thì lướt theo hướng chuột; có i-frames và cooldown, dùng chung cơ chế tắt hurtbox với i-frames khi bị đánh. **Đã làm ở B4:** 220 px/s trong 0,18 s, bất tử 0,22 s, cooldown 0,6 s (đã chơi thử 2026-11-28); không vung cuốc khi đang né.

### 2.2 Tương tác (Interaction)
- **Mục đích:** Một cách thống nhất để player tương tác với mọi đối tượng.
- **Chi tiết:** Đối tượng có component `Interactable` (Area2D, layer 6 `interactable`, mask 2) dò thân player và có `prompt_text`, signal `interacted(actor)`. Khi nhiều đối tượng cùng báo player trong vùng, player chọn đối tượng gần nhất. **Đã làm ở A2:** `Interactable` (`scripts/components/interactable.gd`) báo `EventBus.interactable_available/unavailable`; component `Interactor` trong Player chọn đối tượng gần nhất, phát `EventBus.interaction_focus_changed`; `InteractionPrompt` trong `Main/UILayer` hiện `[E] <hành động>` từ khóa dịch. (Bố trí layer ✅ ĐÃ CHỐT, xem TECHNICAL_ARCHITECTURE.md mục 7.) Hiện prompt "[E] Nấu ăn".
- **Liên kết:** Nấu ăn, Khách hàng, Cửa chuyển cảnh, Rương, NPC hội thoại.
- **MVP:** ✅

### 2.3 Inventory
- **Mục đích:** Lưu vật phẩm player mang theo.
- **Chi tiết:** Class `Inventory` (`RefCounted`) giữ danh sách `ItemStack {item: ItemData, quantity: int}`. API: `add_item`, `remove_item`, `has_item`, `get_quantity`, signal `changed`. Logic tách khỏi UI. Inventory thuộc `GameState`, nên tồn tại xuyên suốt khi chuyển cảnh.
- **MVP:** ✅ Danh sách đơn giản, số ô giới hạn, UI hiển thị dạng lưới. ✅ Kho quán (chủ dự án chốt ở CP-C). ❌ Kéo thả, phân loại. **Đã làm ở C3:** Tab/I mở panel hiện túi (12 ô) và kho (30 ô), thế giới tạm dừng khi panel mở.
- **Hệ quả của luật chết (✅ ĐÃ CHỐT, bảng ở GDD mục 6):** khi chết, mất mọi thứ player đang mang trong chuyến (loot, tài nguyên, tiền nhặt được, đồ tiêu hao, trang bị chưa mặc); giữ trang bị đang mặc và vật phẩm cốt truyện/quest. Vì vậy inventory phải phân biệt được: *đồ cất ở quán*, *đồ đang mang theo*, *slot trang bị đang mặc*, và cờ *vật phẩm quest* trên `ItemData`.
- **Cách làm (✅ ĐÃ CHỐT 2026-11-27, làm ở C1):** `GameState.bag` (túi, 12 ô (đã chơi thử 2026-11-28)) chỉ chứa đồ trong chuyến; `GameState.stash` (kho quán, 30 ô (đã chơi thử 2026-11-28)). Về quán an toàn: túi tự cất vào kho, hiện thông báo `TOAST_ITEMS_STORED`. Chết: túi bị xóa trừ vật phẩm có `ItemData.is_quest_item`; `equipped_weapon` và kho không đổi. Class `Inventory` có `add` (trả về số không vừa), `remove` (đủ hoặc không lấy gì), `count_of`, `get_stacks`, `get_totals`.

### 2.4 Lưu/Tải
- **Chi tiết:** Xem TECHNICAL_ARCHITECTURE.md mục 6.
- **MVP:** ✅ 1 slot, tự lưu khi trở về quán, tải khi bấm "Tiếp tục". **Đã làm ở D1:** lưu ngày, vàng, kho, vũ khí, khách đã phục vụ, ngôn ngữ; tự lưu khi về từ mỏ và sau khi giao món.

### 2.5 Chuyển cảnh & Thời gian
- **Chi tiết:** `SceneRouter` đổi scene giữa Quán và Dungeon, có fade đen. Bộ đếm ngày nằm trong `GameState`.
- **MVP:** ✅ Chuyển cảnh + fade. ✅ ĐÃ CHỐT: mỗi lần từ dungeon về quán (về an toàn hay bị đánh gục) là sang ngày mới. Kiến trúc: `Main` tồn tại suốt game, `SceneRouter` chỉ thay level trong `Main/LevelRoot`. ❌ Đồng hồ trong ngày. **Đã làm ở C1:** `GameState.day` bắt đầu từ 1, tăng khi `level_changed` đi từ mỏ vào quán.
- **S5 (2026-12-04):** ✅ đếm giờ chơi thật (lưu, hiện ở menu tạm dừng). Lần đầu hạ Quản Đốc khi lửa ≥ 4: màn "Hết bản demo" (cảm ơn, số ngày, giờ chơi, dòng wishlist tạm) rồi chơi tiếp ván đó. Mục tiêu demo 20–30 phút. **C4.0 (2026-12-12) thay điều kiện:** hết demo khi mở cầu thang 2-13 xuống tầng 3 lúc đã có Chìa Sắt (tiếng gầm "ĐÀO TIẾP!" rồi màn hết demo ngay trong mỏ); mục tiêu 45–70 phút; xem `redesign/MIGRATION.md` mục 6.

---

## 3. Hệ thống Dungeon

### 3.1 Chiến đấu (Combat)
- **Mục đích:** Hành động cận chiến ngắn, đọc được, có phản hồi mạnh.
- **Chi tiết:**
  - `HitboxComponent` (Area2D gây sát thương) và `HurtboxComponent` (Area2D nhận sát thương) → `HealthComponent` (máu, signal `died`, `health_changed`). **Đã làm ở B1** (`scripts/components/`): hitbox chỉ dò khi `activate(duration)`, trúng mỗi hurtbox tối đa 1 lần mỗi lần kích hoạt; `HurtboxComponent.start_invulnerability()` tắt `monitorable` nên hitbox không thấy hurtbox (dùng chung cho i-frames khi bị đánh và khi né).
  - Đòn đánh theo **hướng chuột** (✅ ĐÃ CHỐT 2026-11-27). **Đã làm ở B2:** `WeaponPivot` (script `PlayerAttack`) xoay theo hướng chuột, hiện vệt vung placeholder và bật hitbox trong `hit_active_time`. Lấy Cuốc Chim ở giá treo cạnh nắp hầm (`GameState.equipped_weapon`). Trúng đòn thì hit-stop: `Level.hit_stop()` tắt xử lý `%Entities` trong thời gian ngắn, không dùng `Engine.time_scale` nên fade và UI không bị ảnh hưởng. Không rung màn hình ở MVP (✅ chốt). **Đổi 2026-12-23 (chủ dự án):** rung màn hình là tùy chọn trong Cài đặt (Tắt / Nhẹ / Mạnh, mặc định Nhẹ), chỉ cho đòn rất nặng; đòn thường không rung.
  - Có cooldown, knockback, i-frames ngắn sau khi bị đánh. **Đã làm ở B4:** player 5 máu, bị đánh thì bất tử 0,8 s (nhấp nháy) và bị đẩy lùi 0,15 s (đã chơi thử 2026-11-28); HUD ô máu góc trên trái. Quái không gây sát thương khi chạm thân.
  - Phản hồi: nháy trắng, hitstop, rung camera.
- **L3 (2026-12-04), đòn tụ lực + 3 vũ khí:** nhấn giữ chuột trái để tụ lực (thanh nhỏ trên đầu, tiếng ngân lên; đầy thì thanh vàng cam nhấp nháy + tiếng "ting"); thả ra khi đầy = đòn tụ lực (sát thương cao hơn, vòng đánh to hơn, đẩy xa hơn, đào ×2), thả sớm = đòn thường. Khi tụ đi chậm; né hoặc bị đánh thì mất lực. Đòn thường ra lúc thả chuột. Máu quái và sát thương nhân đôi (Cuốc Chim 2). Ba vũ khí trong `data/items/`: **Cuốc Chim** (cân bằng, miễn phí), **Dao Phay Bếp** (nhanh, ngắn, nhẹ, đào chậm, 60 vàng 🧪), **Búa Thợ Rèn** (chậm, rộng, đẩy mạnh, đào nhanh, 150 vàng 🧪). Giá vũ khí trong quán: lần đầu lấy Cuốc Chim, sau đó mở bảng mua / chọn vũ khí mang theo. Vũ khí đã mua giữ mãi (cả khi chết), lưu trong save, mất khi Chơi mới.
- **C1.2 (2026-12-11, cải tổ, thay L3):** bỏ tụ lực chung. Mỗi vũ khí là một chuỗi `AttackStep` (lấy đà → trúng → thu; vòng mờ ở chỗ sắp trúng trong lúc lấy đà). Bấm trong lúc một nhát đang chạy được nhớ và nối nhát kế khi nhát đó xong; bấm sau thì nối nếu còn trong `chain_window` (Cuốc 0,45 s). Rìu nối theo **nhịp** (0,30–0,80 s từ lúc nhát trước bắt đầu; bấm sớm = về nhát 1 + thu thêm 0,1 s; đúng nhịp có tiếng "cốc"). Dao giữ chuột là chém liên tục. Chỉ **Búa tụ lực 3 cấp** (0,5 / 1,0 / 1,6 s → 6 / 8 / 11; cấp 2 phá giáp 2 s, cấp 3 phá giáp 3 s + choáng 1,5 s; tự nện sau 2,4 s; bị đánh mất lực, ở cấp 3 không bị khựng; thanh trên đầu đổi màu vàng/cam/đỏ, mỗi cấp một tiếng "keng"). Né hủy đoạn thu (Dao hủy cả đoạn lấy đà, né Dao ngắn hơn 20 % và hồi nhanh hơn). **Chuột phải = đặc biệt** (`WeaponSpecial`, hồi chiêu riêng): Cuốc có **Bổ Giáp** (lấy đà 0,35 s ánh cam + tiếng rít, 3 sát thương, quái có giáp mất giáp 4 s + choáng 1,2 s, hồi 6 s, bị ngắt lúc lấy đà thì hồi 2 s). **Đánh lén** (Dao): trúng quái không giáp từ nón 120° sau lưng +2 sát thương, chớp + tiếng chí mạng. Quái: `HitEffects` (mất giáp, choáng, khựng qua giáp), `Enemy.get_facing()` khóa hướng khi đang đánh; mất giáp tô xanh nhạt, choáng nhấp nháy vàng. Boss chưa bị choáng, mất giáp tối đa 1,5 s (làm lại ở C3). Đặc biệt của Dao/Búa/Rìu ở C1.3.
**C1.3 đặc biệt còn lại:** **Ném Dao** (Dao Phay): dao bay 260 px/s, xa 120 px, xuyên mọi quái (1 sát thương mỗi lượt, đánh lén +2 tính theo hướng dao bay so với hướng quái nhìn), dừng 0,2 s ở tầm xa hoặc tường rồi bay về cắt lần nữa; bấm lại để gọi về sớm; khi dao bay Maren tay không (không đánh thường), chạy nhanh hơn 10 %, vẫn né được; hồi 3 s tính từ lúc bắt dao; đổi vũ khí là dao về ngay. **Nện Đất** (Búa): lấy đà 0,5 s (vòng đỏ bán kính 48 trên đất, đi 20 %), sóng vòng lan 0 → 48 px trong 0,25 s, 3 sát thương, đẩy quái ra ngoài, không phá giáp; lấy đà và sóng không bị ngắt (vẫn mất máu); thu 0,35 s; hồi 7 s. **Xoay Rìu** (Rìu): giữ chuột phải, mỗi 0,25 s 1 sát thương quanh bán kính 22 px, đi 40 %, tối đa 2,5 s; thả ra hoặc bị đánh trúng thì loạng choạng 0,3 s; hồi 8 s từ lúc dừng; Sói Tro đang vồ chạm vòng xoay bị hất ngược và choáng 0,8 s. Dao bay và sóng Nện Đất **làm rơi đá ném** (nhóm `enemy_projectile`, `shoot_down()`).
- **Đầu vào:** `WeaponData`. **Đầu ra:** Signal chết → rơi đồ, nhiệm vụ.
- **MVP:** ✅ 1 vũ khí cận chiến, đánh 1 hướng. ❌ Combo, kỹ năng, vũ khí tầm xa.
- **Khi player chết (✅ ĐÃ CHỐT):** màn hình fade, tỉnh dậy trong quán với máu đầy, áp dụng bảng mất/giữ ở GDD mục 6. Không thêm hình phạt khác khi chưa được duyệt. **Đã làm ở B4:** chờ 0,6 s, fade, tỉnh dậy ở điểm `default` trong quán, giữ vũ khí đã trang bị; bảng mất đồ làm ở CP-C.
- **Chỉ số** (máu, sát thương, cooldown, knockback, i-frames): ✅ đã chơi thử 2026-11-28, giữ nguyên giá trị; nằm trong Resource `.tres`.

### 3.2 Quái vật (Enemy AI)
- **Chi tiết:** State machine đơn giản: `Idle → Chase → Attack → Hurt → Dead`. Chỉ số lấy từ `EnemyData`.
- **Đã làm ở B3 (Thợ Mỏ Rỗng):** `Idle → Chase → WindUp → Attack → Recover`, cộng `Hurt` và `Dead`. Chạm thân **không** gây sát thương (✅ chốt); chỉ đòn sau khi lấy đà mới gây sát thương. Lúc lấy đà, quái đứng yên và nháy đỏ cam; hướng đòn khóa từ lúc bắt đầu lấy đà nên người chơi né sang bên được. Bị đánh trúng thì ngắt lấy đà, bị đẩy lùi, nháy trắng. Chết thì emit `EventBus.enemy_died`, mờ dần rồi bị xóa. Mỏ có 10 con: R1 2, R2 3, R4 3, R3 2 (đã chơi thử 2026-11-28).
- **MVP:** ✅ 1 loại quái cận chiến, đuổi theo khi thấy player, tấn công khi lại gần. ❌ Pathfinding phức tạp (MVP dùng di chuyển thẳng hoặc `NavigationAgent2D` cơ bản).
- **L1 (2026-12-04):** mọi quái dùng chung lớp `Enemy`: chỉ **thấy** player khi trong bán kính phát hiện VÀ không có tường (layer World) chắn đường nhìn; đuổi theo bằng đường đi tìm trên lưới navigation của mỏ. Mất dấu 0,6 s 🧪 thì tới chỗ thấy player lần cuối, đứng nhìn quanh 1,5 s 🧪, rồi đi về chỗ cũ và đứng yên. Bị đánh từ chỗ không thấy thì quay về phía cú đánh. Trạng thái thêm: `Search`, `Return`.
- **L2 (2026-12-04), 3 quái mới** (thông số trong `data/enemies/*.tres`, đều 🧪; mỗi quái có tiếng lấy đà riêng):
  - **Dơi Tro** (`AshBat`, bầy 3–4 `AshBatFlock`): 1 máu, nhanh; lượn quanh player vài giây, rồi đứng nháy + rít và lao thẳng (thân gây sát thương lúc lao). Rơi Cánh Dơi 10% (cuối lô chiều sâu, trước đó 60%) 🧪.
  - **Kẻ Ném Đá Rỗng** (`HollowThrower`): giữ khoảng cách, lùi khi player lại gần; ngắm có vệt đỏ rồi ném đá (`ThrownRock`) bay thẳng, tường chặn, né được. Rơi Nấm Hang 50%.
  - **Bọ Giáp Than** (`CoalBeetle`): trâu, chậm, có giáp (đánh không ngắt, không đẩy lùi); lấy đà có vệt đường húc rồi húc thẳng; đâm tường thì choáng 1,8 s và nhận gấp đôi sát thương. Rơi 2–3 Than Hồng.
  - Trạng thái thêm `Stunned`. Mỗi phòng mẫu có tổ hợp quái khác nhau; phòng Vỉa Than Giàu đông nhất.

### 3.3 Rơi đồ (Loot)
- **Chi tiết:** `EnemyData.loot_table` gồm các cặp `{item, chance, min_qty, max_qty}`. Khi chết, sinh `Pickup` trên mặt đất; player chạm vào thì nhặt.
- **MVP:** ✅ 1 loại tài nguyên, tỉ lệ rơi cố định. **Đã làm ở C2:** tên thực tế là `EnemyData.loot: Array[LootEntry]` (`item`, `chance`, `min_count`, `max_count`); Thợ Mỏ Rỗng rơi 1 Nấm Hang 50% (đã chơi thử 2026-11-28); 4 nấm mọc sẵn trong mỏ (đã chơi thử 2026-11-28).

### 3.4 Sinh dungeon
- **Chi tiết dài hạn:** Ghép các phòng thiết kế sẵn (room templates) theo graph, có phòng chiến đấu, phòng thưởng, phòng boss.
- **✅ L1 / VS-C (2026-12-04):** mỗi chuyến ghép **phòng đầu cố định** (có thang) với **4–6 phòng mẫu** chọn từ 8 phòng thiết kế tay (`scenes/dungeon/rooms/`), xếp trên lưới (mỗi phòng 24×16 tile), mọc dần từ một phòng đã đặt nên các phòng tạo thành cây (giữa 2 phòng chỉ có 1 đường). Cửa rộng 4 tile ở giữa cạnh, chỉ mở giữa 2 phòng được nối. Seed in ra log (`Mine layout seed N: ...`), cùng seed ra cùng mỏ (cả vỉa). Ô lưới trống trong khung bố cục là đá đặc. Mỗi phòng có quái, 1 nấm và chỗ vỉa riêng. Vỉa: 3 phòng thường giữ 1 vỉa mỗi phòng; **Vỉa Than Giàu** (`coal_seam`) giữ 3 trong 4 chỗ vỉa nhưng có 5 Thợ Mỏ (thưởng cho người chơi giỏi). Camera giới hạn theo khung bố cục. Phòng sâu nhất (nhiều cửa nhất tính từ phòng đầu) dành cho boss ở L4.
- **✅ L4 (2026-12-04):** sau khi ghép xong, **phòng boss** (`mine_room_boss`) được gắn vào phòng sâu nhất còn ô trống bên cạnh, nên luôn là phòng sâu nhất và chỉ có 1 cửa. Cửa có 2 lò lửa đỏ; tới gần thì có thông báo + tiếng tù và (1 lần mỗi chuyến).
- **MVP (cũ):** ❌ Chỉ 1 khu vực thiết kế tay. **Đã làm ở A4:** Mỏ Bỏ Hoang graybox gồm 4 phòng 24×21 tile xếp 2×2, nối nhau bằng lối đi rộng 3 tile theo đường R1 → R2 → R4 → R3; có cột đá; thang ở phòng đầu là lối vào và lối ra về quán (đã chơi thử 2026-11-28).

### 3.5 Boss
- **MVP:** ❌ (Vertical Slice).

---
- **✅ L4 (2026-12-04), Quản Đốc Rỗng** (`HollowForeman`, `data/enemies/hollow_foreman.tres`, thông số 🧪): chỉ đánh khi player ở trong phòng boss; ra khỏi phòng thì thôi đuổi (không hồi máu). Giáp: đòn đánh không ngắt được. Ba đòn có báo trước bằng hình + âm: **đập đất** (vòng đỏ trên sàn), **lao thẳng** (vệt đường lao; đâm tường thì choáng và nhận gấp đôi sát thương), **gọi Thợ Mỏ Rỗng** (vòng nhỏ chỗ chúng mọc; không rơi đồ; chỉ mọc ở chỗ boss nhìn thẳng tới được, không có chỗ thì gọi ít hơn). **B3 (2026-12-06, theo bot):** 120 máu, đập đất và lao 1 sát thương, nghỉ 2,2 s sau mỗi đòn, đập đất xong 10 s mới đập lại (khoảng hở để áp sát đánh), gọi 1 Thợ Mỏ mỗi 20 s 🧪. Lao chỉ choáng khi đâm vào tường phía trước; cả sàn phòng boss tính là trong trận (đứng sát tường không làm boss mất dấu); người chơi đứng ở ô cửa mà trong tầm đập đất thì boss vẫn đập. **Pha 2** khi còn ≤ 50% máu: gầm, gọi quân ngay, nhanh hơn, lấy đà ngắn hơn, lao xong nối đập đất. Thanh máu boss ở giữa mép trên màn hình. Hạ lần đầu: thêm 10 Than Hồng + đoạn thư mới (gợi tầng hầm) + mở công thức ở L5; lần nào cũng rơi 4–5 Than Hồng. Trạng thái đã hạ được lưu.

## 4. Hệ thống Quán trọ

### 4.1 Nấu ăn (Cooking)
- **Mục đích:** Biến tài nguyên dungeon thành giá trị (tiền + buff).
- **Chi tiết:** Tương tác với bếp → chọn công thức có đủ nguyên liệu → trừ nguyên liệu → sau `cook_time` nhận món. Dữ liệu từ `RecipeData`.
- **MVP:** ✅ 1 công thức, 1 bếp, nấu xong ngay hoặc chờ vài giây. **Đã làm ở C4:** `RecipeData` (`ingredients: Array[RecipeIngredient]`, `result`, `cook_time`), `data/recipes/mushroom_stew.tres` (2 Nấm Hang → 1 Súp Nấm, 1,5 s (đã chơi thử 2026-11-28)). Nguyên liệu lấy từ kho quán, món nằm trong kho đến khi giao.
- **L5 (2026-12-04):** bếp mở bảng chọn món (`CookPanel`, dừng game) với 5 công thức: Súp Nấm (2 Nấm Hang), Xiên Cánh Dơi (2 Cánh Dơi + 1 Nấm), Trà Rêu Sáng (2 Rêu Phát Sáng), Bánh Rêu Nướng (1 Rêu + 2 Nấm), Lẩu Than Hồng (2 Nấm + 1 Cánh Dơi + 2 Than Hồng; hiện "???" cho tới khi hạ Quản Đốc Rỗng) 🧪. Mỗi dòng ghi cần gì, kho đang có bao nhiêu, buff khi ăn; nút ghi "Thiếu" / "Kho đầy" khi không nấu được. Rêu Phát Sáng mọc sẵn ở 4/8 phòng mẫu (1 rêu mỗi bụi, khoảng 2,5 rêu mỗi chuyến) 🧪.

### 4.2 Khách hàng (Customers)
- **Chi tiết:** Khách đến, ngồi vào chỗ, yêu cầu món. Player mang món đến (tương tác) → nhận tiền. Khách có độ kiên nhẫn; hết kiên nhẫn thì bỏ đi.
- **MVP:** ✅ 1 khách, xuất hiện cố định mỗi ngày, yêu cầu 1 món. ❌ Kiên nhẫn, danh tiếng, nhiều khách. **Đã làm ở C5:** `CustomerData` + `weary_traveler.tres`; Lữ Khách mỗi ngày 1 lần, chưa có món thì đứng chờ mãi; giao Súp Nấm từ kho nhận 15 vàng (đã chơi thử 2026-11-28). **VS-E1:** giá lên 30 vàng 🧪; Ngọn Lửa Gốc cấp 3 mở chỗ cho Lữ Khách thứ hai ở bàn khác (`seat = 2`).
- **L5 (2026-12-04):** 3 loại khách, mỗi loại 1 lần mỗi ngày: Lữ Khách (Súp Nấm, 30 vàng, từ cấp 1), Thợ Mỏ Già (Xiên Cánh Dơi, 50 vàng, từ cấp lửa 2, đứng ở quầy), Người Đưa Thư Đường Tro (Trà Rêu Sáng, 20 vàng, từ cấp lửa 4) 🧪. Cánh Dơi hiếm (10% mỗi con dơi) nên Thợ Mỏ Già là phần thưởng cho người đánh giỏi (xem `ECONOMY_BALANCING.md` mục 6). `CustomerData.min_hearth_level`, `prompt_key`. Mỗi món vừa bán được vừa ăn được: bán lấy vàng hay ăn lấy buff là lựa chọn của người chơi.

- **S2 (2026-12-04):** thân thiết với khách: đúng món thích +3 điểm, món khác +1 (khách trả nửa giá). 3 mốc mỗi khách, mỗi mốc một đoạn hội thoại riêng + quà nhỏ (nguyên liệu, món, vàng; Thợ Mỏ Già mốc 3 giảm 15% giá vàng lò rèn). Lưu trong save. Số mốc: `DECISION_LOG.md`, lời thoại: `STORY_BIBLE.md` mục 2c.

### 4.3 Kinh tế (Economy)
- **Chi tiết:** Tiền (`gold`) trong `GameState`. Nguồn thu: phục vụ khách, bán vật phẩm. Chi: mua nguyên liệu, nâng cấp, trang bị.
- **MVP:** ✅ Chỉ thu tiền từ khách, hiển thị trên HUD. ❌ Cửa hàng, nâng cấp. **Đã làm ở C5:** HUD góc trên phải hiện ngày và vàng.
- **VS-E1:** chỗ tiêu vàng là Ngọn Lửa Gốc (mục 5.1). Bảng giá và nhịp: `ECONOMY_BALANCING.md`.
- **S0 (2026-12-04):** Lò Rèn là chỗ tiêu vàng + Than Hồng sau cấp lửa 5 (mục 4.4). Nút đổi vàng lấy than của L0 đã bỏ.

### 4.4 Chế tạo (Crafting)
- **Chi tiết:** Tương tự nấu ăn nhưng ra trang bị/vật phẩm. Dùng chung khung `RecipeData` với trường `station_type` để phân biệt bếp/lò rèn.
- **MVP:** ❌
- **S0 — Lò Rèn (2026-12-04):** trạm trong quán, nâng cấp vũ khí đã có (không chế tạo đồ mới). Mỗi vũ khí 3 cấp hợp tính cách (Cuốc Chim cân bằng, Dao Phay Bếp tốc độ + chí mạng, Búa Thợ Rèn sát thương + đẩy lùi); giá vàng + Than Hồng tăng dần; cấp n cần lửa ≥ n + 2. Dữ liệu `WeaponUpgrade` trong `upgrades` của `WeaponData`. Cấp rèn lưu trong save, Chơi mới xóa. Giá và nhịp: `ECONOMY_BALANCING.md` mục 7.
- **C4.1 — Mở khóa dần (2026-12-12):** Lò Rèn hiện từ lửa cấp 2 và giờ **rèn vũ khí mới** từ bản vẽ tìm trong mỏ (Dao Phay 1-7, Búa từ Kẻ Phá Đá); giá vũ khí chỉ chọn vũ khí đã rèn. Bếp chỉ hiện món đã có cuộn công thức. Lửa cấp 2 dạy Nổ Than. Chi tiết `redesign/UNLOCKS.md` mục 1b.

### 4.5 Nhân viên (Staff) — Lô Nhân Viên, 🧪 2026-12-18
- **Mục đích:** chỗ tiêu vàng chính sau lửa cấp 5. Chỉ có ở **bản đầy đủ**: mở khi có Chìa Sắt (cờ thế giới `key_iron`, tức đạt mục tiêu demo); bản xuất có tính năng `demo` không bao giờ mở. Demo (Mỏ tầng 1–2, nhịp, giá) không đổi.
- **Bảng Tuyển Người** (cạnh cửa quán, dưới bảng bản đồ): ẩn hẳn tới khi mở; lúc mở hiện thông báo và lấp lánh (`Unlocks.NEW_STAFF`) tới lần đầu bấm E. Bảng liệt kê 3 người, mỗi dòng có lời giới thiệu, tác dụng, nút Thuê (phí thuê + lương/ngày) hoặc Cho nghỉ, và tổng lương mỗi sáng.
- **Lương mỗi sáng** (khi sang ngày, sau tiền phòng trọ): trả theo thứ tự trên bảng tới khi hết vàng; người không được trả **nghỉ hôm đó** (xám, có chữ "z"), vẫn còn trong danh sách, sáng hôm sau trả được thì làm lại. Không bao giờ âm vàng.
- **3 vai, mỗi vai có tác dụng thấy được trong quán:**
  - **Phụ Bếp Brenna** (thuê 60, lương 15): đứng cạnh bếp khuấy nồi; bếp nấu nhanh gấp đôi khi chị làm (hơi bốc lên). Mỗi sáng nấu tối đa 3 phần từ kho, ưu tiên món khách hôm nay và khách trọ sẽ gọi, chỉ nấu món đã biết công thức.
  - **Chạy Bàn Pip** (thuê 80, lương 20): đi lại giữa quầy sổ trọ và khách, bưng khay; cứ 3 s chọn một khách đang chờ có món trong kho (hoặc khách trọ chờ ăn sáng) rồi mang món tới, khách trả tiền như bình thường + 5 vàng tiền boa. Không bưng cho khách đang có hội thoại mới (để người chơi tự nghe).
  - **Khuân Vác Lão Odo** (thuê 100, lương 25): đứng cạnh thùng hàng; mỗi sáng mang về 2 Than Hồng + 2 Nấm Hang (thêm 2 Gỗ Tro khi rừng đã mở), thùng hiện đúng những món vừa mang. Phụ Bếp dùng được hàng này ngay buổi sáng đó.
- **Save:** khóa `staff` (`hired`, `off_today`) trong save ván chơi; trường mới, save cũ đọc được (không ai được thuê) nên không tăng `save_version`.
- **Debug:** Alt+F11 = có Chìa Sắt + thuê đủ 3 người miễn phí.
- Số liệu đo bằng bot: `ECONOMY_BALANCING.md` mục 7e.

### 4.6 Nâng cấp cơ sở vật chất
- **Chi tiết:** Tiêu tiền + vật liệu dungeon để mở phòng, thêm bàn, nâng bếp.
- **MVP:** ❌

---

## 5. Hệ thống xuyên suốt

### 5.1 Ngọn Lửa Gốc (Hearth Flame) — hệ thống bản sắc
- **Vai trò (✅ ĐÃ CHỐT):** cơ chế quan trọng gắn với sự tồn tại và phát triển của quán.
- **Chi tiết (ĐỀ XUẤT ❓):** Xem GDD mục 5.2. Cấp lửa quyết định giới hạn độ sâu dungeon và sức chứa quán.
- **MVP:** ❌ (nhưng kiến trúc `GameState` phải chừa chỗ cho nó).
- **✅ VS-E1 (chủ dự án chốt 2026-11-28, đã làm):** lò sưởi trong quán là Interactable, mở panel nhóm lửa. Tài nguyên **Than Hồng** (`ember_coal`) đào từ 3 vỉa than mỗi chuyến (L0; trước đó 2–3) (3 cú Cuốc Chim, rơi 2–3), theo luật túi/kho/chết như nấm. 5 cấp, giá lấy vàng + Than Hồng trong kho:
  - Cấp 2 (30 + 5): bếp nấu 2 bát một lần, nhanh hơn.
  - Cấp 3 (120 + 10, D1): đèn xuyên được cái lạnh ở cầu thang Mỏ tầng 1; thêm Lữ Khách thứ hai mỗi ngày.
  - Cấp 4 (250 + 18, D1): +1 máu tối đa vĩnh viễn.
  - Cấp 5 (430 + 24, D1): né lướt xa hơn; đèn xuyên được cái lạnh ở cầu thang Mỏ tầng 2 (hết demo).
  - Mỗi cấp mở 1 đoạn thư của người chủ cũ (`STORY_BIBLE.md` mục 2). Ánh lửa to và sáng dần theo cấp. Dữ liệu: `data/hearth/hearth_levels.tres`. Cấp và đoạn thư được lưu; Chơi mới về cấp 1.
  - **L0 (2026-12-04):** panel có nút **Đổi vàng lấy Than Hồng**: 15 vàng / 1 than 🧪, tối đa 3 lần mỗi ngày 🧪, than vào thẳng kho, số lần đã đổi trong ngày được lưu. Ẩn ở cấp tối đa. Đây cũng là chỗ tiêu vàng cho người chơi đào ít than. **Đã bỏ ở S0**, thay bằng Lò Rèn (mục 4.4).

### 5.2 Nhiệm vụ (Quests)
- **Chi tiết:** `QuestData` với các mục tiêu (giết X, thu thập Y, mang Z cho NPC). Theo dõi qua signal `EventBus`.
- **MVP:** ❌ (Yêu cầu món của khách đóng vai trò "nhiệm vụ" đơn giản nhất.)
- **S3 (2026-12-04):** ✅ hệ thống nhiệm vụ "tìm vật phẩm trong mỏ, mang về cho khách" (`QuestData`, `QuestBook`). Nhiệm vụ đầu: Người Đưa Thư nhờ tìm Túi Thư Thất Lạc (phòng ngẫu nhiên, không mất khi chết); trả túi được 40 vàng, +3 thân thiết, một lá thư của chủ cũ. Sổ nhiệm vụ ở panel túi đồ.

### 5.3 Hội thoại (Dialogue)
- **Chi tiết:** Dữ liệu hội thoại ở `data/dialogues/`. Cân nhắc addon Dialogue Manager ❓ hoặc tự viết hệ thống đơn giản.
- **MVP:** ❌ Chỉ hộp thoại 1 dòng khi tương tác với khách.
- **S1 (2026-12-04):** ✅ hộp thoại dưới đáy màn hình (tên người nói, chữ chạy, click/E để tiếp, Esc bỏ qua, 2–3 lựa chọn, đặt cờ cốt truyện). Dữ liệu `DialogueData` trong `data/dialogue/`. Bấm E vào khách: chào, Đưa món / Hỏi chuyện dưới mỏ / Thôi. Cờ lưu trong save.
- **B0 (2026-12-06):** ✅ phục vụ nhanh: E vào khách giao luôn món khách thích nếu không có gì mới để nói (mốc thân thiết, nhiệm vụ); còn lại mới mở hộp thoại.
- **S4 (2026-12-04):** ✅ cảnh mở đầu khi Chơi mới (hội thoại trên nền quán lạnh, Maren đọc thư và nhóm Ngọn Lửa Gốc lần đầu; Esc bỏ qua).

### 5.6 Gợi ý lần đầu (S4, ✅ 2026-12-04)
- 8 gợi ý theo ngữ cảnh, mỗi cái 1 lần mỗi ván: lấy vũ khí, xuống mỏ, nhặt đồ, về quán, nấu, nhóm lửa, tụ lực, né. Hiện lần lượt ở giữa trên màn hình 6 giây 🧪, ghi đúng phím đã gán. Tắt được trong Cài đặt ("Hiện gợi ý").

### 5.4 Buff từ món ăn
- **Chi tiết:** Ăn món trước khi xuống dungeon → buff tạm thời trong chuyến đi (ví dụ +máu tối đa).
- **MVP:** ✅ Đã làm ở D3 (2026-11-28): ở quán, chọn Súp Nấm trong kho (panel túi đồ) → "Ăn" → +2 máu tối đa (`ItemData.buff_max_health`) cho chuyến xuống mỏ kế tiếp; HUD thêm 2 ô màu vàng cam; mất khi về quán hoặc khi chết; mỗi chuyến 1 lần; có trong save (`max_health_buff`). Món duy nhất của MVP vừa bán được vừa ăn được.
- **L5 (2026-12-04):** mọi món đều ăn được, **1 món mỗi chuyến** (`GameState.food_buff`): Súp Nấm +2 máu tối đa; Xiên Cánh Dơi +1 sát thương mỗi đòn; Trà Rêu Sáng +20% tốc độ chạy; Bánh Rêu Nướng né hồi nhanh hơn 40%; Lẩu Than Hồng +1 máu tối đa và hồi 1 máu mỗi 10 s khi ở trong mỏ 🧪. HUD có icon món đang hiệu lực cạnh ô máu. Mất khi về quán hoặc khi chết.

### 5.5 Ngôn ngữ (Localization)
- **✅ ĐÃ CHỐT:** hỗ trợ tiếng Anh và tiếng Việt. Mọi văn bản hiển thị (UI, tên vật phẩm, thoại) dùng khóa dịch, không viết cứng trong script. Kiến trúc ở TECHNICAL_ARCHITECTURE.md mục 5.1.
- **MVP:** ✅ Dùng khóa dịch cho mọi chuỗi hiển thị. ❌ Dịch đầy đủ, menu chọn ngôn ngữ.

---

### 5.7 Bảng bản đồ và khu thám hiểm (R0, ✅ 2026-12-11)
- Bảng bản đồ cạnh cửa trước của quán: chọn khu cho chuyến tiếp theo. Nắp hầm vẫn xuống thẳng Mỏ.
- **Mỏ Bỏ Hoang** mở từ đầu. **Rừng Tro** mở khi hạ Quản Đốc Rỗng lần đầu (thông báo "Bảng bản đồ có nơi mới"). **Tàn Tích** hiện "Chưa mở".
- Mọi khu cùng luật: seed riêng mỗi chuyến, chết mất túi (trừ đồ nhiệm vụ), về quán thì túi vào kho, sang ngày, buff món ăn dùng cho chuyến đó.
- Lên đường tới Rừng Tro: Maren tự mang theo tối đa 3 🧪 Than Hồng từ kho (để thắp Đèn Lồng).

### 5.8 Rừng Tro: phòng, Sương Tro, Đèn Lồng (R1, ✅ 2026-12-11)
- Ghép ngẫu nhiên 4–6 trong 8 phòng mẫu + phòng đầu + khoảng trống boss ở cuối (sâu nhất), như mỏ. Cây là vật cản: lối hẹp 1–2 ô và khoảng trống rộng.
- **Sương Tro:** chỉ thấy rõ trong bán kính ~5,5 ô quanh Maren 🧪; quái ngoài vùng đó bị che. Quái lấy đà luôn hiện lên trên sương và có âm báo, nên đòn nào cũng né được.
- **Đèn Lồng:** mỗi phòng thường có 1 cái, luôn nhìn thấy. Thắp bằng 1 Than Hồng trong túi → cả phòng sáng tới hết chuyến. Phòng đầu sáng sẵn. Chọn Rừng Tro ở bảng bản đồ tự mang theo tối đa 3 Than Hồng (chết là mất, về thì vào lại kho).

### 5.9 Quái Rừng Tro (R2, ✅ 2026-12-11)
- **Sói Tro:** đi theo đàn 2–3 con, vòng ra sau lưng và hai bên Maren, gầm + vạch hướng rồi vồ. Ít máu, nhanh. Rơi Thịt Sói.
- **Gốc Rễ Rỗng:** đứng yên, vẽ vòng tròn dưới chân Maren rồi rễ trồi lên; bước ra khỏi vòng là né được. Nhiều máu, đánh không ngắt. Rơi Nhựa Cây.
- **Đốm Tro:** bay lại gần, phồng lên rồi tự nổ theo vùng. Giết kịp (tụ lực / vũ khí nặng) hoặc né ra ngoài vòng.
- Mọi đòn có báo trước nhìn và nghe được kể cả trong Sương Tro.

### 5.10 Tài nguyên rừng, Rìu Tiều Phu, món rừng (R3, ✅ 2026-12-11)
- **Gỗ Tro:** chặt thân cây đổ như đào vỉa (Rìu 2 nhát, Cuốc 4, Búa 3, Dao Phay 8). **Quả Mọng Đêm:** hái bụi bằng E, 1 lần mỗi chuyến. **Nhựa Cây:** rơi từ Gốc Rễ Rỗng. **Thịt Sói:** rơi từ Sói Tro.
- **Rìu Tiều Phu** (120 vàng, giá vũ khí, có sau khi mở Rừng Tro): sát thương trung bình, chặt gỗ nhanh, đào than chậm; nhát thứ 3 liên tiếp mạnh hơn. Rèn 3 cấp.
- **Món rừng:** Bánh Quả Mọng Đêm (nhìn xa hơn trong Sương Tro), Thịt Sói Nướng Nhựa (giảm sát thương nổ). Một món mỗi chuyến như cũ.

### 5.11 Boss Lão Gạc Tro (R4, ✅ 2026-12-11)
- Phòng boss cố định ở cuối Rừng Tro. Hươu khổng lồ gạc cháy; gạc tỏa sáng trong Sương Tro nên luôn thấy được boss.
- Đòn: quét gạc hình quạt về phía Maren, lao tới theo đường thẳng (đâm cây/vách thì choáng, nhận gấp đôi sát thương), gọi 2 Sói Tro. Pha 2 (dưới 50 %): sương dày lên, chỉ còn ánh gạc, nhanh hơn, lao xong quét liền.
- Hạ lần đầu: đoạn thư mới, công thức Hầm Thịt Sói Hun Khói (hồi máu khi hạ quái), nhiều Gỗ Tro. Sau đó chỉ rơi Gỗ Tro.

### 5.12 Quán mở rộng: Lửa cấp 6–7, phòng trọ, Thợ Săn, Đường Tro (R5, ✅ 2026-12-11)
- **Lửa cấp 6–7:** chỉ mở sau khi mở Rừng Tro; tốn vàng + Than Hồng + **Gỗ Tro**. Cấp 6 mở 2 phòng trọ; cấp 7 thêm phòng thứ 3 và phòng sưởi.
- **Phòng trọ:** khách vừa được mời ăn sẽ thuê phòng trống qua đêm. Sáng hôm sau khách trả tiền phòng (phòng sưởi đốt 1 Gỗ Tro để thu thêm) rồi gọi món ăn sáng riêng; mang lên từ Sổ phòng trọ để nhận tiền boa và thân thiết. Không mang thì khách rời đi.
- **Thợ Săn Tro:** khách mới khi đã mở Rừng Tro, thích Thịt Sói Nướng Nhựa, 3 mốc thân thiết.
- **Nhiệm vụ Đường Tro:** tiếp sau Túi thư thất lạc, Người Đưa Thư nhờ tìm hộp thiếc trong Rừng Tro; trả vàng và một đoạn thư.

### 5.13 Đêm Lửa Lớn (cuối lô Rừng Tro, ĐỀ XUẤT 2026-12-11)
- Ở panel lò sưởi khi Ngọn Lửa Gốc đạt cấp 7: trả **80 vàng + 6 Gỗ Tro** (🧪) để đốt lửa lớn, chuyến đi kế tiếp (mỏ hoặc rừng) có **+1 máu tối đa** (🧪). Hết khi về quán hoặc chết; chỉ đốt được 1 lần cho mỗi chuyến.
- Mục đích: chỗ tiêu vàng và gỗ lặp lại được sau khi đã lên cấp 7 và rèn hết vũ khí, để hai thứ này không dồn mãi. Lưu trong save (`bonfire_warmth`), chơi mới thì xóa.

### 5.14 Tàn Lửa: thanh Hơi Ấm và kỹ năng (C1.4, 🧪 2026-12-11)
- Thiết kế: `redesign/SKILLS.md` (✅ ĐÃ DUYỆT). **Hơi Ấm** 0–100 chỉ có trong chuyến đi (HUD: thanh cam 4 vạch dưới hàng máu, ẩn ở quán). Đầu chuyến 25 (lửa cấp 4+: 40); về quán hoặc chết về 0; không lưu.
- Tăng: đòn thường trúng quái +4 (Dao +2, `WeaponData.warmth_per_hit`), đòn đặc biệt trúng +6 mỗi quái, hạ quái +8 (boss +25, `EnemyData.warmth_on_kill`), **né sát đòn** +10 (một lần mỗi lần né: đòn chạm vào lúc bất tử của né), thắp lửa trong chuyến (đèn lồng) +15. Bị đánh không mất Hơi Ấm.
- 3 ô: Di chuyển (Shift), Chiến đấu (Q), Phép (F). Ô chưa có kỹ năng thì ẩn; thiếu Hơi Ấm thì ô tối, bấm có tiếng "xịt" và viền đỏ nhấp nháy; đang hồi thì bóng tối phủ dần. Không dùng ở quán. Dùng kỹ năng giống né: hủy được đoạn thu của nhát đánh.
- **Bàn Thờ Lửa** cạnh lò sưởi (hiện khi đã mở kỹ năng đầu tiên): chọn kỹ năng cho từng ô, mô tả kèm giá Hơi Ấm và thời gian hồi. Kỹ năng mở (`unlocked`) và lựa chọn ô được lưu.
- 4 kỹ năng đầu: **Bước Tro** (20, hồi 2 s): lướt 56 px theo hướng đi (đứng yên thì theo chuột), xuyên màn tro mỏng (nhóm `ash_veil`) và quái, bất tử 0,2 s. **Đỡ Lửa** (10, hồi 1,5 s): cửa sổ 0,2 s; đòn cận chiến trúng lúc đó bị đỡ: kẻ đánh choáng 1,5 s (kể cả có giáp; boss miễn choáng tới C3), bị phản 3 sát thương, hoàn 15 Hơi Ấm; trượt thì đứng hở 0,4 s. **Nổ Than** (30, hồi 5 s): cục than bay 160 px/s, tối đa 96 px, nổ khi chạm tường/quái/hết tầm, bán kính 28, 3 sát thương, phá tường nứt (nhóm `cracked_wall`). **Mắt Lửa** (15, hồi 10 s): 8 s hiện vật ẩn (nhóm `fire_eye_reveal`) và quái trong Sương Tro hiện viền.
- 6 kỹ năng còn lại (C1.5): **Móc Xích** (15, hồi 3 s): xích bay tới 112 px theo hướng chuột, bắt vật đầu tiên trong dải rộng 12 px: vòng móc sắt kéo Maren qua (bay qua vực và hố tro), quái nhẹ bị kéo về sát Maren và choáng 0,5 s, quái có giáp/boss kéo Maren tới nó; trượt thì xích quay về (vẫn tốn). **Cầu Than** (25, hồi 8 s): dải than dài 64 px, rộng 12 px theo hướng chuột; hố tro dưới dải đi qua được 6 s; còn đứng trên hố lúc cầu vỡ thì rơi về đầu cầu và mất 1 máu. **Vết Than** (20, hồi 6 s): dấu lên quái gần chỗ ngắm nhất trong 96 px quanh Maren; 3 đòn kế của Maren trúng nó +1; sau 4 s hoặc khi nó chết, dấu nổ 2 sát thương bán kính 24; không có quái thì không dùng, không tốn. **Vòng Lửa** (40, hồi 12 s): vòng bán kính 40 theo Maren 3 s, quái trong vòng mất 1 máu mỗi 0,5 s, đạn bay vào cháy rụi, rễ khô sát vòng bắt lửa sau 3 s; Maren vẫn đi và đánh bình thường. **Đuốc Gốc** (25, hồi 14 s; sửa 2026-12-12): ném đuốc theo hướng nhắm tối đa 96 px (tường chặn, bay qua quái và chướng ngại), cháy 8 s, vùng lửa bán kính 40: quái trong vùng mất 1 máu mỗi 0,5 s và bị đẩy nhẹ, Dơi Tro và Đốm Tro quay đầu ở mép không bay vào; xua Sương Tro bán kính 96, thắp đèn lồng (+15 Hơi Ấm mỗi đèn) và đốt rễ khô trong vùng lửa; một đuốc mỗi lúc. **Hơi Ấm Lan** (50, hồi 25 s; sửa 2026-12-12): đặt vòng sưởi bán kính 48 tại chỗ đứng trong 6 s; Maren trong vòng hồi 1 máu mỗi 1,5 s (tối đa 4 mỗi vòng, số hồi máu xanh ấm), không cần đứng yên, bị đánh không hủy; quái Rỗng trong vòng chậm 40 % và lấy đà dài thêm 30 %, boss chỉ chậm 15 %; dùng được cả khi đầy máu.
- Chướng ngại (scene dùng lại ở `scenes/dungeon/obstacles/`, kích thước chỉnh bằng `size`): **màn tro** (Bước Tro), **tường nứt** (Nổ Than), **tường ảo** (Mắt Lửa: đi xuyên khi đang sáng), **vực** + **vòng móc** (Móc Xích), **hố tro** (Cầu Than, Móc Xích bay qua), **rễ khô** (Đuốc Gốc, hoặc Vòng Lửa đứng sát 3 s). Hồi chiêu gắn với ô, đổi kỹ năng trong ô không xóa hồi.
- Cách mở kỹ năng (Tàn Lửa nhặt được) làm ở C4; trong C1 mở bằng phím debug ở phòng thử nghiệm.
- **Bộ nhớ bấm đòn đặc biệt** 🧪: bấm chuột phải lúc đang vung (lấy đà hoặc trúng) trong vòng 0,2 s (`WeaponData.special_buffer`) trước khi hết phần trúng thì đòn đặc biệt ra ngay khi hết phần trúng, bỏ nhát nối đang chờ; hướng theo lúc bấm. Bấm sớm hơn thì bị bỏ. Né, bị đánh, đổi vũ khí xóa lần bấm chờ. Búa đang tụ lực không nhận.
- HUD (C1.6): ô đầu tiên bên trái là **đòn đặc biệt** của vũ khí đang mang (phím chuột phải), bóng tối phủ theo thời gian hồi; ba ô kỹ năng bên cạnh.
- Gợi ý lần đầu mới (C1.6): đòn đặc biệt (lần đầu đi chuyến), tụ lực (chỉ khi mang Búa), kỹ năng (khi mở kỹ năng đầu tiên), Bàn Thờ Lửa (ở quán khi đã có kỹ năng). Gợi ý "tụ lực" khi hạ quái đổi thành gợi ý đặc biệt.

### 5.15 Phòng thử nghiệm (C1.6, chỉ bản debug)
- Phím **`** (dấu huyền, cạnh số 1; trước là F8, đổi vì trùng phím Dừng của editor) ở bất kỳ đâu khi đang chơi: vào phòng thử nghiệm; bấm lần nữa để dựng lại phòng. Không tính ngày, không lưu túi; chết thì hồi đầy máu tại chỗ. Ra bằng F3 (về quán).
- Sàn rộng 40×22 ô; 6 hốc ở tường trên, mỗi hốc chặn bằng một chướng ngại (màn tro, tường nứt, tường ảo, vực có vòng móc, hố tro, rễ khô); một hình nộm có giáp (500 máu, không đánh, hồi đầy 3 s sau đòn cuối), một đèn lồng, một Bàn Thờ Lửa.
- Phím: **1–7** gọi Thợ Mỏ Rỗng, bầy Dơi Tro, Kẻ Ném Đá, Bọ Giáp Than, đàn Sói Tro, Gốc Rễ Rỗng, Đốm Tro; **8** đặt lại hình nộm; **0** xóa quái; **R** vũ khí kế tiếp (sở hữu cả 4); **T** mở mọi kỹ năng + Hơi Ấm 100 + xóa hồi chiêu. Bảng phím hiện góc trên phải.
- Số sát thương nổi lên trên mọi quái (chỉ trong phòng này).

### 5.16 Mỏ cố định 3 tầng (C2, 🧪 2026-12-12)
- Thiết kế: `redesign/MINE_LEVEL_DESIGN.md` (✅ ĐÃ DUYỆT). Mỏ không còn ghép ngẫu nhiên: 3 tầng vẽ tay, mỗi tầng 12–13 phòng + 1 phòng bí mật, phòng 24×16 ô đặt trên lưới; cửa giữa hai phòng kề nhau tự cắt khi có liên kết. Dữ liệu ở `data/floors/mine_floor_N.tres`, phòng ở `scenes/dungeon/mine/floor_N/` (sinh bằng `tools/gen_mine_floors.py` rồi chỉnh tay).
- Loại lối: mở, **cửa một chiều** (chỉ mở từ phía phòng a), **cổng khóa** (cần chìa), **cổng cờ** (mở khi câu đố/ xe goòng xong), **chướng ngại kỹ năng** (6 loại C1). Chìa, tài liệu, Mảnh Ký Ức, Di Vật Ysolde, bản thiết kế, công thức là **cờ thế giới** (`GameState.world`), giữ khi chết, lưu trong save.
- Rương thường và rương khóa (chìa nhỏ của tầng); đã mở thì giữ mở. Câu đố: Đèn Ca (1-04, thứ tự bốn hướng), Xe Goòng (2-05, gạt cần rồi đẩy xe phá rào), Van Hơi (2-10, ba kim cùng vạch xanh; quá đỏ thì xì hơi 1 sát thương), Huy Hiệu Vael (3-08, bậc đá theo thứ tự; giẫm "con mắt" thả 2 Dơi Tro). Sai thì làm lại được, không mất gì lâu dài.
- Mini-boss tạm (C2): quái thường to 1,5 lần, nhiều máu; lần đầu cho chìa/kỹ năng/bản thiết kế; hạ lại cho 3 Than Hồng. Mini-boss thật làm ở C3.
- **Thang máy** 🧪: ở 1-01; trạm 2-01 và 3-01 kích hoạt khi tới lần đầu. Ở tầng 1 đi thẳng xuống trạm sâu nhất đã mở; ở tầng 2–3 dùng thang máy để về quán. Cầu thang nối tầng (xuống ở phòng cuối, lên ở phòng đầu).
- Mỗi ngày quái, nấm, vỉa mọc lại; trong cùng ngày thứ đã hạ/nhặt không quay lại khi đổi tầng. Từ ngày 2 có 40% một biến thể nhỏ: sập lối (đá chặn một lối phụ, luôn còn đường tới cầu thang/boss), tổ dơi, vỉa lộ.
- Tầng 1: 6 vỉa than (giữ nhịp kinh tế tới C4). Túi thư nhiệm vụ ở 1-08. Boss Quản Đốc ở 3-12 sau cổng Chìa Sắt (chìa từ mini-boss tầng 2).

### 5.17 Boss theo vòng lặp: Quản Đốc Rỗng 3 pha (C3, 🧪 2026-12-12)
- Thiết kế: `redesign/BOSSES.md` (✅ ĐÃ DUYỆT). Khung chung `BossEnemy` (Quản Đốc và Lão Gạc dùng chung). Mỗi pha có một **vòng lặp** (`BossLoop`): mỗi chu kỳ mở một **cửa sổ**; làm được hay không chỉ tạo **hiệu ứng tạm** (`TimedEffects`) tới chu kỳ sau. Đổi pha ở 70 % và 35 % máu: 2 s bất tử, đẩy Maren ra, một câu thoại, phòng đổi.
- **Đòn thật có tia lóe trắng (sao 4 cánh + quầng sáng, sáng tới lúc ra đòn) + tiếng "đinh" 0,35 s trước khi ra đòn** 🧪 (`AttackGlint`); đòn giả cùng tư thế nhưng không lóe, không "đinh", khựng 0,4 s rồi ra đòn khác. Áp dụng mọi boss và mini-boss có `glint`.
- Thanh máu boss có 2 vạch pha; bên phải là đồng hồ vòng tròn của chu kỳ và nhãn vòng lặp (Lò / Ca / Đá), chuyển cam khi cửa sổ mở.
- Quản Đốc: 260 máu. Đòn: Nện Xẻng (vòng đỏ, lấy đà 0,8 s), Húc (vạch đỏ, đâm tường/đá vụn thì choáng), Quét Xích (quạt 160°, tầm 48 px, 0,7 s). Sau mỗi đòn gần nghỉ 3 s mới đánh gần tiếp.
  - **Pha 1 Lò Than** (sửa sau chơi thử C3): lò có **thanh nhiên liệu 3 nấc**. Thợ Mỏ Mang Than (3 máu, viền cam, vác bao than to trên đầu, vệt chấm mờ tới lò, không đánh) ra từ 2 cửa hầm mỗi 3 s khi nấc + thợ đang đi < 3. Thợ tới lò +1 nấc; hạ thợ trên đường thì bao rơi, không lên nấc. Đủ 3 nấc boss mới lùi về lò nạp than 2,5 s: lò nhấp nháy cam, "ĐẬP LÒ!" nhấp nháy trên lò, âm báo riêng. Xong cửa sổ (thắng hay thua) thanh về 0; đập thành công lò vỡ tung tia lửa. Lần đầu pha 1 mỗi save Maren nghĩ thành tiếng: "Hắn lấy sức từ cái lò đó…". Đập lò 3 nhát / 1 đòn phá giáp (Bổ Giáp, Búa tụ cấp 2+) / Đỡ Lửa đòn boss lúc nạp → choáng 2 s, mất giáp, nhận +50 % sát thương 6 s. Để nạp xong → Nung Đỏ 8 s: nhanh 1,3×, mỗi Nện Xẻng để lại vùng cháy 4 s.
  - **Pha 2 Thợ Ca Đêm** (chu kỳ 20 s): lò bị kéo sát tường. Gõ đe 3 lần → 4 Thợ Mỏ Rỗng ra, boss đứng ở bục quay mặt vào phòng 8 s. Hạ hết thợ hoặc đánh vào lưng 3 lần → ngơ ngác 3 s, mất giáp, lần gọi sau chỉ 2 thợ. Còn thợ → thợ nhập hàng: tới chu kỳ sau boss dùng combo nhiều hơn và Húc 2 lần liền. Thêm combo "Ca Đêm" (Quét – Quét – Nện) và đòn giả "Gọi Ca" (tư thế Nện, khựng, rồi Húc).
  - **Pha 3 Sập Trần** (chu kỳ 15 s): lò vỡ. Đập Vách (vòng đỏ lớn) → 3 bóng đá ở 3 đà trần, đá rơi sau 2,5 s; boss Húc về phía Maren. Đá trúng boss → choáng 3 s (×2 sát thương), mất giáp, rơi cục than (+20 Hơi Ấm). Trượt → 3 đá vụn chắn 10 s và boss Ném Đá tới chu kỳ sau (nhắm Maren, đón đầu nửa quãng; quạt 3 hòn lệch 16°). Thêm combo "Đào Sâu" 5 nhát và đòn giả Húc (lấy đà Húc, khựng, Nện tại chỗ). Boss Húc xuyên qua một bóng tròn thì đá rơi ngay (rung đà trần) và tính là trúng (C3.4).
- **Quái do boss/mini-boss gọi ra** (sau chơi thử C3): mọc ở chỗ trống cách Maren 80–120 px, trồi lên từ đất 0,5 s rồi săn Maren ngay, bất kể tầm nhìn.
- Hạ lần đầu: câu cuối "…ta đào… để làm gì nhỉ?", Tàn Lửa Đỡ Lửa, Mảnh Ký Ức Mỏ 3, công thức Lẩu Than Hồng (cờ, dùng ở C4), 15 + 4–5 Than Hồng, đoạn thư cũ. Mọi vật thể (lò, cửa hầm, bóng đá, vùng cháy, đá vụn, cục than) là hình vẽ tạm bằng code.

### 5.18 Mini-boss mỏ (C3.3, 🧪 2026-12-12)
- Mỗi tầng 1 mini-boss thật thay cho bản tạm (quái thường phóng to). Đều có giáp (không bị giật lùi), miễn choáng thường, Bổ Giáp chỉ phá giáp tối đa 1 s; có tia lóe trắng trước đòn thật như boss. Khi đánh nhau hiện thanh máu boss. To ×1,25. Phần thưởng giữ như C2 (chìa, kỹ năng).
- **Pha 2 ở 50 % máu** (sau chơi thử C3, 🧪 2026-12-12): gầm (chữ "GRÀAAO!" đỏ trên đầu, rung, âm gầm), **bất tử 1 s**, thanh máu boss có vạch ở 50 %. Pha 2 có đòn mới và **đòn giả** (30 %: cùng tư thế nhưng không lóe, không âm, khựng 0,4 s rồi ra đòn thật). Đòn nối (roi/húc thứ hai) lấy đà 0,45–0,6 s, vẫn có tia lóe.
- **Đốc Công Xích** (tầng 1, 56 máu): vung roi gần; Quất Xích tầm 96 px (lấy đà 0,7 s, 5,5 s một lần) kéo Maren lại rồi đá. Cứ 2 lần quất thì xích mắc vào cột (vật thể đỏ): chém đứt trong 2 s (3 nhát) → choáng 3 s, mất giáp; không kịp → Xoay Xích vòng 40 px. **Pha 2:** quất 2 lần liền (lần 2 nhắm lại), xích mắc sau mỗi cặp; **Xoay Xích** khi Maren sát người (vòng đỏ trên sàn 0,6 s, né bằng lăn hoặc chạy ra); gọi 2 Thợ Mỏ Rỗng mỗi 15 s (tối đa 2 con còn sống), mọc gần Maren.
- **Kẻ Phá Đá Rỗng** (tầng 2, 77 máu): giữ khoảng cách ném đá; Maren sát người thì **đá văng** (lấy đà 0,5 s, có tia lóe, 1 sát thương, đẩy xa). Mỗi 14 s đặt 3 thùng thuốc nổ nối dây cháy (4 s). Đánh trúng dây → tắt, boss choáng 3 s, mất giáp; dây cháy hết → 3 vụ nổ r32 (2 sát thương) để lại vùng cháy 5 s. **Pha 2:** đặt **chuỗi 5 thùng** quanh một nút, mỗi thùng một dây nhánh, và **1 dây chính màu xanh nhạt, to hơn** từ boss tới nút: lửa chạy dây chính trước (55 % thời gian) rồi tới mọi dây nhánh. Cắt dây chính khi còn cháy → tắt cả chuỗi + boss choáng; cắt dây nhánh → chỉ tắt thùng đó. Ném **quạt 3 hòn**; Maren áp sát thì **nhảy lùi** 64 px (2 s một lần).
- **Bọ Mẹ Than** (tầng 3, 98 máu): húc dài như Bọ Giáp (lấy đà 0,8 s); đâm tường → lật ngửa 1,6 s. Mỗi 8 s đẻ 4 trứng (4 máu, 2 nhát vỡ); trứng nở thành Bọ Giáp con sau 6 s. Bổ Giáp trúng lúc lật → mất 10 % máu hiện tại và vỡ hết trứng. **Pha 2:** **húc 2 lần liền** (nhắm lại Maren giữa 2 lần); trứng nở sau **4 s** (viền đỏ) thành **Bọ Con Tự Nổ**: chạy tới Maren, sát người thì phồng lên + tia lóe 0,5 s rồi nổ (r22, 1 sát thương).
- Bot đo mini-boss: `tests/bot/boss_bot.gd -- target=overseer|demolisher|brood` (mục 8 CLAUDE.md).

### 5.19 Rừng Tro cố định, mini-boss rừng, Lão Gạc Tro 3 pha (C5, 🧪 2026-12-17)
- Rừng không còn ghép ngẫu nhiên: 3 tầng vẽ tay như Mỏ (`FixedDungeon` dùng chung), sơ đồ ở `redesign/MINE_LEVEL_DESIGN.md` mục 7.1. Câu đố: đèn lồng dấu Ysolde (R1-04), dòng nhựa (R2-04), ánh trăng (R3-04). Lửa trại thay thang máy. Mục 5.8 (phòng ngẫu nhiên) không còn đúng; Sương Tro và Đèn Lồng giữ nguyên.
- Mini-boss: Sói Đầu Đàn Mắt Tro (R1-10, 70 máu, cho Chìa Vỏ Tro), Gốc Rễ Cổ Thụ (R2-10, 100, cho Chìa Gạc mở cửa boss), Mẹ Đốm Tro (R3-06, 84, cho Mảnh Ký Ức Rừng 2). Mỗi con có vòng lặp tự dạy bằng hình, pha 2 ở 50 %, đòn giả không lóe; chi tiết `redesign/BOSSES.md` mục 4.2.
- Lão Gạc Tro (R3-12, 290 máu) thay mục 5.11: 3 pha Đèn Lồng / Cây Khô / Vòng Lửa (`redesign/BOSSES.md` mục 3). Vòng lửa trúng Maren làm **Hơi Ấm đóng băng 5 s** (`GameState.freeze_warmth`, thanh hiện xanh, không nạp).
- Đồ cốt truyện rừng: 3 Mảnh Ký Ức, Biên bản đốt rừng, Đèn lồng vỡ khắc chữ Y, Lời thề người giữ rừng (Sổ Ký Ức 17 trang).

### 5.20 Tàn Tích Vael (C6, 🧪 2026-12-24)
- **Mở khu:** hạ Lão Gạc Tro + Ngọn Lửa cấp 7, chỉ bản đầy đủ. Ba tầng vẽ tay (`FixedDungeon`): Đường Rước Lửa, Sảnh Hội, Đền Không Tắt; bản đồ và cách kể ở `redesign/RUINS_DESIGN.md`. Đèn Rước thay lửa trại.
- **Câu đố ghi nhớ:** Tượng Hướng Lửa, Sổ Tên, Gương Lửa, Bài Đếm. Công tắc Gợi ý thêm số thứ tự.
- **Quái:** Dân Rỗng (rước lễ, chỉ đánh khi bị chạm), Lính Gác Khiên (chắn trước; vòng sau, nhử húc hoặc Bổ Giáp), Đèn Trôi, Thư Ký Tro (Dấu Tro làm quên 1 ô kỹ năng 3 s, có báo trước), Tượng Canh (chỉ đi khi Maren không nhìn).
- **Mini-boss:** Đội Trưởng Cấm Vệ (T1-12, 90 máu: nhử húc vào tường, khiên kẹt), Kẻ Chép Tên (T2-12, 110: đánh cuốn sổ lúc đọc; pha 2 bản sao không có bóng), Người Rước Đuốc (T3-06, 130: xô đổ cột đuốc vừa cắm). Pha 2 ở 50 %.
- **Boss Chủ Lễ Rỗng** (T3-11, 340 máu, 3 pha ở 70 % / 35 %): Bốn Lò (thắp / giữ lò), Tro Nuốt Tên (đứng trong vùng lửa khi tro thổi), Gọi Lại Tên (đánh các cột đúng thứ tự vừa đọc).
- **Phần thưởng nối về khu cũ:** Ấn Hội mở 3 cửa (Mỏ 3-V, Rừng R2-V, R3-V); 4 lần **Thức Tỉnh** kỹ năng ở Bàn Thờ Lửa mở 3-C, R1-G, R2-W và 2 bia chữ cổ; **Tôi lửa** vũ khí (200 vàng + 15 Than Hồng, chỉ đổi hình); lửa cấp 8 (cần Than Gốc Vỡ, +1 máu); vết nứt ở quán dẫn tới màn "Tầng Hầm chưa mở".
- Nguyên liệu, món và khách Tàn Tích để lô sau.

### 5.21 Chiến đấu v2 và khu Mỏ v2 (Lô D1, 🧪 2026-12-25)

Thiết kế và số: `redesign/COMBAT_V2.md`. Từng phòng: `redesign/MINE_ROOMS.md`. Mục này thắng các mục 5.14, 5.16–5.18 ở chỗ khác nhau.

- **Maren:** đánh có bước tới, né hủy mọi đoạn; giữ Shift để đỡ (tốn Thế), bấm đúng lúc là phản đòn; 2 vũ khí đổi bằng con lăn; hộp cơm 2 món, phím 1; 3 ô kỹ năng Q / F / R.
- **Nứt và Thắp Lại:** ép quái Rỗng nứt vỡ rồi bấm E để thắp lại. Người được giải thoát, thưởng nhiều hơn giết. Năm thợ trong Sổ Ca chỉ thắp lại mới cứu được, lên quán làm khách và hiện trên Tường Tên.
- **Kỹ năng:** 16 Tàn Lửa, mỗi cái 2 nhánh loại trừ nhau chọn ở Bàn Thờ Lửa; 7 kết hợp ghi vào Sổ khi phát hiện.
- **Mỏ:** 44 phòng, mỗi phòng một màn hình; cửa sập khi có quái; phòng đã dọn trong ngày đi tự do; bản đồ nhỏ; bẫy dùng được cho cả hai bên.
- **Nguồn kỹ năng ở quán:** lửa cấp 2 Nổ Than, cấp 5 Cầu Than, cấp 6 Hơi Ấm Lan; Thợ Mỏ Già mốc 2 Vết Than; nhiệm vụ Đường Tro Đuốc Gốc.

### 5.22 Sửa lõi và Rừng Tro 4 tầng (Lô D2, 🧪 2026-12-25)

Thiết kế và số: `redesign/COMBAT_V2.md` mục 8, `redesign/ECONOMY_V2.md`. Từng phòng rừng: `redesign/FOREST_ROOMS.md`. Mục này thắng 5.7–5.11, 5.19 và 5.21 ở chỗ khác nhau.

- **Boss:** Nứt vỡ chỉ là khoảng hở 2 s (+20 %), không có E, kết thúc bằng Bung Tro. Boss người hết máu thì quỳ, E thắp lại một lần. Thú, bọ, rễ có cảnh gục riêng.
- **Vũ khí:** chuột phải giữa combo là đòn kết theo số nhát (12 đòn). Bốn đòn đặc biệt làm lại. Rèn cấp 3 chọn 1 trong 2 nhánh, đổi lại 40 vàng.
- **Rừng Tro:** 4 tầng × 15 phòng, mỗi phòng một màn hình: Bìa Rừng Cháy, Đường Tro, Đầm Nhựa, Lõi Rừng. Rễ khép cửa khi đánh; ai còn trong phòng khép thì hiện bóng mờ qua Sương Tro.
- **Mini-boss rừng:** Sói Đầu Đàn (R1-10), Kẻ Tắt Đèn (R2-10, mới, người), Gốc Rễ Cổ Thụ (R3-10, bên trong là Linnet), Mẹ Đốm Tro (R4-06, đánh bại hoặc dẫn 6 đốm con về đèn).
- **Quái mới:** Người Đốt Rừng Rỗng: phun lửa, ném bình dầu, đốt vệt dầu dưới chân. Đốm Tro bị đèn cháy gọi thì thôi đánh và ngủ trong đèn, để lại chút Hơi Ấm.
- **Lão Gạc Tro** (R4-12): khựng lại trước đèn cháy đủ lâu; không còn choáng khi húc cây. Hết máu thì cúi đầu trước đèn, không giải thích.
- **Người giữ rừng:** Runa (R1-11), Osk (R2-05), Linnet (R3-10); thắp lại thì về quán và lên Tường Tên.
- **Kinh tế:** than bớt vỉa, giá lửa và rèn tăng dần, cấp cao cần nguyên liệu khu mới; khách no đủ bàn trả thêm, mini-boss rơi vàng lần đầu.
- **Quán:** sảnh vẽ thành một tranh chia góc: quầy rượu, Tường Tên, bếp, lò sưởi, xưởng rèn; thêm 3 bàn.

### 5.23 Sửa trước khi chơi thử (Lô D2.1, 🧪 2026-12-25)

- **Sương Tro** không giấu quái nữa: quái, đòn báo, lối đi đọc được khi chưa thắp đèn. Đèn làm sáng cả phòng.
- **Cảnh kết trận:** chữ E, thanh máu, thông báo và đồ rơi nhường chỗ cho trùm; đồ hiện sau, nằm cạnh.
- **Súp Loãng:** kho không nấu nổi món nào thì sáng đó có 1 phần miễn phí (+1 máu tối đa, không bán được).
- **Chất của vũ khí:** Búa rung sàn quanh con trúng đòn; Dao một con một nhát, kém với giáp và khi bị vây; Cuốc nứt giáp nhanh; Rìu bổ sâu vào quái bằng gỗ, mạnh hơn khi bị vây.
- **Rừng tự nuôi:** thêm thân cây đổ (bên trong còn 1–2 than đỏ) và nấm gốc cây; Gốc Rễ Tro rơi gỗ, Người Đốt Rừng Rỗng rơi than; Bánh Quả Mọng Đêm cần 4 quả mọng, không cần nấm, và cho +2 máu tối đa. Mỏ vẫn cần cho Cánh Dơi, rêu và khi kho cạn.

### 5.24 Tàn Tích Vael 5 tầng và quán đông người (Lô D3, 🧪 2026-12-25)

Từng phòng: `redesign/RUINS_ROOMS.md`. Mục này thắng 5.20 ở chỗ khác nhau.

- **5 tầng, 78 phòng**, khuôn một màn hình như Mỏ và Rừng. Bốn câu đố ghi nhớ, mọi chìa và phần thưởng cũ còn nguyên. Lối về quán ở tầng 1 là cổng thành, các tầng dưới là đèn rước.
- **Quái:** mỗi loại ít nhất 4 chiêu. Thắp lại một người trong đoàn rước thì cả hàng ngoái nhìn. Phu Canh Rỗng rung chuông gọi người (cắt được); Trang Sống là giấy, cháy lan cả bầy.
- **Mini-boss:** Đội Trưởng Cấm Vệ (V1-12, khiên mở bằng phản đòn), Vợ Chồng Thợ Bánh (V2-12), Kẻ Chép Tên (V3-14, chép vũ khí và kỹ năng), Thủ Thư Mù (V4-12, chỉ nghe), Người Rước Đuốc (V5-06, không bắt buộc, trao đuốc).
- **Chủ Lễ Rỗng** (V5-13): 3 pha. Sáu người giữ lửa quanh lễ đài tỉnh dậy từng cặp; thắp lại ai thì ông chậm đi và một phần vòng lửa tắt.
- **Người cứu được:** Edda (V1-04), Joss, Pell, Anselm. Tường Tên có 12 người và chỗ cho những trang tên thả từ Kẻ Chép Tên và Thủ Thư Mù.
- **Món:** Bánh Đèn Lồng (+2 máu tối đa, nhanh hơn 10 %), Rượu Mật Đêm (+1 máu tối đa, né hồi nhanh, tự hồi), Súp Tên (+2 máu tối đa, nứt nhanh hơn 25 %).
- **Khách:** Maeve và Dorrin, Halden; chỉ tới sau khi được thắp lại, mỗi người 3 đoạn thoại thân thiết.
- **Người trong quán nói chuyện với nhau** (`TavernFolk`, 21 đoạn): người của 3 khu gặp nhau, mỗi đoạn vài câu, không chặn người chơi.
- **Cửa hầm:** vết nứt thức dậy sau Chủ Lễ, thành hình cánh cửa sau khi thấy vách ấm. Chưa mở; thiết kế ở `redesign/CELLAR_DESIGN.md`.

### 5.25 Tầng Hầm, Hơi Thở và cái kết (Lô D4, 🧪 2026-12-26)

Từng phòng: `redesign/CELLAR_ROOMS.md`. Lý do và lời thoại: `redesign/CELLAR_DESIGN.md`. Sự thật và bảng manh mối "Y.": `STORY_BIBLE.md` mục 6.

- **Mở cửa hầm:** đã chạm vách ấm ở V5-14 và lửa cấp 8. Không có trong bản demo.
- **Tầng 1, nhà mình (8 phòng):** đồ quen, vạch đo chiều cao, bản tro của bốn khách quen. Bản tro không đánh trước và không giữ cửa; đưa đúng món họ thích hoặc làm Nứt rồi Thắp Lại đều được. Mỗi người kể một ngọn đèn, ghép lại là thứ tự thắp bốn đèn.
- **Tầng 2, Đường Than Gốc (8 phòng):** ba khu cũ lộ qua kẽ nứt, tối dần tới H2-06, sáng lại ở bàn ăn cho hai người (H2-07).
- **Đốm Xám** uống ánh sáng: dụ nó lao vào chậu lửa nguội thì lửa cháy lại.
- **Hồi Âm:** cứ 3 người đã cứu thì được nghe quán vọng xuống một lần mỗi tầng (đầy máu và Hơi Ấm). Không cứu ai vẫn đi hết được.
- **Hơi Thở (H2-08):** pha 1 mượn chiêu của Quản Đốc, Lão Gạc, Chủ Lễ bằng đúng hình báo cũ; hình ở ngực cho biết nó đang nhớ ai. Pha 2 ăn tên kỹ năng, vũ khí, món; đứng vào vòng gọi thì tên về, nó mất máu, Maren hồi máu. Pha 3 không đánh: chia lửa thành từng mẩu, mỗi mẩu bay về một nơi đã đi qua. Gục thì tỉnh ở bàn ăn, thoại không lặp lại.
- **Kết:** 6 cảnh (gặp, ăn súp, lên cầu thang, những sáng sau đó, sáng cuối, danh sách người làm game). Giữ E để qua một cảnh, chạm E để lật trang; cảnh nào cũng được lưu.
- **Sau kết:** chơi tiếp được, tro thưa, trời có màu, Ysolde ngồi cạnh lửa.
- **Gục 3 lần liên tiếp ở một phòng** (toàn game, `RoadAdvice`): sáng sau có người trong quán kể lại chuyện của họ ở phòng đó và cho mượn một dây bảo hộ cho chuyến kế: ở đúng phòng đó, lần gục đầu tiên dây giữ Maren lại với 4 máu.
- **Bếp còn ấm** (`WarmSpot`): đứng 1 giây hồi 2 máu, mỗi pha một lần, chỉ ở vài trận dài.

### 5.26 Nhạc, độ khó, buổi tối và các chỗ sửa (Lô D5) 🧪

- **Độ khó** chọn lúc Chơi mới, đổi bất cứ lúc nào trong menu tạm dừng. Kể Chuyện: sát thương nhận ×0,5, báo đòn ×1,3, hồi phục ×1,5. Bình Thường: mức vốn có. Khắc Nghiệt: ×1,2, ×0,92, ×0,9. Phần lẻ cộng dồn sang đòn sau. Không khóa nội dung hay kết.
- **Buổi tối trong quán** bắt đầu khi khách của ngày đã về hết, kéo tới lúc sang ngày: kính tối, đèn sáng hơn, nhạc buổi tối.
- **Nhạc:** chủ đề "bếp lửa" có mặt từng mảnh ở mọi nơi; câu thứ tư và bản đầy đủ chỉ vang lên một lần, lúc lên cầu thang ở đoạn kết.
- **Sói Đầu Đàn:** đường chạy săn báo 0,95 s, cách nhau 1,35 s, bầy đứng yên khi nó chạy; chuỗi cuối 4 đòn rồi nó đứng thở 2,1 s. **Mẹ Đốm Tro:** 265 máu, bốn tia tách rời báo 1,05 s, từng tia một; Maren trúng đòn thì bà và các con dừng một nhịp; chỗ ấm cháy lại mỗi pha.
- **Quản Đốc:** nếu cả hai vũ khí đang mang chưa rèn lần nào, trước cửa Maren nghĩ rằng nên ghé Lò Rèn trước.
- **Lửa cấp 8:** 520 vàng, 32 than, 14 gỗ. Bốn xà gỗ cháy dở ở Tàn Tích cho gỗ. Cánh Dơi rơi 35 %. Đêm Lửa Lớn hỏi lại khi đốt sẽ thiếu gỗ cho cấp lửa kế.
- **Hơi Thở pha 3:** thanh máu nhường chỗ cho hàng bếp nhỏ; vòng sáng dưới chân chỉ chỗ đứng, chữ chỉ nút bấm.

### 5.27 Thành tựu, dễ chơi, menu mới (Lô D6) 🧪

- **Menu chính:** quán nhìn từ ngoài đường trong đêm tro; cửa sổ sáng, khói, người đi qua cửa sổ. Xong truyện thì có thêm bảy bếp lửa xa (bản demo không bao giờ có).
- **Thành tựu:** 25 cái, 12 cái có trong demo, 2 cái ẩn; bảng xem ở menu chính và menu tạm dừng. Không cái nào phải cày.
- **Quầng sáng: Bật / Tắt (nhẹ máy):** tắt lớp glow cho card đồ họa yếu, cảnh báo đòn không đổi.
- **Báo đòn: Rõ hơn:** hình vạch, lưới, viền và dấu "!" bên cạnh màu.
- **Gục 3 lần ở một phòng:** sau lời kể và dây bảo hộ, một lần duy nhất có dòng nhắc rằng độ khó đổi được trong menu tạm dừng.
- **Màn hết demo:** nút sao chép tóm tắt ván chơi (giờ, số lần gục theo phòng, độ khó, thiết bị). Không gửi gì qua mạng.
- **Trận đấu sửa nhịp:** Chủ Lễ Rỗng, Gốc Rễ Cổ Thụ (xem DECISION_LOG D6.A2, D6.A3).

### 5.28 Quán có sức sống (Lô D7) 🧪

Chỉ là hình và tiếng: tiền, món gọi, giờ giấc, ai tới hôm nào đều như cũ, và Maren phục vụ được khách ngay cả khi họ còn đang đi vào.
- **Buổi sáng:** khách vào từng người qua cửa trước, đi vòng quanh bàn ghế và quanh nhau, tới chỗ của mình, kéo ghế ngồi. Người đang đi gặp nhau thì đứng chờ hoặc đi vòng; ở cửa, ai gần hơn đi trước.
- **Bữa ăn:** đúng món đã gọi hiện trên bàn, món nóng có khói. Khách ăn, chuyện trò với bàn bên, bát cạn, đứng dậy đi ra cửa. Bát không được Pip dọn, không có Pip thì tự mất sau 9 giây.
- **Bếp:** nồi sôi 5 giây sau mỗi mẻ, liu riu suốt ngày nếu có Brenna, có lửa, bọt, khói và tiếng nồi.
- **Người phụ việc:** Brenna khuấy, nếm, chuẩn bị; Pip bưng món, đặt xuống, rảnh thì lau bàn (có khách gọi là bỏ khăn đi ngay); Odo vác hàng.
- **Người đã cứu:** mỗi người một thói quen riêng (12 người, 5–12 giây một lần), nói chuyện thì khua tay.
- **Quán theo cấp lửa:** cấp 1 có mạng nhện, cửa sổ đóng ván, xô hứng dột; mỗi cấp từ 2 tới 8 đều bớt một thứ cũ và thêm vài thứ mới (hoa, khăn trải bàn, rèm, thảm dài, đèn chùm, dây đèn, vòng lá, tranh dệt, ngọn lửa vàng). Không thứ nào cản đường.

## 6. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-12 | 0.31 | C3.1–C3.2: mục 5.17 boss theo vòng lặp, Quản Đốc 3 pha |
| 2026-12-12 | 0.32 | C3.3: mục 5.18 ba mini-boss mỏ thật |
| 2026-12-12 | 0.33 | C3.4: Quét Xích 0,7 s / 48 px, combo chậm hơn, Húc qua bóng đá làm đá rơi ngay |
| 2026-12-12 | 0.34 | Tia lóe đòn thật 0,15 → 0,35 s, to và sáng hơn (chủ dự án) |
| 2026-12-12 | 0.30 | C2: mục 5.16 Mỏ cố định 3 tầng |
| 2026-12-12 | 0.29 | Sau chơi thử C1: Hơi Ấm Lan thành vòng sưởi, Đuốc Gốc ném được, Bổ Giáp lấy đà 0,2 s + hit-stop 0,08 s |
| 2026-12-12 | 0.28 | Phòng thử nghiệm sang phím `; bộ nhớ bấm đòn đặc biệt 0,2 s |
| 2026-12-11 | 0.27 | C1.6: ô đặc biệt trên HUD, gợi ý C1, mục 5.15 phòng thử nghiệm |
| 2026-12-11 | 0.26 | C1.5: 6 kỹ năng còn lại, 6 loại chướng ngại |
| 2026-12-11 | 0.25 | C1.4: mục 5.14 Hơi Ấm, 3 ô kỹ năng, Bàn Thờ Lửa, 4 kỹ năng đầu |
| 2026-12-11 | 0.24 | C1.3: Ném Dao, Nện Đất, Xoay Rìu |
| 2026-12-11 | 0.23 | C1.2: combo theo bước, tụ lực 3 cấp chỉ của Búa, Bổ Giáp, mất giáp/choáng, đánh lén |
| 2026-12-11 | 0.22 | Cuối lô Rừng Tro: mục 5.13 Đêm Lửa Lớn |
| 2026-12-11 | 0.21 | Lô Rừng Tro: mục 5.9–5.12 (quái, tài nguyên, boss rừng, phòng trọ, Thợ Săn, Đường Tro) |
| 2026-12-06 | 0.20 | B3: chỉnh Quản Đốc Rỗng theo bot, sửa 6 lỗi bot tìm ra |
| 2026-12-06 | 0.19 | B0: phục vụ nhanh |
| 2026-12-04 | 0.18 | S5: giờ chơi, màn hết bản demo |
| 2026-12-04 | 0.17 | S4: cảnh mở đầu, gợi ý lần đầu |
| 2026-12-04 | 0.16 | S3: nhiệm vụ đầu tiên, sổ nhiệm vụ |
| 2026-12-04 | 0.15 | S2: thân thiết với khách |
| 2026-12-04 | 0.14 | S1: hệ thống hội thoại, khách nói chuyện khi bấm E |
| 2026-12-04 | 0.13 | S0: Lò Rèn (nâng cấp vũ khí, chí mạng), bỏ đổi vàng lấy than |
| 2026-12-04 | 0.12 | L5: Rêu Phát Sáng, 5 công thức + bảng chọn món, buff theo món, 3 loại khách theo cấp lửa |
| 2026-12-04 | 0.11 | L4: phòng boss, Quản Đốc Rỗng |
| 2026-12-04 | 0.10 | L3: đòn tụ lực, Dao Phay Bếp, Búa Thợ Rèn, giá vũ khí |
| 2026-12-04 | 0.9 | L2: Dơi Tro, Kẻ Ném Đá Rỗng, Bọ Giáp Than; tổ hợp quái theo phòng |
| 2026-12-04 | 0.8 | L1: mỏ ghép ngẫu nhiên từ phòng mẫu theo seed, tầm nhìn và tìm đường của quái |
| 2026-12-04 | 0.7 | L0: 3 vỉa, 5 nấm, cấp 5 cần 25 than, đổi vàng lấy than |
| 2026-11-28 | 0.6 | VS-E1: Ngọn Lửa Gốc 5 cấp, Than Hồng, khách thứ hai, giá Súp 30 |
| 2026-11-27 | 0.1 | Bản khởi tạo |
| 2026-11-27 | 0.5 | Chốt: né trong MVP, đòn theo hướng chuột, chết thì tỉnh dậy ở quán máu đầy, sang ngày khi về từ dungeon |
| 2026-11-27 | 0.4 | Thông số di chuyển khởi đầu của mốc 1.2 |
| 2026-11-27 | 0.3 | Luật chết chi tiết; tương tác theo layer 6 `interactable` dò player |
| 2026-11-27 | 0.2 | Luật chết đã chốt và hệ quả cho inventory; vai trò Ngọn Lửa Gốc; action `dodge`; thêm mục 5.5 Localization |
| 2026-12-17 | — | Mục 5.19: Rừng Tro cố định, mini-boss rừng, Lão Gạc Tro 3 pha (C5) |
| 2026-12-18 | — | Mục 4.5: Lô Nhân Viên (Bảng Tuyển Người, 3 vai, lương mỗi sáng, nghỉ khi không được trả) |
| 2026-12-24 | — | Mục 5.20: Tàn Tích (C6) |
| 2026-12-25 | — | Mục 5.21 chiến đấu v2 và khu Mỏ v2 (Lô D1); thống nhất tên mini-boss |
| 2026-12-25 | — | Mục 5.23: Lô D2.1 |
| 2026-12-25 | — | Mục 5.24: Tàn Tích 5 tầng, quán đông người (Lô D3) |
| 2026-12-26 | — | Mục 5.25: Tầng Hầm, Hơi Thở, cái kết, luật gục 3 lần (Lô D4) |
| 2026-12-26 | — | Mục 5.26: nhạc, độ khó, buổi tối, các trận sửa (Lô D5) |
| 2026-12-27 | — | Mục 5.27: thành tựu, báo đòn rõ hơn, menu mới, tóm tắt ván (Lô D6) |
| 2026-12-31 | — | Mục 5.28: quán có sức sống (Lô D7) |
