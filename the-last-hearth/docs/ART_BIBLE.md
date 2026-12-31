# NAMES IN THE ASH — Art Bible

> Phiên bản: 0.4 · Cập nhật: 2026-12-10
> Trạng thái: **ĐỀ XUẤT · 🧪 CẦN THỬ NGHIỆM**. Palette, tile 16×16 px và kích thước sprite cần được kiểm chứng bằng mockup trước khi khóa. Chủ dự án đã xác nhận (2026-11-27): đây **chưa** phải quyết định cuối cùng.

---

## 1. Tầm nhìn thị giác

**"Ấm bên trong, lạnh bên ngoài."**

Toàn bộ ngôn ngữ thị giác xoay quanh sự tương phản giữa **ánh lửa** (cam, hổ phách, vàng, đỏ gạch) và **Tro Lặng** (xám tro, xanh lạnh, tím nhạt, gần như mất màu). Người chơi phải *cảm thấy* được an toàn khi bước vào quán, và *cảm thấy* được sự ngột ngạt khi xuống mỏ.

Từ khóa: tro bụi · ánh nến · gỗ cũ · đá ẩm · im lặng · hơi ấm.

Tránh: màu neon bão hòa, gore quá mức, phong cách chibi dễ thương, gradient mượt kiểu vector.

## 2. Thông số kỹ thuật

| Thông số | Giá trị | Ghi chú |
|---|---|---|
| Độ phân giải nội bộ | 640 × 360 | Đã thiết lập trong `project.godot` |
| Kích thước tile | **16 × 16 px** | Hiển thị 40 × 22,5 tile trên màn hình |
| Nhân vật người | khung **16 × 24 px** (vẽ trong canvas 32 × 32) | Canvas rộng hơn để chứa vũ khí và hiệu ứng |
| Quái thường | 16 × 16 đến 32 × 32 px | |
| Boss | 48 × 48 đến 96 × 96 px | |
| Icon vật phẩm | 16 × 16 px | Có viền tối 1 px để đọc được trên mọi nền |
| Pixel density | **1 pixel nghệ thuật = 1 pixel game.** Không phóng to sprite trong scene | Mọi asset phải vẽ đúng kích thước |
| Texture filter | Nearest | Đã đặt mặc định |
| Góc nhìn | Top-down 3/4 | Thấy mặt trước và đỉnh đầu nhân vật; tường thấy mặt trước |

**Quy tắc vàng:** Không bao giờ scale sprite bằng số lẻ (1.5×, 0.8×). Nếu cần to hơn thì vẽ lại.

## 3. Palette (ĐỀ XUẤT ❓)

Palette giới hạn **32 màu**, chia thành 4 nhóm. File palette chính thức sẽ lưu ở `assets/palette/the_last_hearth.gpl` khi được duyệt.

### 3.1 Hearth — ánh lửa (dùng trong quán, lửa, vật phẩm quý)

| Vai trò | Hex |
|---|---|
| Lửa sáng nhất | `#FFE9A8` |
| Vàng lửa | `#F7B54A` |
| Cam ấm | `#E07B2E` |
| Đỏ than | `#A9432A` |
| Nâu gỗ sáng | `#8A5A3B` |
| Nâu gỗ tối | `#5A3626` |
| Bóng ấm | `#33201A` |

### 3.2 Hush — tro lạnh (dùng trong dungeon, vùng bị nguyền)

| Vai trò | Hex |
|---|---|
| Tro sáng | `#C9C6C0` |
| Tro | `#8E8C8A` |
| Xám xanh | `#5F6670` |
| Đá lạnh | `#3E4452` |
| Tím bóng | `#2E2838` |
| Đen tro | `#16141C` |

### 3.3 Accent — điểm nhấn gameplay

| Vai trò | Hex |
|---|---|
| Máu / nguy hiểm | `#C23B3B` |
| Hồi máu / sự sống | `#6FA35A` |
| Ma thuật Tro Lặng | `#8FB8D9` |
| Tương tác được (viền highlight) | `#FFF4D6` |

### 3.4 Quy tắc dùng màu

- Màu đen tuyệt đối `#000000` **không dùng** cho bóng. Bóng dùng `#16141C` hoặc `#33201A`.
- Mỗi sprite dùng tối đa khoảng 8 đến 12 màu.
- Thứ quan trọng với gameplay (kẻ địch, vật phẩm, đòn đánh) phải có độ tương phản sáng/tối rõ rệt so với nền. Kiểm tra bằng cách chuyển ảnh sang grayscale.

## 4. Ánh sáng

- **Quán:** `CanvasModulate` hơi ấm và tối nhẹ; mỗi nguồn lửa (lò sưởi, nến, đèn) có `PointLight2D` màu cam với texture gradient tròn mềm. Ngọn Lửa Gốc là nguồn sáng lớn nhất, có nhấp nháy nhẹ.
- **Dungeon:** `CanvasModulate` tối và lạnh (xám xanh). Player mang nguồn sáng nhỏ bán kính hạn chế. Tầm nhìn là một phần của độ khó.
- Renderer GL Compatibility hỗ trợ đầy đủ ánh sáng 2D cơ bản. Shadow 2D (`LightOccluder2D`) dùng có chọn lọc vì tốn hiệu năng.
- Không vẽ bóng đổ động cứng vào sprite. Chỉ vẽ ambient occlusion nhẹ ở chân nhân vật.

## 5. Animation

| Hành động | Số frame đề xuất | FPS |
|---|---|---|
| Idle | 4 | 6 |
| Đi bộ | 6 | 10 |
| Tấn công | 4 đến 6 | 12 đến 15 |
| Bị đánh | 2 | 12 |
| Chết | 6 đến 8 | 10 |

