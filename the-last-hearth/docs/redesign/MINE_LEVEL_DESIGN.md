# NAMES IN THE ASH — Thiết kế màn Mỏ Bỏ Hoang (cải tổ C0)

> Trạng thái: **✅ ĐÃ DUYỆT** (chủ dự án 2026-12-11; C0 viết 2026-12-11). "Bản đồ cố định, 3 tầng × 10–15 phòng, mọc lại theo ngày, lối tắt vĩnh viễn" là **✅ ĐÃ CHỐT**. Vị trí cụ thể, câu đố, kích thước là 🧪.
> Liên quan: [WEAPONS.md](WEAPONS.md) (bản vẽ), [SKILLS.md](SKILLS.md) (chướng ngại theo kỹ năng), [BOSSES.md](BOSSES.md), [UNLOCKS.md](UNLOCKS.md), [STORY_BIBLE.md](../STORY_BIBLE.md) mục 5.

## 1. Quy ước chung

### 1.1 Một chuyến đi

- Vào Mỏ từ **bảng bản đồ** (hoặc cửa hầm) → xuất hiện ở **phòng đầu** của tầng cao nhất đã mở **trạm thang máy** (lần đầu: 1-1).
- Đi sâu tùy ý. **Về quán** bằng: đi ngược ra phòng đầu tầng 1, **thang máy** đã mở, hoặc chết (mất túi như cũ).
- Đồ cốt truyện, chìa, bản vẽ, công thức, Tàn Lửa **không mất khi chết** (đi thẳng vào "sổ" chứ không vào túi).

### 1.2 Kích thước

- Phòng: 1 màn hình 640×360 = **40 × 22 ô** (16 px), một số phòng đôi 80 × 22 hoặc 40 × 44 (camera cuộn). Giống khung phòng hiện tại.
- Mỗi tầng 12–13 phòng + 1 phòng bí mật. Một lượt đi hết tầng (không lạc, đánh hết quái) khoảng **5–7 phút** 🧪.

### 1.3 Ký hiệu bản đồ ASCII

```
[1-3]   phòng            ═  lối đi thường        ┄  lối cần kỹ năng (ghi tên)
  C     rương thường      L  rương khóa           K  chìa / vật mở
  M     mini-boss         P  câu đố               S  phòng bí mật
  T     lối tắt           A  bàn thờ Lời Thì Thầm  ✦  đồ cốt truyện
  V     vỉa than          N  nấm / rêu           ▼  cầu thang xuống   ⇵ thang máy
  ⊘     cửa khóa (ghi chìa)   →  cửa một chiều (mở từ phía mũi tên)
```

### 1.4 Mọc lại theo ngày

| Thứ | Mọc lại? | Ghi chú |
|---|---|---|
| Quái thường | mỗi ngày mới | vị trí cố định theo phòng, có 1–2 "nhóm thay thế" chọn theo seed ngày |
| Vỉa than, nấm, rêu, Cánh Dơi | mỗi ngày mới | sản lượng theo bảng hiện có (`ECONOMY_BALANCING.md`) |
| Mini-boss | mỗi ngày mới **sau lần hạ đầu** | 70 % máu, chỉ rơi tài nguyên (Than Hồng ×3–4, nguyên liệu) |
| Boss | không mọc lại trong ngày; có thể đánh lại từ ngày hôm sau | rơi tài nguyên, không lặp đồ cốt truyện |
| Rương (thường + khóa) | **không**, mở rồi giữ mở | lưu theo id |
| Câu đố, lối tắt, tường vỡ, phòng bí mật | **không**, giải rồi giữ | lưu theo id |
| Đồ cốt truyện | không | lưu theo id |
| Túi thư (nhiệm vụ) | theo nhiệm vụ | đặt ở phòng cố định 1-8 thay vì phòng ngẫu nhiên |

### 1.5 Biến thể nhỏ theo ngày

- Mỗi ngày, mỗi tầng tung **0 hoặc 1 biến thể** (xác suất 40 % 🧪) từ danh sách cố định của tầng, seed = `hash(save_seed, day, floor)` để tải lại vẫn ra như cũ.
- Loại biến thể: **sập lối** (một hành lang bị đá chặn, phải vòng), **ngập nước** (phòng chậm 0,8×), **tổ dơi** (thêm nhóm Dơi Tro), **vỉa lộ** (thêm 1 vỉa than ở chỗ phụ), **hầm tối** (đèn tắt, tầm nhìn giảm như sương nhẹ).
- **Luật an toàn:** biến thể không bao giờ chặn **đường chính** tới phòng boss, tới mini-boss, hay tới đồ cốt truyện chưa nhặt. Test duyệt đồ thị phòng cho từng biến thể (thay cho test duyệt bố cục ngẫu nhiên hiện có).
- Ngày 1 không có biến thể (để lần đầu dễ học).

### 1.6 Bàn thờ Lời Thì Thầm

Mỗi tầng có **1 bàn thờ** ở phòng giữa tầng. Mỗi chuyến, mỗi bàn thờ cho chọn **1 trong 3** lời (xem [BLESSINGS.md](BLESSINGS.md)). Tối đa 3 lời mỗi chuyến. Bàn thờ tầng 1 mở từ ngày 2 (ngày 1 chỉ là tảng đá tắt, có gợi ý).

## 2. Tầng 1 — Lò Ca Trên (12 phòng + 1 bí mật)

> Chủ đề: đường hầm gỗ chống, đèn dầu treo, xe goòng cũ. Quái: Thợ Mỏ Rỗng, Dơi Tro (ít), Kẻ Ném Đá (từ 1-8). Học: đánh, né, khai thác, câu đố đầu tiên.

```
                         [1-S]✦ (Mắt Lửa)
                           ┄ Nổ Than (vách nứt)
 (từ quán)                 ┄
 [1-1]⇵═══[1-2]V══════[1-5]N C═══════[1-6]
  start    │            │              │ Dơi
           │            │              │
 [1-3]C════╝          [1-4]P          [1-7]L (bản vẽ Dao)
   │                    │ K→1-7        │
   │                    │              │
 [1-8]✦ ════════════[1-9]A ══════════[1-10]M Đốc Công
   │ Kẻ Ném Đá         │              │ → Chìa Đồng, Tàn Lửa Bước Tro
   │                    ┄ Bước Tro     │
   └──T→ [1-2]         [1-11]C        [1-12]⊘(Chìa Đồng)▼ xuống tầng 2
```

| Phòng | Tên | Nội dung | Ghi chú |
|---|---|---|---|
| 1-1 | Cửa Hầm | điểm vào, **trạm thang máy** (gốc), bảng gợi ý | ngày 1: gợi ý đánh/né |
| 1-2 | Vỉa Đầu | 2 vỉa than, 3 Thợ Mỏ Rỗng | ngày 1: dạy khai thác |
| 1-3 | Lán Gác | **rương thường** (Than Hồng ×3), 2 thợ | — |
| 1-4 | Phòng Đèn Ca | **Câu đố đèn** (mục 2.1) → **Chìa Đồng Nhỏ** | chìa mở rương 1-7 |
| 1-5 | Hang Nấm | nhiều Nấm Hang, **rương thường** (**cuộn công thức Xiên Cánh Dơi**), **vách nứt** phía bắc → 1-S | vách nứt cần Nổ Than |
| 1-6 | Tổ Dơi | 6 Dơi Tro, 1 vỉa | phòng dạy né liên tục |
| 1-7 | Kho Dụng Cụ | **rương khóa** (chìa từ 1-4): **Bản vẽ Dao Phay Bếp** | ngày 2–3 |
| 1-8 | Sân Xe Goòng | 2 Kẻ Ném Đá, 2 thợ; **Sổ Ca Thợ Mỏ trang 1** ✦; túi thư (nhiệm vụ Người Đưa Thư); **cửa một chiều T** về 1-2 (mở từ 1-8) | lối tắt đầu tiên |
| 1-9 | Giếng Gió | **bàn thờ A**; **màn tro** phía nam → 1-11 | màn tro cần Bước Tro |
| 1-10 | Sàn Đốc Công | **mini-boss Đốc Công Xích** | cửa vào khóa sau lưng khi đánh; rơi Tàn Lửa Bước Tro, Chìa Đồng, Sổ Ca trang 2 ✦ |
| 1-11 | Hốc Giấu | **rương thường** (Than Hồng ×5 + Cánh Dơi ×2), đường quay về 1-9 | phần thưởng đầu tiên của Bước Tro (đi lại tầng cũ) |
| 1-12 | Cổng Đồng | **cổng ⊘ Chìa Đồng** → cầu thang xuống tầng 2 | — |
| 1-S | Bàn Thờ Quên | ✦ **Tàn Lửa Mắt Lửa** + **Khắc Đá Vael I** | cần Nổ Than (lửa cấp 2), ngày 3–5 |