- 4 hướng (lên, xuống, trái, phải). Trái là phải lật ngang, trừ khi thiết kế bất đối xứng.
- Tấn công cần frame "anticipation" (lấy đà) rõ ràng để người chơi đọc được đòn của quái.
- Hit feedback: nháy trắng 1 đến 2 frame bằng shader, hitstop ngắn (0,05 đến 0,08 giây).
- **Rung màn hình là TÙY CHỌN, chỉ cho đòn thật nặng.** Cài đặt "Rung màn hình: Tắt / Nhẹ / Mạnh", mặc định **Nhẹ** (✅ chủ dự án chốt 2026-12-23, thay quyết định "không rung" ngày 2026-12-10). Chỉ rung khi: búa tụ cấp 3, Nện Đất, boss nện/húc trúng, boss chuyển pha, nổ thùng. Đòn thường không bao giờ rung. Rung chỉ dời `Camera2D.offset` theo số nguyên pixel (Nhẹ tối đa 2 px, Mạnh 4 px, 0,26 s 🧪), không đụng nhân vật, hitbox hay thời gian đòn. Phản hồi chính vẫn là hit-stop, chớp sáng, âm thanh.

## 6. UI

- Font pixel bitmap, hỗ trợ đầy đủ **tiếng Việt có dấu** (bắt buộc kiểm tra trước khi chọn font).
- Khung UI phong cách gỗ và sắt rèn, tông Hearth.
- Kích thước chữ tối thiểu 8 px cao ở độ phân giải nội bộ.
- Không đặt chữ lên nền có độ tương phản thấp.

## 7. Môi trường

- **Quán trọ:** gỗ, đá ấm, vải, đồ gốm. Nhiều chi tiết nhỏ (cốc, bánh mì, rèm) tạo cảm giác có người sống.
- **Dungeon (mỏ bị nguyền):** đá ẩm, giàn gỗ mục, đường ray gỉ, tro phủ trên mặt đất, tinh thể Tro Lặng phát sáng xanh nhạt.
- Tileset theo chuẩn autotile/terrain của Godot 4 (`TileSet` terrain sets) để vẽ map nhanh.

## 8. Quy trình duyệt asset

1. Phác thảo (sketch) → gửi duyệt hình khối và độ đọc.
2. Bản màu theo palette → kiểm tra grayscale và kiểm tra trong game ở kích thước 1×.
3. Animation → kiểm tra trong game với tốc độ thật.
4. Đạt mới được đổi trạng thái thành *final* (xem ASSET_GUIDELINES.md).

**Asset tạm (placeholder)** phải đặt tên có hậu tố `_placeholder` và không bao giờ được xem là hoàn thiện.

## 9. Tài liệu tham khảo cảm hứng

Chỉ tham khảo không khí và kỹ thuật, không sao chép thiết kế:
- Không khí ánh lửa trong bóng tối của các tranh sơn dầu tenebrism.
- Pixel art top-down chi tiết cao của dòng game indie hiện đại.

(Bảng moodboard cụ thể sẽ được bổ sung khi có art director.)

## 10. Chuẩn cho Vertical Slice (VS-B) — DUYỆT TẠM, chốt sau mockup

> **Chủ dự án duyệt tạm 2026-12-10, chốt sau mockup:** palette 32 màu (10.2), tile 16×16 (10.3), boss 64×64 (10.4). Phần còn lại của mục này vẫn là đề xuất 🧪 tới khi xem mockup.
>
> Viết 2026-12-09 bằng skill `art-bible` (bổ sung, không thay các mục 1–9). Các con số dưới đây là **đề xuất để làm mockup 1 màn hình**; chỉ chủ dự án gắn ✅ sau khi xem mockup. Nơi mục này cụ thể hơn mục 2–5 thì làm theo mục này.

### 10.1 Ba nguyên tắc (mọi quyết định art đều thử bằng 3 câu này)

1. **Lửa là chỗ an toàn.** Màu ấm (nhóm Hearth) chỉ xuất hiện ở nơi có lửa, hơi người hoặc phần thưởng. *Phép thử:* một vật màu cam trong mỏ thì phải là nguồn sáng, Than Hồng, hoặc thứ người chơi muốn lấy. Không có quái màu cam (trừ vết nứt than hồng của Bọ Giáp Than, vì nó là "than đang cháy" và là tín hiệu nguy hiểm khi lấy đà).
2. **Đọc được ở 1×.** Ở 640×360, nhân vật chỉ cao 24 px. *Phép thử:* chuyển ảnh chụp màn hình sang grayscale, thu về 1×: vẫn phân biệt được Maren, quái, đồ nhặt và nền. Nếu không, tăng tương phản sáng/tối của vật, không thêm chi tiết.
3. **Ít mà chắc.** Mỗi sprite tối đa 12 màu, không gradient mượt, không dither dày (dither chỉ dùng thưa, 2 màu, cho đá và tro). *Phép thử:* khi phân vân thêm chi tiết hay bớt, bớt.

### 10.2 Palette 32 màu (duyệt tạm, chốt sau mockup)

File sẽ lưu ở `assets/palette/the_last_hearth.gpl` khi duyệt (chưa tạo). Giữ toàn bộ 17 màu của mục 3, thêm 15 màu. Nhóm 4 (Accent) là màu có nghĩa gameplay, không dùng để trang trí.