### 2.1 Câu đố tầng 1 — Đèn Ca (phòng 1-4)

- 4 đèn dầu treo trên tường (Bắc, Đông, Nam, Tây), bấm E để thắp (không tốn Than).
- Trên vách có **bảng ca khắc**: "Ca Sáng ☼ — Ca Trưa ◐ — Ca Tối ☾ — Ca Khuya ●". Mỗi đèn có ký hiệu ca nhỏ dưới chân.
- **Giải:** thắp theo thứ tự ca. Sai thứ tự → mọi đèn tắt, có tiếng khò khè của Thợ Mỏ Rỗng trong tường (1 thợ chui ra, không phạt gì khác).
- Đúng: hộp sắt dưới bảng mở, rơi **Chìa Đồng Nhỏ** + 15 Hơi Ấm.
- Gợi ý môi trường: Sổ Ca trang 1 (ở 1-8) có dòng "Ca Khuya xong là hết ngày, đừng thắp đèn khuya trước đèn sáng".

### 2.2 Đường chính tầng 1

1-1 → 1-2 → 1-5 → 1-6 → 1-7 (hoặc vòng 1-3 → 1-8) → 1-9 → 1-10 → 1-12. Không cần kỹ năng nào.

## 3. Tầng 2 — Đường Ray Sâu (13 phòng + 1 bí mật)

> Chủ đề: đường ray, xe goòng, ống hơi, đá đỏ. Quái: Kẻ Ném Đá, Bọ Giáp Than, Thợ Mỏ, Dơi. Học: Bổ Giáp chống giáp, câu đố đẩy, nhặt Búa.

```
 (cầu thang từ 1-12)
 [2-1]⇵═════[2-2]V════════[2-3]C════════[2-4]
   │ trạm      │ Bọ Giáp     │             │ Kẻ Ném Đá ×3
   │ thang     │             │             │
 [2-5]P ═══════╝            [2-6]A ═══════[2-7]V V
   │ xe goòng                │             │
   │ phá rào → 2-8            │ ┄ Mắt Lửa   │
 [2-8]L                      [2-S]✦         [2-9]✦
   │ (chìa từ 2-10)           (Móc Xích)     │ Bọ Giáp ×2
   │                                         │
 [2-10]P K ═══════[2-11]M Kẻ Phá Đá Rỗng ═════[2-12]C
   van hơi           → Chìa Sắt, Bản vẽ Búa   │
                                         [2-13]▼ xuống tầng 3   T→ 2-5 (cửa một chiều)
```