| # | Nhóm | Vai trò | Hex |
|---|---|---|---|
| 1 | Hearth | Lửa sáng nhất, lõi ngọn lửa | `#FFE9A8` |
| 2 | Hearth | Vàng lửa | `#F7B54A` |
| 3 | Hearth | Cam ấm | `#E07B2E` |
| 4 | Hearth | Đỏ than | `#A9432A` |
| 5 | Hearth | Gỗ sáng / mặt bàn | `#C98E5A` |
| 6 | Hearth | Nâu gỗ sáng | `#8A5A3B` |
| 7 | Hearth | Gạch, đá ấm của quán | `#6E4A3A` |
| 8 | Hearth | Nâu gỗ tối | `#5A3626` |
| 9 | Hearth | Bóng ấm | `#33201A` |
| 10 | Hush | Tro trắng (highlight trên đá lạnh) | `#E3E1DA` |
| 11 | Hush | Tro sáng | `#C9C6C0` |
| 12 | Hush | Đá sáng lạnh | `#9AA3AD` |
| 13 | Hush | Tro | `#8E8C8A` |
| 14 | Hush | Xám xanh | `#5F6670` |
| 15 | Hush | Rêu đá lạnh | `#4A5A5E` |
| 16 | Hush | Đá lạnh | `#3E4452` |
| 17 | Hush | Xanh đêm | `#24303A` |
| 18 | Hush | Tím bóng | `#2E2838` |
| 19 | Hush | Đen tro (bóng sâu nhất, viền) | `#16141C` |
| 20 | Người | Da sáng | `#E8B796` |
| 21 | Người | Da tối | `#B07A5A` |
| 22 | Người | Vải đỏ rượu (khăn Maren) | `#7A2E35` |
| 23 | Người | Vải xanh rêu | `#4E5B3A` |
| 24 | Người | Vải lam | `#3B4E6B` |
| 25 | Người | Kim loại sáng (lưỡi vũ khí) | `#B9C2C9` |
| 26 | Accent | Máu / nguy hiểm / vòng đập đất | `#C23B3B` |
| 27 | Accent | Hồi máu / sự sống | `#6FA35A` |
| 28 | Accent | Rêu Phát Sáng | `#9FD67A` |
| 29 | Accent | Ma thuật Tro Lặng | `#8FB8D9` |
| 30 | Accent | Tro Lặng sáng (mắt Kẻ Rỗng, tinh thể) | `#CFE6F2` |
| 31 | Accent | Vàng (tiền, chí mạng) | `#FFD35C` |
| 32 | Accent | Tương tác được (viền highlight) | `#FFF4D6` |

**Quán ấm** (màu được dùng): nhóm Hearth + nhóm Người + Accent; Hush chỉ cho cửa sổ, kim loại lạnh và góc xa (≤ 20% diện tích màn hình). `CanvasModulate` quán: `#E8D2B8` 🧪.
**Mỏ lạnh** (màu được dùng): nhóm Hush + nhóm Người + Accent; Hearth chỉ cho nguồn sáng (thang, lò lửa phòng boss, Than Hồng, vỉa than) và Maren. `CanvasModulate` mỏ: `#7F8A9C` 🧪.
**Quái:** thân bằng Hush, mắt/vết nứt bằng #30 (Tro Lặng sáng); khi lấy đà thì chớp sáng (code đang làm, giữ). Boss có thêm #4 đỏ than ở lồng ngực (lò than trong người Quản Đốc).

**An toàn mù màu (tín hiệu phụ bắt buộc):**
| Cặp dễ nhầm | Ở đâu | Tín hiệu phụ |
|---|---|---|
| Máu #26 / hồi máu #27 | Ô máu, buff | Ô máu hình trái tim, buff là biểu tượng món ăn; con số ở HUD |
| Máu #26 / gỗ, đỏ than #4 | Vòng đập đất trên sàn mỏ | Vòng nhấp nháy + viền sáng #1, âm lấy đà riêng |
| Rêu Phát Sáng #28 / vàng tiền #31 | Đồ nhặt | Hình khác nhau (lá rêu vs đồng xu), rêu có hạt sáng bay lên |
| Chữ đỏ báo thiếu | Panel lò sưởi, lò rèn | Thêm dấu "✗"/số thiếu, không chỉ đổi màu |

### 10.3 Tile: giữ 16×16 (duyệt tạm, chốt sau mockup)

Giữ **16×16**, không đổi. Lý do:
- Toàn bộ code và dữ liệu đã dựng trên 16 px: phòng mẫu 24×16 ô, va chạm, navigation, tầm đánh (11–16 px), `ARENA_MARGIN` 16. Đổi sang 32 nghĩa là làm lại mọi phòng mẫu và chỉnh lại toàn bộ combat.
- Ở 640×360 thấy 40×22,5 ô: đủ rộng để thấy quái lấy đà từ xa (trụ cột combat "đòn có báo trước").
- Nhân vật 24 px = 1,5 ô: tỉ lệ người/ô cổ điển, cửa và bàn ghế 1–2 ô trông đúng cỡ.
- PixelLab sinh được tile 16×16 trực tiếp, nên ít phải thu nhỏ rồi chỉnh tay.

**Tường top-down 3/4:** mỗi ô tường 16×16 vẽ **mặt trên** (đá/gỗ, sáng) khi xung quanh là tường, và **mặt trên 6 px + mặt đứng 10 px** khi ô bên dưới là sàn (người chơi thấy mặt trước của tường). Dùng bộ **16 ô Wang/terrain theo góc** (Godot TileSet terrain "Match Corners"), giống dạng tileset Wang mà công cụ `create_tileset` của PixelLab sinh ra (kiểm lại khi có tài khoản).

### 10.4 Kích thước sprite (giữ canvas của placeholder để không đổi scene)

Gốc tọa độ = **chân** nhân vật (điểm giữa, hàng pixel cuối của canvas). Placeholder đang dùng `offset = (0, -cao/2)`; giữ nguyên canvas thì thay ảnh không phải sửa scene.