| Phòng | Tên | Nội dung | Ghi chú |
|---|---|---|---|
| 2-1 | Bến Ray | **trạm thang máy** (bật cần gạt lần đầu → từ nay vào Mỏ có thể bắt đầu ở tầng 2) | lối tắt lớn |
| 2-2 | Vỉa Đỏ | 2 vỉa, 1 Bọ Giáp Than | dạy dùng Bổ Giáp |
| 2-3 | Lán Thợ Rèn Cũ | **rương thường**: **cuộn công thức Trà Rêu Sáng** | — |
| 2-4 | Dốc Ném | 3 Kẻ Ném Đá trên gờ cao | Dao ném hợp |
| 2-5 | Bãi Goòng | **Câu đố xe goòng** (mục 3.1) → phá rào vào 2-8 | — |
| 2-6 | Hành Lang Hơi | **bàn thờ A**; **tường ảo** phía nam (chỉ hiện dưới Mắt Lửa) → 2-S | — |
| 2-7 | Vỉa Đôi | 2 vỉa, Rêu Phát Sáng | — |
| 2-8 | Phòng Cân | **rương khóa** (chìa Van từ 2-10): Than Hồng ×10 + **cuộn Bánh Rêu** | — |
| 2-9 | Mộ Thợ | 2 Bọ Giáp; **Sổ Ca trang 3** ✦; bia tên thợ | kể chuyện môi trường |
| 2-10 | Phòng Van Hơi | **Câu đố van** (mục 3.2) → **Chìa Van** | — |
| 2-11 | Kho Thuốc Nổ | **mini-boss Kẻ Phá Đá Rỗng Rỗng**; rơi **Chìa Sắt** (cửa boss tầng 3), **Bản vẽ Búa Thợ Rèn** | ngày 5–6 |
| 2-12 | Điểm Nghỉ | **rương thường** (Nấm ×4 + Cánh Dơi ×3), **cửa một chiều** về 2-5 | — |
| 2-13 | Giếng Xuống | cầu thang xuống tầng 3 (không khóa) | — |
| 2-S | Phòng Hồ Sơ | ✦ **Tàn Lửa Móc Xích** + **Lệnh Vael "Tìm Than Gốc"** | cần Mắt Lửa |

### 3.1 Câu đố xe goòng (2-5)

- Một xe goòng trên ray, 2 bẻ ghi (cần gạt) và 1 hàng rào gỗ chắn cửa 2-8.
- Đẩy xe bằng **đòn đánh** (mỗi nhát đẩy 1 đoạn theo hướng đánh; Búa đẩy xa hơn). Bẻ ghi (E) đổi nhánh ray.
- **Giải:** đặt ghi A sang trái, ghi B sang phải, đẩy xe → xe lao vào rào, rào vỡ.
- Sai: xe vào ngõ cụt, tự lăn về chỗ cũ sau 3 s. Không phạt.

### 3.2 Câu đố van hơi (2-10)

- 3 van (I, II, III) và đồng hồ áp có 3 kim. Mỗi van xoay tăng 1 kim và giảm kim bên cạnh.
- Giải khi cả 3 kim ở vạch xanh. Lời giải 🧪: II, I, III, II. Hơi nóng phun ra từ ống khi sai (vùng hơi 1 sát thương, có báo trước 0,8 s), nên có chút áp lực.
- Thưởng: **Chìa Van** (mở rương khóa 2-8).

### 3.3 Đường chính tầng 2

2-1 → 2-2 → 2-3 → 2-4 → 2-7 → 2-9 → 2-12 → 2-11 → 2-13. Không cần kỹ năng.

## 4. Tầng 3 — Lò Vael (12 phòng + 1 bí mật)

> Chủ đề: kiến trúc đá chạm khắc của vương triều Vael, lò lớn đã nguội, tro dày. Quái: tất cả quái Mỏ, đông hơn. Trận boss Quản Đốc Rỗng ở 3-12.

```
 (từ 2-13)
 [3-1]⇵══════[3-2]V═══════[3-3]C═════════[3-4]
   trạm        │             │              │ ┄ Móc Xích (vực)
               │             │              [3-S]✦ Di vật Ysolde
 [3-5]V N ═════╝            [3-6]M Bọ Mẹ Than   (Móc Đèn Khắc Chữ)
   │                          │ → Mảnh Ký Ức Mỏ 2
   │                          │
 [3-7]A ═══════════════════[3-8]P Huy Hiệu Vael
   │                          │
 [3-9]L (chìa từ 3-8)         │
   ┄ Bước Tro                [3-10]C
   │                          │
 [3-11]✦ Mảnh Ký Ức Mỏ 1 ═══[3-12]⊘(Chìa Sắt) BOSS Quản Đốc Rỗng
                                  → thang máy thẳng về 1-1 sau khi thắng
```