| Đối tượng | Thân nhìn thấy | Canvas | Ghi chú |
|---|---|---|---|
| Maren | 14×24 | 32×32 | Canvas rộng cho vũ khí, áo choàng bay |
| Khách (3) | 14×24 | 32×32 | Thợ Mỏ Già thấp và rộng hơn (16×22) |
| Thợ Mỏ Rỗng | 16×24 | 32×32 | Cầm cuốc; to hơn Maren 1–2 px |
| Kẻ Ném Đá Rỗng | 14×24 | 32×32 | Gầy, tay dài (đọc khác Thợ Mỏ ở silhouette) |
| Dơi Tro | 20×12 | 32×32 | Bay: thân ở giữa canvas, bóng tròn 6×2 ở chân |
| Bọ Giáp Than | 24×16 | 32×32 | Thấp, rộng; vết nứt than hồng |
| Quản Đốc Rỗng (boss) | 40×52 | **64×64** (duyệt tạm, chốt sau mockup) | Đổi từ 32×40: scene đổi `offset` (0,−20)→(0,−32), va chạm giữ nguyên |
| Đá ném | 6×6 | 8×8 | Xoay 4 frame |
| Icon vật phẩm | 14×14 | 16×16 | Viền 1 px; 1 px trống quanh mép |
| Vũ khí trên tay / vệt vung | | 32×32 | Một ảnh vệt vung mỗi vũ khí, 3 frame |
| Đạo cụ quán | theo ô | bội số 16 | Bàn 32×16, lò sưởi 48×48 (đổi từ 48×40, offset theo) 🧪 |

### 10.5 Góc nhìn, hướng sáng, viền

- **Góc nhìn:** top-down 3/4 (~45°): thấy đỉnh đầu và mặt trước; tường thấy mặt trên + mặt trước. Không isometric, không nghiêng sang bên.
- **Hướng sáng vẽ trên sprite:** từ **trên-trái** (ánh sáng chính 45°). Mặt trên/trái sáng hơn, dưới/phải tối hơn. Ánh lửa thật do `PointLight2D` lo; **không** vẽ bóng đổ dài vào sprite.
- **Bóng dưới chân:** hình elip 1–2 px dày, màu #19 (mỏ) hoặc #9 (quán), 50% alpha, vẽ ở hàng cuối canvas. Vật bay (Dơi Tro) có bóng tách khỏi thân.
- **Viền:** 1 px, **selective outline** (viền có màu): nhân vật và quái dùng #19 ở cạnh ngoài, chỗ được chiếu sáng dùng màu tối hơn của chính mảng đó thay vì đen. Icon vật phẩm: viền #19 đủ 4 phía (đọc trên nền gỗ lẫn đá). **Tile và nền: không viền.** Vật tương tác được: game vẽ viền #32 khi đứng gần (không vẽ sẵn vào ảnh).
- **Không dùng** `#000000`, không anti-alias ra màu ngoài palette.

### 10.6 Animation: số frame và FPS

Quy ước: 3 hướng (xuống, lên, ngang; trái = lật ngang) trừ khi ghi "1 hướng". FPS là mặc định của `tools/build_sprite_frames.py`; **lấy đà và vung được `SpriteAnimator` kéo giãn đúng bằng thời gian gameplay** (cột cuối), nên số frame quan trọng hơn FPS.

| Đối tượng | Hành động | Frame | FPS | Lặp | Khớp thời gian gameplay |
|---|---|---|---|---|---|
| Maren | idle | 4 | 6 | có | |
| | walk | 6 | 10 | có | tốc độ 80 px/s |
| | attack (vung) | 3 | 15 | không | = `swing_duration` của vũ khí (0,10–0,22 s) |
| | charge (giữ tụ lực) | 2 | 8 | có | |
| | dodge | 4 | 22 | không | 0,18 s |
| | hurt | 2 | 12 | không | |
| | death (1 hướng) | 6 | 10 | không | 0,6 s (`death_delay`) |
| Khách | idle (xuống) | 4 | 6 | có | |
| | walk | 6 | 10 | có | |
| Thợ Mỏ Rỗng | idle 4 · walk 6 · windup 3 · attack 3 · hurt 2 · death 6 | | 6/10/8/15/12/10 | | windup = 0,6 s |
| Kẻ Ném Đá | idle 4 · walk 6 · windup (ngắm) 3 · throw 2 · hurt 2 · death 6 | | 6/10/8/12/12/10 | | windup = 0,8 s |
| Dơi Tro | fly 4 (1 hướng) · windup 2 · attack (lao) 2 · hurt 2 · death 4 | | 10/8/15/12/10 | | windup = 0,45 s |
| Bọ Giáp Than | walk 4 · windup 3 · attack (húc) 2 · stunned 2 (1 hướng) · hurt 2 · death 5 | | 10/8/15/8/12/10 | | windup = 0,9 s |
| Quản Đốc Rỗng | idle 4 · walk 6 · windup 3 (lao) · attack 4 (lao) | | 6/10/8/15 | | windup = 0,8 s (pha 2 ×0,7) |
| | slam 4 · summon 5 · stunned 4 · roar 6 · hurt 2 · death 10 (1 hướng) | | 12/8/8/10/12/10 | | đập đất lấy đà 0,9 s |
| Lửa lò sưởi | burn (1 hướng) | 6 | 8 | có | 5 cỡ theo cấp lửa 🧪 |
| Đá ném | spin | 4 | 12 | có | |
| VFX | vệt vung 3 · tia trúng 3 · chí mạng 4 · bụi né 4 · khói chết 5 | | 20/20/14/16/12 | không | |

Lấy đà của quái luôn có **1 frame "giữ"** (tư thế cực đại, đứng yên) ở cuối để người chơi kịp đọc; quy tắc "đòn quái có lấy đà rõ" (CP-B) quan trọng hơn độ mượt.

### 10.7 Mâu thuẫn tìm thấy

- ~~**Mục 5** ghi "rung camera nhẹ"~~: đã sửa 2026-12-10 theo chủ dự án (không rung màn hình). 2026-12-23: chủ dự án đổi lại thành rung tùy chọn, chỉ cho đòn thật nặng (mục 5).
- **Mục 2** ghi boss 48–96 px; mục 10.4 đề xuất canvas 64×64 (thân 40×52), nằm trong khoảng đó nhưng placeholder hiện là 32×40.
- **Mục 5** ghi 4 hướng; mục 10.6 dùng 3 hướng vẽ + lật ngang (đúng ý "trái là phải lật ngang" của mục 5).

### 10.9 Ghi chú từ Lô Art Thử Nghiệm (2026-12-23, 🧪)