| Phòng | Tên | Nội dung | Ghi chú |
|---|---|---|---|
| 3-1 | Sảnh Vael | **trạm thang máy** | — |
| 3-2 | Vỉa Than Gốc Giả | 3 vỉa (sản lượng cao), Bọ Giáp | — |
| 3-3 | Phòng Lương | **rương thường**: Than Hồng ×6 + Rêu ×3 | — |
| 3-4 | Bờ Vực | vực rộng 4 ô, bên kia có móc sắt → 3-S | cần Móc Xích |
| 3-5 | Hang Rêu | rêu, nấm, 1 vỉa | — |
| 3-6 | Ổ Bọ | **mini-boss Bọ Mẹ Than** → **Mảnh Ký Ức Mỏ 2** ✦, Than Hồng ×8 | — |
| 3-7 | Điện Nhỏ | **bàn thờ A**; Khắc Đá Vael II ✦ | — |
| 3-8 | Phòng Huy Hiệu | **Câu đố công tắc theo huy hiệu** (mục 4.1) → **Chìa Đá** | — |
| 3-9 | Kho Lương Thực Vương Triều | **rương khóa** (Chìa Đá): Than Hồng ×12 + **Bùa Đổi Lời** (mỗi chuyến được đổi lại 3 lựa chọn ở bàn thờ 1 lần) 🧪 | qua màn tro có thể vòng nhanh tới 3-11 |
| 3-10 | Hành Lang Gãy | quái đông; biến thể "sập lối" hay nằm ở đây | — |
| 3-11 | Phòng Ngủ Thợ | **Mảnh Ký Ức Mỏ 1** ✦ (chiếc khăn len trẻ con trong tủ) | đường chính đi qua |
| 3-12 | Lò Vael | **cửa khóa Chìa Sắt**, boss **Quản Đốc Rỗng** | không vào được ngày 1 |
| 3-S | Lán Người Lạ | ✦ **Di vật Ysolde: Móc Đèn Khắc Chữ Y** | cần Móc Xích |

> Bảng đồ cốt truyện đầy đủ ở mục 6.

### 4.1 Câu đố huy hiệu Vael (3-8)

- 5 công tắc sàn, mỗi cái khắc một hình: Ngọn Lửa, Búa, Vương Miện, Mắt, Chìa.
- Trên cửa có **huy hiệu Vael**: ngọn lửa nằm trong vương miện, dưới là búa và chìa bắt chéo, không có mắt.
- **Giải:** dẫm 4 công tắc có trong huy hiệu, theo thứ tự từ trên xuống: Vương Miện → Ngọn Lửa → Búa → Chìa. Dẫm Mắt → tất cả bật lên lại, 2 Dơi Tro bay ra.
- Thưởng: **Chìa Đá** (rương 3-9). Khắc Đá Vael II (3-7) mô tả huy hiệu bằng lời, giúp người chưa nhìn kỹ.

### 4.2 Đường chính tầng 3

3-1 → 3-2 → 3-3 → 3-6 (hoặc vòng 3-5 → 3-7) → 3-8 → 3-10 → 3-11 → 3-12.

## 5. Lối tắt