- File bảng màu `assets/palette/the_last_hearth.gpl` (GIMP/Aseprite) sinh từ `tools/pixel_art/palette.py`; test `test_art_style.gd` đánh trượt mọi pixel ngoài 32 màu.
- Đá mỏ dùng #17 (đêm) + #16/#14 cho mặt, giằng gỗ trong mỏ dùng xanh xám (#23/#13/#18) thay vì nâu để mỏ giữ tông lạnh; màu ấm chỉ ở lửa, vỉa than, Maren.
- Hiệu ứng ánh sáng (lửa, tia lóe, vảy tro) không có viền tối; mọi vật và nhân vật có viền #19.

### 10.10 Quy tắc hiệu ứng (Lô Hiệu Ứng "WOW", 2026-12-23, 🧪)

- Màu hiệu ứng lấy từ bảng 32 màu; phát sáng = màu trong bảng × hệ số năng lượng (glow HDR), không thêm màu mới.
- Chỉ những thứ có lửa/ánh sáng mới phát sáng: lửa, than, tia lửa, mắt quái, kỹ năng lửa, đốm sáng ký ức.
- Đọc đòn trước hết: vùng đỏ cảnh báo và tia lóe luôn vẽ trên mọi hiệu ứng (ART_BIBLE 10.5, TECHNICAL_ARCHITECTURE mục 10).
- Rung màn hình là tùy chọn (Tắt / Nhẹ / Mạnh, mặc định Nhẹ), chỉ cho đòn rất nặng: búa tụ cấp 3, Nện Đất, boss nện/húc trúng, chuyển pha boss, nổ thùng. Đòn thường không bao giờ rung.
- Dấu ấn: mỗi quái chết để lại một đốm sáng ký ức bay lên tan dần (Lửa = Ký Ức), kèm tiếng chuông xa nhỏ.
- Vết sau đòn (nứt, cháy, đá vụn) mờ dần trong vài giây, nằm dưới thân nhân vật.
- Chậm hình chỉ cho lúc kết: chuyển pha boss (0,25 s) và boss/mini-boss chết (0,4 s).

### 10.11 Phong cách v2 (2026-12-24, quyết định của Claude chat thay chủ dự án; khung S1 ✅ ĐÃ DUYỆT 2026-12-24, S2 duyệt có điều kiện 2026-12-24, S3 ✅ duyệt)

Không đổi hitbox, số liệu, gameplay. Công tắc Đồ họa: Mới / Tạm giữ nguyên ("Mới" = v2). Phím debug Ctrl+F11 xoay vòng Tạm → v1 → v2 để so sánh.