| Lối tắt | Mở bằng | Hiệu quả |
|---|---|---|
| Cửa một chiều 1-8 → 1-2 | đi tới 1-8 rồi đẩy then | về nhanh lối ra tầng 1 |
| Thang máy 2-1 | bật cần gạt khi tới 2-1 lần đầu | bắt đầu chuyến ở tầng 2 |
| Cửa một chiều 2-12 → 2-5 | từ 2-12 | quay nhanh lên trạm 2-1 |
| Thang máy 3-1 | bật cần gạt | bắt đầu chuyến ở tầng 3 |
| Thang máy 3-12 → 1-1 | hạ Quản Đốc | về quán ngay sau boss |
| Màn tro 1-9 → 1-11, 3-9 → 3-11 | Bước Tro | đường ngắn hơn (không bắt buộc) |

## 5b. Chỗ quay lại bằng kỹ năng mở sau

Không nằm trên đường chính. Mỗi chỗ cho một phần thưởng nhỏ để quay lại tầng cũ có ý nghĩa.

| Chỗ | Chướng ngại | Kỹ năng | Thưởng |
|---|---|---|---|
| 1-5 bắc | vách nứt | Nổ Than | phòng bí mật 1-S (Mắt Lửa) |
| 1-9 nam, 3-9 → 3-11 | màn tro | Bước Tro | lối tắt + rương 1-11 |
| 2-4 | khe hở 2 ô lên gờ của Kẻ Ném Đá | Bước Tro | rương nhỏ trên gờ (Than Hồng ×4) |
| 2-6 nam | tường ảo | Mắt Lửa | phòng bí mật 2-S (Móc Xích) |
| 3-10 | công tắc ẩn trên cột | Mắt Lửa | mở hốc tường: Than Hồng ×6 + Sổ Ca trang 4 (`DOC_SHIFT_LOG_4`) |
| 3-4 | vực có vòng móc | Móc Xích | phòng bí mật 3-S (Di vật Ysolde) |
| ~~2-9~~ → **3-R** (C5.3) | rễ khô ở cửa 3-08 → 3-R (rễ cây trên mặt đất đã mọc xuyên xuống mỏ) | Đuốc Gốc | quan tài thợ mỏ có **mẩu thư ký "Y."** (`RELIC_YSOLDE_NOTE`) |
| ~~3-5~~ → **3-P** (C5.3) | hố tro sâu ở cửa 3-09 → 3-P | Cầu Than | rương: Than Hồng ×15 + Rêu ×4 |

> **C5.3 (2026-12-17):** tầng 2 là bản demo chủ dự án sắp chơi nên **không sửa**; hai chỗ quay lại 2-9 và 3-5 dời sang hai hốc mới của tầng 3 (3-R sau 3-08, 3-P sau 3-09), dựng bằng `python3 tools/gen_mine_floors.py 3` (chỉ ghi tầng 3). Phần "1 Lời Thì Thầm hiếm" của hố tro chưa làm (cần cơ chế ở bàn thờ), thay bằng Rêu ×4 🧪.

## 6. Đồ cốt truyện trong Mỏ

Văn bản nháp EN + VI ở [STORY_BIBLE.md](../STORY_BIBLE.md) mục 5.

| Id | Loại | Phòng | Vì sao ở đây |
|---|---|---|---|
| `DOC_SHIFT_LOG_1` | Tài liệu: Sổ Ca trang 1 | 1-8 | gợi ý câu đố đèn + giới thiệu thợ mỏ |
| `DOC_SHIFT_LOG_2` | Sổ Ca trang 2 | rơi từ Đốc Công (1-10) | thợ bắt đầu "quên tên nhau" |
| `DOC_SHIFT_LOG_3` | Sổ Ca trang 3 | 2-9 (Mộ Thợ) | ca cuối, Quản Đốc không cho ai lên |
| `DOC_VAEL_DECREE` | Tài liệu: Lệnh Vael | 2-S | "tìm Than Gốc cho Ngọn Lửa Không Tắt" |
| `DOC_VAEL_CARVING_1` | Khắc đá I | 1-S | Vael thờ lửa, câu khắc bị đục mất tên |
| `DOC_VAEL_CARVING_2` | Khắc đá II | 3-7 | mô tả huy hiệu, câu "lửa giữ tên người" |
| `MEM_MINE_1` | Mảnh Ký Ức | 3-11 | Maren nhỏ ngủ quên ở bếp quán, có người đắp khăn |
| `MEM_MINE_2` | Mảnh Ký Ức | rơi từ Bọ Mẹ Than (3-6) | người phụ nữ dạy Maren nhóm lửa, "thổi nhẹ thôi" |
| `MEM_MINE_3` | Mảnh Ký Ức | rơi từ Quản Đốc (3-12) | đêm có tro lần đầu, ai đó đẩy Maren lên xe đi xa |
| `RELIC_YSOLDE_HOOK` | Di vật Ysolde | 3-S | móc đèn khắc chữ "Y.", giống móc đèn trên cửa quán |
| `DOC_SHIFT_LOG_4` | Sổ Ca trang 4 | 3-10 (Mắt Lửa) | trang cuối, chữ run: "tôi không nhớ tên vợ tôi" |
| `RELIC_YSOLDE_NOTE` | Di vật: mẩu thư ký "Y." | 3-R (Đuốc Gốc, sau demo; C5.3 dời từ 2-9) | Ysolde xin Quản Đốc cho thợ lên nghỉ, ký "Y." |
| `TANLUA_*` | Tàn Lửa (kỹ năng) | xem SKILLS.md | mỗi Tàn Lửa có 1 dòng ký ức ngắn |

## 7. Rừng Tro (tóm tắt, chi tiết ở C5)

> Cùng chuẩn: 3 tầng × 11–12 phòng, cố định, mọc lại theo ngày, Sương Tro + đèn lồng dùng lại.

| Tầng | Chủ đề | Mini-boss | Câu đố | Phòng bí mật | Đồ chính |
|---|---|---|---|---|---|
| 1 Bìa Rừng Cháy | thân cây cháy, đường mòn | Sói Đầu Đàn Mắt Tro → chìa tầng 2 | **thắp đèn lồng theo dấu Ysolde** (dấu khắc chỉ thứ tự) → rương có **Bản vẽ Rìu Tiều Phu** | rễ khô chặn lối → **Đuốc Gốc** | Tài liệu: Biên bản đốt rừng |
| 2 Đầm Nhựa | đầm nhựa cây, rễ trồi | Gốc Rễ Cổ Thụ → Chìa cửa boss | **đổi dòng nhựa** (bịt/mở rễ để nhựa chảy vào khuôn) | qua đầm bằng **Cầu Than** | Di vật Ysolde: Đèn Lồng Vỡ |
| 3 Lõi Rừng | cây cổ thụ, sương dày | Mẹ Đốm Tro | **ánh trăng qua tán lá** (chặt cành để ánh sáng chiếu vào đá) | vực qua **Móc Xích** | Mảnh Ký Ức Rừng 1–3; boss **Lão Gạc Tro** |

- Lối tắt: cầu treo (một chiều), thang dây, trạm "lửa trại" thay cho thang máy.
- Phòng Mỏ cũ cũng có chỗ chỉ Đuốc Gốc / Cầu Than (mở ở rừng) mới vào được, để quay lại Mỏ có việc làm (xem SKILLS.md mục 4).

### 7.1 Bản đồ rừng đã dựng (C5.1, 2026-12-17)

Sinh bằng `tools/gen_forest_floors.py`. `==` / `||` mở, `>>` một chiều (cầu treo/thang dây, đi từ phòng ghi trước), `XX` cổng chìa, `~~` chướng ngại kỹ năng.

```
forest floor 1: 13 rooms
[R1-01]==[R1-02]==[R1-03]==[R1-04]
  ||      ||              ||
[R1-05]  [R1-06]==[R1-07]==[R1-08]
  >>              ||
[R1-11]==[R1-10]==[R1-09]
  ~~      XX
[R1-S]  [R1-12]

forest floor 2: 13 rooms
[R2-01]==[R2-02]==[R2-03]
  ||      ||      ||
[R2-04]  [R2-05]==[R2-06]~~[R2-S]
  >>      ||      ||
[R2-11]==[R2-07]  [R2-08]==[R2-09]
                  ||
                [R2-10]==[R2-12]

forest floor 3: 12 rooms
[R3-01]==[R3-02]==[R3-03]~~[R3-S]
  ||      ||      ||
[R3-04]  [R3-05]  [R3-06]
  >>      ||      ||
[R3-10]==[R3-09]==[R3-08]
                  ||
                [R3-11]
                  XX
                [R3-12]
```