1. **Kích thước:** khung nhân vật và quái thường **48×48** (thay 32×32). Người cao khoảng 34–36 px, đầu:thân khoảng 1:3. Mini-boss 64–80, boss 96. Tile vẫn 16. Hitbox giữ nguyên: `ArtSwapper.foot_shift()` nâng sprite lên nửa phần cao thêm (8 px) để chân đứng đúng gốc thân.
2. **"Lửa ấm – Rỗng lạnh":** Maren, NPC, đồ có ký ức dùng tông ấm, có viền sáng ấm (rim light) phía nguồn sáng. Kẻ Rỗng dùng tông lạnh xám–xanh tro; mắt và vết nứt phát sáng xanh lạnh (shader emissive nhận cả màu #35); tro bong liên tục (`BodyFlakes`). Bọ Giáp Than là than, nên vết nứt cháy ấm và rơi than hồng.
3. **Bảng màu mở rộng 4 màu (#33–#36):** `7C8794` thân Rỗng sáng, `4F5866` thân Rỗng tối, `8FE8FF` sáng lạnh (mắt, vết nứt), `3F9FD6` quầng sáng lạnh. Lý do: bảng 32 màu không có màu lạnh nào đủ sáng để làm "đèn lạnh" mà không lẫn với Tro Lặng (#29–#30) hay đá. Vẫn có test bảng màu (36 màu).
4. **Viền chọn lọc:** mỗi pixel viền lấy tông tối của vật liệu nó chạm (da → nâu đậm, khăn đỏ → đỏ rượu, vải lạnh → xanh đêm), không dùng đen tuyền. Đổ bóng mạnh để khối rõ.
5. **Bóng dáng:** Maren có khăn đỏ dài bay sau người, đèn lồng nhỏ ở hông, cuốc đeo lưng khi không đánh, áo da, ủng. Thợ Mỏ Rỗng gầy, còng, mặt là khoảng tối với 2 mắt xanh, quần áo rách, vết nứt sáng, tay vẫn nắm cuốc. Dơi Tro cánh rách có lỗ cháy viền đỏ. Bọ Giáp Than mai phiến than với đường nứt cháy âm ỉ. (Các quái khác, mini-boss, boss: làm ở S2.)
6. **Hoạt ảnh pose-to-pose:** bộ phận (đầu, thân, từng tư thế tay, từng tư thế chân, đuôi khăn, cuốc) vẽ tay thành lưới trong `tools/pixel_art/draw_*_v2.py`; mỗi khung là một tư thế then chốt đặt các bộ phận đó, không dựng tay chân bằng đoạn thẳng tính theo góc. Đi 8 khung; đòn đánh có lấy đà – smear – nện – thu; khăn và đuôi tóc trễ một nhịp sau thân; lăn là người cuộn tròn có ủng, tay, khăn. File `.pxl` sinh ra là nguồn để sửa tay tiếp.
7. **Ánh sáng & không khí (A1):** `SceneLight` (CanvasModulate theo màn): Mỏ và Rừng tối tông lạnh, quán ấm. Đèn hông Maren (`HipLantern`, ≥ 96 px), quầng sáng đèn/lò/bàn thờ/lửa trại rộng ≥ 96 px. Cài đặt **Độ tối: Thường / Sáng hơn**. Đọc đòn không kém đi: vùng cảnh báo, tia lóe, chữ trên đầu và số đều **unshaded** (bóng tối không làm tối chúng). Lửa, tia lửa, tro bay cũng unshaded (chúng là nguồn sáng); đá văng và khói vẫn nhận ánh sáng cảnh.
8. **Tăng liều hiệu ứng (chỉ v2):** sóng nổ và vòng lửa kỹ năng ×1,8 (khoảng 2–4 lần chiều cao nhân vật), đèn chớp tối thiểu 96 px, vệt chém dày hơn 1,6 lần có vệt smear mờ phía sau, nhát cuối combo to rõ hơn, khói to và tan chậm hơn.
9. **S2 (sau duyệt S1):** hướng thẳng/lưng phải bất đối xứng (đầu nghiêng, vai lệch, tay buông lệch, chân khuỳnh; Kẻ Rỗng thân dưới tối hơn, mép thân rã tro). Đi có nhún 1 px và lắc người; đứng yên có thở. Hướng ngang của quái nằm vẽ riêng, không xoay 90°.
10. **Nhân vật S2:** khách quen trong quán chỉ cần `idle` 4 khung (thở + chớp mắt, đứng yên một chỗ). Mini-boss có art riêng 64×64 theo scene (`ArtStyle.SCENE_FRAMES_V2`) dù mượn placeholder của quái thường, và **không** nhuộm đỏ "elite" ở v2 (đỏ phá quy tắc Rỗng lạnh; to + thanh máu boss đã đủ nhận ra).
11. **Môi trường S2:** quán gỗ sồi ấm (sàn ván rộng 8 px tương phản thấp để người nổi lên; tường dầm tối, gạch, vữa, ốp gỗ); đồ vật quán vẽ đúng kích thước placeholder để giữ chỗ va chạm. Mỏ tầng 2 có tileset riêng ở v2 (sàn tối hơn, cục than, vỉa than trên tường), áp theo thư mục phòng (`TILESETS_BY_SCENE_V2`).

**Art S3 (2026-12-24):** mini-boss phải khác quái thường ngay ở tô đen: dùng hết khung 64, dáng riêng (Đốc Công thẳng lưng, Kẻ Phá Đá vai u đầu thấp) và một chi tiết phát sáng riêng (mắt xích lạnh / ngòi cháy ấm). Nhấp nháy báo đòn ở v2 là sáng trung tính, không phủ màu. Quái "đáng sợ" không có mặt dễ thương (Đốm Tro: hốc mắt trũng, miệng há). Mỗi tầng có nhận diện riêng ngoài tile: Mỏ tầng 2 = ray goòng, vũng nước, hơi lạnh, than lấp lánh. Quán: đồ trang trí không va chạm, cửa sổ ánh lạnh đối lập lửa ấm.

**Tàn Tích (C6, 2026-12-24, 🧪 chờ duyệt):** nhận diện là đá trắng đổ nát, cột vỡ, cờ đỏ sẫm rách, lò nghi lễ đã tắt; tầng 1 đá trắng ngoài trời, tầng 2 gạch xanh và thảm đỏ, tầng 3 đá đen có vết nứt lạnh. Mini-boss 80×80, boss 96×96, mỗi con một điểm nhấn (khiên tháp, cuốn sổ, đuốc trắng, vành lửa lễ). Lửa của Kẻ Rỗng là lửa **trắng lạnh**, lửa Maren thắp lại là lửa ấm, nên nhìn màu là biết chỗ an toàn. Vẫn 36 màu.

**A9 (2026-12-24, ✅ duyệt có điều kiện):** boss 3 pha đổi chính cơ thể theo pha (khung `_p2`, `_p3`), không phủ màu lên thân. Mỏ tầng 3 đá đen có mạch than cháy; rừng tầng 1 xám nâu, tầng 2 nhựa hổ phách, tầng 3 xanh lạnh ánh trăng. Hai boss hoặc mini-boss bất kỳ khi tô đen trùng nhau dưới 80 % (có test). Ánh sáng sau lưng boss phải tối hơn thân, để không cháy trắng.

**A10 (2026-12-24, 🧪 chờ duyệt):** khu ngoài trời không dùng khối tường: nền bụi rậm mép lởm chởm và cây rời đứng trên ô tường, tán nhô lên trên. Mỗi tầng một **dáng** cây khác (tô đen trùng nhau dưới 50 %, có test), rồi mới tới màu. Bóng tối vẫn phải đọc được lối đi: sương đổi màu chứ không mỏng đi. Maren bị che thì hiện viền ấm xuyên qua, dưới vùng cảnh báo và tia lóe. Boss đứng yên phải có ít nhất hai thứ cử động lệch nhịp (thở, khói, lửa).

### 10.12 Phòng Mỏ (D1, 2026-12-25, 🧪 chuẩn mẫu cho Rừng và Tàn Tích ở D2)

1. **Mỗi phòng một điểm nhấn lớn** chiếm ít nhất 6 × 3 ô, kể được chuyện khi không có chữ (guồng nước, cần trục, giếng sâu, tượng, lán thợ). Không hai phòng liền nhau cùng điểm nhấn.
2. **Tường có chiều cao:** mặt tường bắc cao 3 ô, có gờ sáng trên đỉnh, bóng đổ dưới chân; cột chống cách nhau không đều.
3. **Sàn đổi vật liệu** theo việc từng làm ở đó (ván, đá lát, kim loại, than, bùn). Đường ray chạy xuyên cửa để dẫn mắt sang phòng kế.
4. **Ánh sáng có hướng:** 2–3 đèn mỗi phòng, một đèn chính ở điểm nhấn; đèn lạnh chỉ cho tro, nước, Rỗng.
5. **Tiền cảnh** mờ ở mép dưới và góc, không che cửa hay chỗ đánh.
6. **Ba tầng tách nhau khi nhìn thoáng qua:** T1 nâu gỗ, đèn dầu · T2 xanh đá ướt, nước chảy · T3 đen, mạch than đỏ.
7. Vật cản phải có lý do ghi trong `MINE_ROOMS.md`: che đạn, chia luồng hoặc bẫy.
8. **Kẻ Rỗng** luôn có đủ: da tro, hốc mắt tối với mắt sáng lạnh, vết nứt lạnh, tro bong. Quản Đốc theo luật này từ D1.

### 10.13 Năm tầng Tàn Tích (D3, 2026-12-25, 🧪)

Theo luật 10.12, thêm: mọi thứ do người xây, không có đá thô hay cây. Mỗi tầng nhận ra bằng **chất liệu và màu**, không phải bằng độ tối.

| Tầng | Sàn, tường | Màu nhận diện | Dấu hiệu luôn có |
|---|---|---|---|
| Đường Rước Lửa | đá cuội xếp vòng, tường thành | xanh đêm, đỏ cờ, vàng đèn | dây đèn lồng giăng ngang |
| Phố Tro | đường lát, vữa tường nhà | vàng đất, gỗ nâu | đồ dùng dở: áo phơi, bữa tối |
| Sảnh Hội | ca rô, thảm | đỏ rượu, vàng | cột, kệ, biểu tượng ngọn lửa |
| Kho Tên | gỗ sẫm, tường ngăn kéo | giấy ngà, xanh mực | dải giấy treo từ trần |
| Đền Không Tắt | đá đen | đen, cam nóng chảy | rãnh lửa chảy trên sàn |

Quái Tàn Tích đạt cùng ngưỡng tương phản như rừng (`test_ruins_light`).

### 10.14 Tầng Hầm và cảnh kết (Lô D4)

- **Tầng 1:** đồ của quán, cùng dáng nhưng cũ hơn một đời; ấm ở chậu lửa, xanh xám ở góc. **Tầng 2:** nền tro mịn, ba khu cũ chỉ lộ qua kẽ nứt trong tường, mỗi khe một màu của khu đó.
- **Bản tro:** đúng dáng khách quen, bạc màu, mép người bong tro; không có mắt sáng của Kẻ Rỗng.
- **Hơi Thở** không có mặt. Thân xám tro tối hơn nền, chỗ sáng duy nhất là ngực, nơi hiện hình trùm nó đang nhớ. Chiêu mượn giữ nguyên hình báo cũ.
- **Cảnh kết:** khung hình tĩnh, ít lời, một nguồn sáng ấm mỗi cảnh; người chỉ cử động nhỏ. Sau kết trời quán có dải hồng nhạt, tro rơi thưa.

### 10.15 Menu chính, logo và hình cửa hàng (Lô D6, 🧪)

- Quán nhìn từ ngoài: `tools/pixel_art/inn_scene.py` là nguồn chung cho menu và mọi hình Steam. Sửa quán thì sửa ở đó rồi chạy `paint_menu.py` và `paint_steam.py`.
- Một nguồn sáng ấm (cửa sổ và cửa) giữa nền lạnh. Chữ logo màu lửa, viền tối dày, đọc được ở 120×45.
- Hình cửa hàng chỉ có tranh và tên game: không điểm số, không giảm giá, không câu quảng cáo. Hình demo có dải DEMO.
- Hình thư viện lớn (hero) không có chữ; vùng giữa 860×380 để trống cho logo.

### 10.16 Hoạt ảnh (Lô D7, 2026-12-31, 🧪 chờ duyệt)

Mục tiêu: **nhìn dáng là đoán được chiêu**, tắt vòng báo đỏ vẫn hiểu.

1. **Hình đi theo luật chơi, không ngược lại.** Khung của một đòn thuộc về giai đoạn của nó (lấy đà, ra đòn, thu đòn). Đổi hình không được đổi giờ hay vùng trúng: `test_d7_motion` so mọi con số với bản trước (`tests/fixtures/d7_timing.json`).
2. **Mỗi chiêu một dáng lấy đà.** Dáng gọi là *cử chỉ* (`high`, `sweep`, `thrust`, `slam`, `throw`, `charge`…). Hai cử chỉ của cùng một quái phải khác nhau ít nhất 10 % hình tô đen (có test). Đòn giả dùng đúng dáng của đòn thật.
3. **Bốn nhịp:** lấy đà (đi ngược hướng đòn) → ra đòn (khung vệt) → thu đòn (người chùng, đầu vũ khí chạm đất) → về dáng đứng. Quái mệt sau đòn phải nhìn thấy được, vì đó là lúc nên đánh.
4. **Bốn việc xảy ra với quái, bốn hình:** trúng đòn (ngả ra sau), nứt (đứng rã, vết nứt lớn sáng lạnh), được thắp lại (từ tro sang màu người), chết (rã tro).
5. **Maren** vẽ trên khung 64×64 bằng khung xương (`rig.py`): đầu và thân vẫn là lưới vẽ tay, tay chân hai khúc, khăn và tóc là chuỗi trễ theo thân. Vũ khí là ảnh rời, có 5 hình theo cấp rèn và nhánh.
6. **Hơi Thở** không có mặt nên cả ngọn lửa lấy đà (vươn cao, ngả, xòe, co, há, phồng), và trùm hiện trong lòng nó làm đúng động tác của chiêu nó mượn.
7. **Người trong quán** đi ba hướng, ngồi, ăn, nói chuyện bằng tay, và mỗi người có thói quen riêng. Lão Odo nhận ra từ xa nhờ vác ngang vai cả một thân cây.
8. Bước chân nhanh chậm theo tốc độ thật để không trượt.
9. Bảng 36 màu và "Lửa ấm, Rỗng lạnh" giữ nguyên.

### 10.17 Quán theo cấp lửa (Lô D7.1, 2026-12-31, 🧪 chờ duyệt)

Mỗi cấp Ngọn Lửa Gốc có **một tranh quán riêng** (`tools/pixel_art/paint_tavern.py`, bảng `LOOKS`) và **một thay đổi lớn nhìn được ở ảnh thu nhỏ**. Vật có va chạm, chỗ ngồi và lối đi không bao giờ khác nhau giữa các cấp.

| Cấp | Thay đổi lớn | Ánh sáng phòng |
|---|---|---|
| 1 | Tối và lạnh; đèn chùm tắt, thảm rách bạc màu, sàn thủng, kệ trống, bàn phủ vải | xanh lạnh |
| 2 | Đèn chùm phía tây sáng, kệ đầy chai, thảm được vá | nửa tây ấm |
| 3 | Thảm đỏ mới, sàn sạch, đèn chùm thứ hai, thảm trước lò | ấm vừa |
| 4 | Tường quét vôi trắng, rèm, khăn bàn, thảm xanh lá ở góc nam | |
| 5 | Dây leo và hoa trên trần, trên cột | (mức cao nhất của demo) |
| 6 | Thảm lớn xanh đêm quanh ngọn lửa giữa sàn | |
| 7 | Dây đèn lồng khắp sảnh, sàn đánh bóng | |
| 8 | Mạ vàng: đèn chùm hai tầng, ngọn lửa sàn, viền thảm, gờ tường | vàng, sáng nhất |

Cấp 1 vẫn phải đọc được người, quầy và đồ dùng: quầy, kệ vũ khí và cửa hầm có đèn yếu riêng (`TavernHallArt.LAMPS`).

### 10.18 Người trong cảnh kết (Lô D7.1)

Vẽ bằng `tools/pixel_art/draw_ending_people.py`; Maren dùng cùng bộ khung `rig.py` với lúc chơi nên ngồi xuống không đổi cỡ người.

- **Ysolde chậm và nhẹ.** Lúc nghỉ chỉ có hơi thở và một lần chớp mắt; không đung đưa, không vung tay. Mỗi động tác từ 0,8 s trở lên. Khăn choàng và tóc trắng là hai mảng sáng nhất để nhận ra bà khi hình nhỏ.
- **Hướng ngồi:** ở bàn ăn bà ngồi nghiêng (`sit_side`, `eat_side`), nhìn lửa bằng `gaze`, ngồi thẳng mặt (`sit`) chỉ khi nói với Maren ở quán sau kết. `rise` chạy một lần rồi về đứng.
- Ghế nằm trong hình vẽ của người ngồi, không đặt thêm ghế rời.
- Nhịp cảnh do `EndingScenes` giữ; đổi hình không được đổi một con số `hold` nào.

## 11. Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-23 | 0.6 | Mục 5: rung màn hình thành tùy chọn Tắt/Nhẹ/Mạnh (mặc định Nhẹ), chỉ đòn thật nặng (Lô Hiệu Ứng, chủ dự án chốt) |
| 2026-12-23 | 0.5 | Mục 10.9: file bảng màu, màu giằng gỗ mỏ, hiệu ứng không viền (Lô Art Thử Nghiệm) |
| 2026-11-27 | 0.1 | Bản khởi tạo |
| 2026-11-27 | 0.2 | Ghi rõ palette và tile 16×16 là 🧪 cần thử nghiệm |
| 2026-12-09 | 0.3 | Mục 10 (VS-B, ĐỀ XUẤT): 3 nguyên tắc, palette 32 màu kèm quy tắc quán/mỏ và mù màu, giữ tile 16×16, kích thước sprite, góc nhìn, hướng sáng, viền, bảng frame/FPS, mâu thuẫn tìm thấy |
| 2026-12-10 | 0.4 | Chủ dự án duyệt tạm palette 32 màu, tile 16×16, boss 64×64 (chốt sau mockup); mục 5 bỏ rung camera: không rung màn hình, nếu thêm thì là tùy chọn mặc định tắt |
| 2026-12-23 | 0.7 | Mục 10.10: quy tắc hiệu ứng (glow theo bảng màu, thứ tự vẽ, rung tùy chọn, đốm sáng ký ức, vết sau đòn) |
| 2026-12-24 | 1.0 | Mục 10.11 Art S3: quy tắc mini-boss, nhấp nháy báo đòn v2, nhận diện Mỏ tầng 2, đồ trang trí quán |
| 2026-12-24 | 0.9 | Mục 10.11: S1 đã duyệt; thêm quy tắc S2 (bất đối xứng, khách quen idle, mini-boss art riêng không nhuộm đỏ, quán, Mỏ tầng 2) |
| 2026-12-24 | 0.8 | Mục 10.11 Phong cách v2: khung 48×48, "Lửa ấm – Rỗng lạnh", +4 màu lạnh (#33–#36), viền chọn lọc, bóng dáng, pose-to-pose, ánh sáng A1 + Độ tối, tăng liều hiệu ứng |
| 2026-12-24 | 1.1 | Mục 10.11 A9: thân boss theo pha, nhận diện Mỏ tầng 3 và 3 tầng rừng, quy tắc tô đen |
| 2026-12-24 | 1.2 | Mục 10.11 A10: cây thay khối tường ở khu ngoài trời, Maren luôn thấy được, boss đứng yên |
| 2026-12-25 | — | Mục 10.12 phòng Mỏ làm chuẩn mẫu (Lô D1) |
| 2026-12-25 | — | Rừng (D2.1): nền sáng hơn, sương mỏng không giấu quái, viền sáng cho quái, ánh trăng chỉ còn là điểm nhấn; Lão Gạc có hoạt ảnh `bow` quỳ nghiêng |
| 2026-12-25 | — | Mục 10.13: năm tầng Tàn Tích (Lô D3) |
| 2026-12-26 | — | Mục 10.14: Tầng Hầm và cảnh kết (Lô D4) |
| 2026-12-27 | — | Mục 10.15: menu chính, logo, hình cửa hàng (Lô D6) |
| 2026-12-31 | — | Mục 10.16: luật hoạt ảnh, mỗi chiêu một dáng lấy đà (Lô D7) |
| 2026-12-31 | — | Mục 10.17: quán theo 8 cấp lửa (Lô D7.1) |
| 2026-12-31 | — | Mục 10.18: người trong cảnh kết (Lô D7.1) |