| Tầng | Lối chính | Chìa / cổng | Câu đố → thưởng | Bí mật (kỹ năng) | Lối tắt |
|---|---|---|---|---|---|
| 1 | R1-01 → 02 → 06 → 07 → 09 → 10 → 12 | Sói Đầu Đàn (R1-10) → Chìa Vỏ Tro → cổng R1-12 | đèn lồng R1-04 → rương Bản vẽ Rìu | R1-S sau rễ khô (Đuốc Gốc): Biên bản đốt rừng | cầu treo R1-11 → R1-05 |
| 2 | R2-01 → 02 → 03 → 06 → 08 → 10 → 12 | Gốc Rễ Cổ Thụ (R2-10) → Chìa Gạc (cửa boss tầng 3) | dòng nhựa R2-04 → cuộn Thịt Sói Nướng Nhựa | R2-S qua đầm (Cầu Than): Đèn Lồng Vỡ của Ysolde | thang dây R2-11 → R2-04 |
| 3 | R3-01 → 02 → 03 → 06 → 08 → 11 → 12 | Chìa Gạc mở cửa R3-12 (Lão Gạc Tro) | ánh trăng R3-04 → Mảnh Ký Ức Rừng 3 | R3-S qua vực (Móc Xích): Lời thề người giữ rừng | thang dây R3-10 → R3-04 |

Mảnh Ký Ức Rừng 1 nằm ở R3-03, Mảnh 2 rơi từ Mẹ Đốm Tro (R3-06). Lửa trại ở phòng đầu mỗi tầng.

## 8. Ghi chú kỹ thuật

- Mỗi phòng là một scene `.tscn` vẽ tay (`scenes/dungeon/mine/floor_1/room_1_04.tscn`…), có `RoomData` (id, cửa nối, nhóm quái, danh sách biến thể). Tầng là một `FloorData` liệt kê phòng và cửa. Bỏ ghép ngẫu nhiên.
- Trạng thái lâu dài (`GameState.world_flags`): rương đã mở, câu đố đã giải, cửa một chiều, trạm thang máy, tường vỡ, đồ cốt truyện đã nhặt. Lưu trong save theo id chuỗi.
- Phòng chưa tới không tải. Đi qua cửa = đổi phòng (giữ cách chuyển phòng hiện có của `RoomDungeon`).
- Bản đồ nhỏ (minimap) phòng đã thăm: đề xuất cho C2, đơn giản (ô vuông + đường nối).

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-11 | 0.1 | C0: 3 tầng Mỏ (37 phòng + 3 bí mật), câu đố, lối tắt, mọc lại, biến thể, đồ cốt truyện; tóm tắt Rừng Tro |
| 2026-12-12 | 0.2 | C2 làm xong: vị trí lưới chỉnh lại để mọi phòng kề nối đúng (sơ đồ thật ở báo cáo C2 và `tools/gen_mine_floors.py`); phòng 24×16 ô; mini-boss tạm; biến thể chỉ sập lối/tổ dơi/vỉa lộ; các điểm "quay lại" (gờ 2-4, hố tro 3-5, công tắc ẩn 3-10, rễ 2-9) để C4; tầng 1 thêm 3 vỉa giữ nhịp kinh tế |
| 2026-12-17 | 0.3 | C5.1: mục 7.1 bản đồ rừng đã dựng. C5.3: chỗ quay lại 2-9 (rễ khô) và 3-5 (hố tro) dời sang hốc 3-R và 3-P của tầng 3 vì không sửa demo (tầng 1–2) |
