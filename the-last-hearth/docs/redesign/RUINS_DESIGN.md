# NAMES IN THE ASH — Thiết kế khu 3: Tàn Tích (bản nháp)

> Trạng thái: **ĐÃ CODE ở lô C6 (2026-12-24), ✅ DUYỆT 2026-12-24 (581aaba).** Chỗ làm khác bản thiết kế ghi ở DECISION_LOG (C6.1–C6.6). Viết 2026-12-18. 12 câu hỏi ở mục 10 **✅ ĐÃ CHỐT** bởi chủ dự án ngày 2026-12-23 (cột "Đã chốt"). Mọi con số là 🧪.
> Theo chuẩn của [MINE_LEVEL_DESIGN.md](MINE_LEVEL_DESIGN.md) (Mỏ) và mục 7.1 của file đó (Rừng Tro). Liên quan: [BOSSES.md](BOSSES.md) (nguyên tắc boss), [SKILLS.md](SKILLS.md) (chướng ngại theo kỹ năng), [WEAPONS.md](WEAPONS.md), [UNLOCKS.md](UNLOCKS.md), [STORY_BIBLE.md](../STORY_BIBLE.md) mục 0 và mục 5.

## 0. Tóm tắt một trang

- **Tàn Tích Vael**: kinh đô cũ của vương triều Vael, nơi **Hội Người Giữ Lửa** làm nghi lễ thắp **Ngọn Lửa Không Tắt** bằng **Than Gốc** đào từ Mỏ. Nghi lễ đi sai: lửa không giữ ký ức mà **nuốt** ký ức của những người dự lễ. Thứ còn lại sau khi lửa nuốt hết là **Tro Lặng**.
- 3 tầng đi từ ngoài vào trong, cũng là đi ngược thời gian tới đêm nghi lễ:
  1. **Đường Rước Lửa**: phố chính và cổng thành. Dân kinh đô đứng hai bên đường rước, đã thành Kẻ Rỗng.
  2. **Sảnh Hội**: trụ sở và thư viện của Hội. Nơi ghi tên mọi người giữ lửa; tro đã xóa gần hết.
  3. **Đền Không Tắt**: vòng nghi lễ, nơi lửa nuốt người. Boss **Chủ Lễ Rỗng** vẫn lặp lại nghi lễ.
- Sau boss: **Đường Than Gốc**, một đường hầm ấm dần, kết thúc ở một bức tường đá ấm có dấu móc đèn của quán. Đây là **mặt bên kia của tầng hầm quán**. Khu 4 (Tầng Hầm) mở từ trong quán, không từ Tàn Tích (đề xuất, câu hỏi Q10).
- Cách kể giữ luật mục 0: chỉ gợi. **Không ai nói "bà ngoại"**, tên Ysolde không viết đầy đủ ở đâu ngoài chữ ký thư (câu hỏi Q4).
- Khu này dạy một ý mới: **ghi nhớ**. Câu đố và boss cuối đều xoay quanh việc nhớ đúng tên, đúng thứ tự. Tro làm quên, lửa giúp nhớ.

## 1. Quy ước chung

Giữ nguyên mục 1 của [MINE_LEVEL_DESIGN.md](MINE_LEVEL_DESIGN.md): đồ cốt truyện, chìa, bản vẽ, Tàn Lửa không mất khi chết. Quái và tài nguyên mọc lại theo ngày. Rương, câu đố, lối tắt giữ trạng thái. Mỗi ngày có 0–1 biến thể nhỏ, không chặn đường chính. Mỗi tầng có 1 bàn thờ Lời Thì Thầm.

### 1.1 Mở khu

- **Đề xuất:** Tàn Tích hiện trên bảng bản đồ sau khi **hạ Lão Gạc Tro** và Ngọn Lửa đạt **cấp 7** (Q1). Trước đó khu ẩn hẳn (luật [UNLOCKS.md](UNLOCKS.md)).
- Lần đầu mở: lá thư `LETTER_RUINS_OPEN` (chưa ký) rơi ra từ khe lò sưởi khi lửa lên cấp 7: "Kinh đô vẫn còn đó, dưới tro. Đừng đọc to những cái tên cô thấy trên tường."
- Chỉ có ở **bản đầy đủ**. Bản xuất `demo` không bao giờ thấy khu này.

### 1.2 Kích thước và nhịp

- Phòng 24 × 16 ô như Mỏ và Rừng đã dựng (`FixedDungeon`). Phòng đôi cho boss và sảnh lớn.
- 3 tầng × 12–13 phòng + 1 phòng bí mật mỗi tầng. Một lượt đi hết tầng khoảng **6–8 phút** 🧪 (dài hơn Mỏ vì câu đố nhiều chữ hơn).
- Trạm nghỉ thay thang máy / lửa trại: **Đèn Rước** (cột đèn đường rước). Thắp lần đầu thì mở điểm bắt đầu chuyến ở tầng đó.

### 1.3 Ký hiệu bản đồ

Dùng ký hiệu lưới của Rừng (mục 7.1 MINE_LEVEL_DESIGN), để sinh bằng script như `tools/gen_forest_floors.py`:
`==` / `||` lối mở · `>>` một chiều (trên sơ đồ đặt giữa hai phòng; hướng ghi ở dòng "Lối tắt" dưới mỗi sơ đồ) · `XX` cổng cần chìa · `~~` chướng ngại cần kỹ năng.

### 1.4 Quái thường của Tàn Tích (đề xuất)

Placeholder đọc được, chưa làm art (giữ quyết định 2026-12-11).

| Quái | Hành vi | Đọc đòn | Vũ khí hợp |
|---|---|---|---|
| **Dân Phố Rỗng** | đi thành hàng như đoàn rước, đánh khi Maren cắt ngang hàng; yếu, đông | cúi đầu rồi vung tay | Rìu (xoay), Búa (Nện Đất) |
| **Lính Gác Khiên** | **giáp trước mặt** (khiên), chỉ quay chậm; đâm giáo 2 nhát | giáo lùi lại, vạch đỏ thẳng | Cuốc (Bổ Giáp), Dao (đâm sau lưng) |
| **Đèn Rước Bay** | bay lơ lửng, nhỏ giọt lửa thành vũng 3 s | đèn rung, giọt rơi có bóng trước | Dao ném; Đuốc Gốc làm nó quay đầu như Dơi Tro |
| **Kẻ Chép Nhỏ** | đứng xa vẽ **ký tự tro** trên sàn, ký tự nổ sau 1 s | ký tự sáng dần | áp sát bằng Bước Tro / Móc Xích |
| **Tượng Canh** | đứng yên khi Maren **nhắm về phía nó**, trượt lại gần khi Maren quay đi; chỉ đau khi đang di chuyển | tiếng đá cọ sàn | mọi vũ khí; dạy "nhìn" bằng hướng nhắm |

Tượng Canh là quái mới duy nhất cần cơ chế lạ (đọc hướng nhắm của Maren, dùng `get_aim_position()` có sẵn). Nếu thấy rối, bỏ được mà không ảnh hưởng gì khác.

## 2. Tầng 1 — Đường Rước Lửa (13 phòng + 1 bí mật)

> Chủ đề: đại lộ lát đá phủ tro, nhà hai bên sập mái, cờ Vael rách, tượng người cầm đuốc dọc đường. Quái: Dân Phố Rỗng, Lính Gác Khiên, Đèn Rước Bay. Học: đọc hướng tượng, giáp trước mặt.

```
[T1-01]==[T1-02]==[T1-03]==[T1-04]~~[T1-S]
  ||       ||               ||
[T1-05]  [T1-06]==[T1-07]==[T1-08]
  >>                         ||
[T1-09]==[T1-10]==[T1-11]==[T1-12]
            XX
          [T1-13]
```

Lối tắt: `T1-09 >> T1-05` (cửa sau nhà thờ nhỏ, chỉ mở từ T1-09).

| Phòng | Tên | Nội dung | Ghi chú |
|---|---|---|---|
| T1-01 | Cổng Thành Sập | điểm vào, **Đèn Rước** (trạm), bảng tin cũ | lần đầu: Maren nói một câu về tro dày như tuyết |
| T1-02 | Đầu Đường Rước | 2 hàng Dân Phố Rỗng đứng yên hai bên, chỉ đánh khi bị chạm | dạy "đi giữa đường" |
| T1-03 | Chợ Tro | 3 Đèn Rước Bay, **rương thường** (Than Hồng ×4) | — |
| T1-04 | Quảng Trường Tượng | **Câu đố Tượng Hướng Lửa** (mục 2.1) → **Bản vẽ** (Q3) hoặc cuộn công thức | vực phía đông có vòng móc → T1-S |
| T1-05 | Nhà Thờ Nhỏ | **rương thường** (cuộn công thức món mới, Q8), cửa sau khóa từ T1-09 | — |
| T1-06 | Phố Thợ Đèn | **bàn thờ Lời Thì Thầm**, 2 Lính Gác Khiên | dạy Bổ Giáp lên khiên |
| T1-07 | Hẻm Treo Cờ | 4 Dân Phố, 1 Tượng Canh | lần đầu gặp Tượng Canh: câu gợi ý "Nó chỉ đi khi mình không nhìn." |
| T1-08 | Nhà Bếp Công | **Bản tin Hội** ✦ (`DOC_RUINS_PROCLAMATION`), nồi lớn nguội | tài liệu đầu: thông báo đêm nghi lễ |
| T1-09 | Sân Sau | **rương khóa** (Chìa Đồng của Hội, rơi từ T1-04 nếu câu đố giải đúng lần đầu), cửa một chiều về T1-05 | — |
| T1-10 | Doanh Trại | 3 Lính Gác Khiên + 1 Tượng Canh | phòng khó nhất trước mini-boss |
| T1-11 | Lầu Cổng Trong | **Đèn Rước** phụ chưa thắp (thắp được sau khi hạ mini-boss) | — |
| T1-12 | Sân Duyệt Binh | **mini-boss Đội Trưởng Cấm Vệ Rỗng** (mục 6.1) | rơi **Ấn Hội** (mở cổng T1-13 và các cửa ấn ở Mỏ/Rừng, mục 7) |
| T1-13 | Cổng Trong | **cổng ⊘ Ấn Hội** → cầu thang xuống tầng 2 | — |
| T1-S | Nhà Người Thắp Đèn | qua vực bằng **Móc Xích**: ✦ `RELIC_RUINS_LAMPHOOK` (móc đèn cùng kiểu móc trên cửa quán, mới hơn móc ở Mỏ 3-S) | dấu Ysolde 1 |

### 2.1 Câu đố tầng 1 — Tượng Hướng Lửa (T1-04)

- 4 tượng người cầm đuốc trên bệ xoay (bấm E để xoay 90°). Giữa quảng trường có một **lò đá tắt**.
- Khắc ở chân lò: "Người giữ lửa không bao giờ quay lưng với lửa." Ba tượng đang quay lưng.
- **Giải:** xoay cả 4 tượng mặt về lò. Khi đúng, lò bén lửa nhỏ, hộp đá dưới lò mở.
- **Lớp hai (lần đầu không bắt buộc):** một tượng có tay chỉ lệch. Mắt Lửa hiện chữ mờ "Trừ người đã quên tên mình". Xoay tượng đó quay ra ngoài thì mở thêm ngăn có **Chìa Đồng của Hội** (rương T1-09).
- Sai không phạt, chỉ có tiếng đá cọ và tro rơi. Trạng thái tượng lưu theo id.

### 2.2 Đường chính tầng 1

T1-01 → T1-02 → T1-06 → T1-07 → T1-08 → T1-12 → T1-11 → T1-10 → T1-13. Không cần kỹ năng nào. Câu đố T1-04 không bắt buộc.

## 3. Tầng 2 — Sảnh Hội Người Giữ Lửa (13 phòng + 1 bí mật)

> Chủ đề: hành lang đá có lò sưởi ở mỗi phòng (đều tắt), giá sách cháy dở, bàn ăn dài của Hội, tấm bia khắc tên. Quái: Kẻ Chép Nhỏ, Tượng Canh, Lính Gác Khiên, Đèn Rước Bay. Học: đọc chữ, nhớ tên.

```
[T2-01]==[T2-02]==[T2-03]
  ||       ||       ||
[T2-04]  [T2-05]==[T2-06]==[T2-07]
  >>       ||                ||
[T2-08]==[T2-09]  [T2-10]==[T2-11]
            ~~      ||
          [T2-S]  [T2-12]
                    ||
                  [T2-13]
```

Lối tắt: `T2-08 >> T2-04` (thang sách trượt, chỉ hạ từ T2-08).

| Phòng | Tên | Nội dung | Ghi chú |
|---|---|---|---|
| T2-01 | Tiền Sảnh | **Đèn Rước** (trạm), lò sưởi lớn tắt | Maren: "Ở đây lò nào cũng có người canh. Giờ thì không còn ai." |
| T2-02 | Hành Lang Chân Dung | khung tranh trống (tro phủ mặt), 3 Kẻ Chép Nhỏ | môi trường kể chuyện: mặt người bị xóa |
| T2-03 | Phòng Ăn Dài | **rương thường** (Than Hồng ×5 + nguyên liệu Tàn Tích, Q8), 4 Dân Phố ngồi bàn | — |
| T2-04 | Bia Tên | **Câu đố Sổ Tên** (mục 3.1) → ✦ `DOC_HEARTHKEEPER_ROSTER` | dấu Ysolde 2 |
| T2-05 | Thư Viện Cháy | **bàn thờ Lời Thì Thầm**, giá sách đổ thành mê cung nhỏ | — |
| T2-06 | Phòng Học Trò | giường nhỏ, bảng tập viết, **Mảnh Ký Ức Tàn Tích 1** ✦ (`MEM_RUINS_1`) | — |
| T2-07 | Phòng Gương | **Câu đố Gương Lửa** (mục 3.2) → mở cửa đá xuống T2-11 | bắt buộc trên đường chính |
| T2-08 | Kho Lưu Trữ | **rương khóa** (chìa từ T2-07), 2 Tượng Canh | — |
| T2-09 | Phòng Niêm Phong | tường ảo phía nam (Mắt Lửa) → T2-S | — |
| T2-10 | Hành Lang Ấn | 2 Lính Gác Khiên, 2 Đèn Rước Bay | — |
| T2-11 | Sảnh Phán Xét | 4 Kẻ Chép Nhỏ quanh bục | — |
| T2-12 | Phòng Chép Sổ | **mini-boss Kẻ Chép Tên** (mục 6.2) | rơi **Chìa Đền** (cửa boss tầng 3) + Tài liệu `DOC_SCRIBE_LAST_PAGE` |
| T2-13 | Cầu Thang Đền | cầu thang xuống tầng 3 | — |
| T2-S | Tủ Học Trò | qua tường ảo (Mắt Lửa): ✦ `RELIC_RUINS_BADGE` (huy hiệu học trò của Hội, mặt sau khắc "Y.", Q4) | dấu Ysolde 3 |

### 3.1 Câu đố tầng 2 — Sổ Tên (T2-04)

- Tấm bia lớn khắc 6 dòng tên người giữ lửa. Tro đã xóa **chữ đầu** của mỗi tên. 6 viên đá chữ rơi dưới sàn.
- Gợi ý ở 3 nơi trên tầng (nhớ, không phải đoán): chân dung T2-02 (Mắt Lửa hiện chữ ký), sổ điểm danh ở T2-03, bảng tập viết ở T2-06.
- **Giải:** đặt đúng 6 viên đá vào 6 dòng. Mỗi dòng đúng thì dòng đó sáng ấm và một giọng nói rất nhỏ gọi tên (sfx thì thầm).
- Sai: viên đá rơi ra, có tiếng tro sụt. Không phạt.
- Thưởng: hộp đá mở, ✦ `DOC_HEARTHKEEPER_ROSTER` (danh sách đầy đủ, mục 8).
- Dòng thứ 6 **không có viên đá nào khớp**: chữ đầu là "Y" nhưng viên "Y" không có ở đâu trên tầng. Viên đó nằm trong tủ ở T2-S. Câu đố vẫn tính là giải với 5 dòng; dòng thứ 6 chỉ sáng nếu mang huy hiệu từ T2-S về. Đây là gợi ý quan trọng nhất của khu, không bắt buộc.

### 3.2 Câu đố tầng 2 — Gương Lửa (T2-07)

- Một lò sưởi còn tàn đỏ ở góc. 4 gương đồng trên giá xoay (bấm E xoay 45°). Cửa đá có một con mắt đá.
- **Giải:** xoay gương để tia lửa từ lò đi tới mắt đá. Tia lửa là một vạch cam sáng rõ, có viền khi bật "giảm chớp" (P3).
- Đuốc Gốc ném vào gương cũng tạo tia (cách thứ hai cho người đã có Đuốc Gốc, nhanh hơn).
- Thưởng: cửa đá mở xuống T2-11 + **Chìa Kho** (rương T2-08).

### 3.3 Đường chính tầng 2

T2-01 → T2-02 → T2-03 → T2-06 → T2-07 → T2-11 → T2-10 → T2-12 → T2-13. Không cần kỹ năng. Sổ Tên (T2-04) không bắt buộc.

## 4. Tầng 3 — Đền Không Tắt (12 phòng + 1 bí mật)

> Chủ đề: đá đen bóng như bị nung, vòng tròn nghi lễ khắc trên sàn, bốn lò đá lớn, trần cao có lỗ thông. Tro rơi liên tục, không có lửa nào sinh ra nó (nối `LETTER_HEARTH_4`). Quái: đủ 5 loại, đông hơn.

```
[T3-01]==[T3-02]==[T3-03]~~[T3-S]
  ||       ||       ||
[T3-04]  [T3-05]  [T3-06]
  >>       ||       ||
[T3-09]==[T3-08]==[T3-07]
            ||
          [T3-10]
            XX
          [T3-11]
            ||
          [T3-12]
```

Lối tắt: `T3-09 >> T3-04` (bậc đá sập xuống thành dốc), Đèn Rước ở T3-10 (mở khi tới lần đầu, ngay trước cửa boss).

| Phòng | Tên | Nội dung | Ghi chú |
|---|---|---|---|
| T3-01 | Bậc Đền | **Đèn Rước** (trạm) | tro rơi dày, sương nhẹ như Rừng |
| T3-02 | Hành Lang Lò | 4 lò đá nhỏ tắt, 3 Lính Gác Khiên | — |
| T3-03 | Phòng Áo Lễ | **rương thường**, áo choàng Hội treo hàng loạt | hố tro sâu phía đông (Cầu Than) → T3-S |
| T3-04 | Vòng Tập Lễ | **Câu đố Bài Đếm** (mục 4.1) → **Mảnh Ký Ức Tàn Tích 2** (`MEM_RUINS_2`) | dạy trước cơ chế pha 3 của boss |
| T3-05 | Sảnh Than Gốc | **bàn thờ Lời Thì Thầm**, một khối Than Gốc vỡ (không lấy được, chỉ đọc) | — |
| T3-06 | Phòng Đuốc Lớn | **mini-boss Người Rước Đuốc** (mục 6.3) | rơi Tài liệu `DOC_RITE_ORDER` (thứ tự nghi lễ) |
| T3-07 | Phòng Thay Áo | 2 Tượng Canh, 2 Kẻ Chép Nhỏ | — |
| T3-08 | Hành Lang Tên | tường khắc tên **bị cào nát**, 6 Dân Phố quỳ | môi trường: "người dự lễ" |
| T3-09 | Giếng Lạnh | giếng sâu tỏa khí lạnh, **rương khóa** (Chìa Đền phụ, rơi từ T3-04) | — |
| T3-10 | Tiền Điện | **Đèn Rước**, câu thoại Maren trước cửa boss | — |
| T3-11 | Vòng Không Tắt | **boss Chủ Lễ Rỗng** (mục 5), cửa ⊘ **Chìa Đền** (từ T2-12) | phòng đôi |
| T3-12 | Đường Than Gốc | đường hầm ấm dần, kết thúc ở bức tường đá ấm (mục 9) | mở sau khi hạ boss |
| T3-S | Lò Riêng | qua hố tro (Cầu Than): ✦ `LETTER_RUINS_Y` (thư ký "— Y.") | dấu Ysolde 4 |

### 4.1 Câu đố tầng 3 — Bài Đếm (T3-04)

- 4 cột đá quanh một vòng tròn, mỗi cột khắc một biểu tượng (than, lá, giọt nhựa, ngọn lửa). Có một cái nôi đá nhỏ ở giữa (lạ, đặt ở đền).
- Trên nôi khắc một bài đồng dao 4 câu. Mỗi câu nhắc một thứ: "than đen cho đêm dài, lá khô cho ngày ngắn, nhựa đặc cho người đi, lửa nhỏ cho người ở."
- **Giải:** đánh vào 4 cột theo thứ tự bài đồng dao. Cột đúng sáng và kêu một nốt riêng (4 nốt khác nhau, để người khó nhìn màu vẫn giải được bằng âm).
- Đúng: ✦ `MEM_RUINS_2` (Maren nhớ ra bài đồng dao này, mục 8).
- Ý đồ: bài đồng dao là **thứ tự nghi lễ** được biến thành bài hát ru trẻ con. Pha 3 của boss dùng đúng 4 biểu tượng này (mục 5.4). Người chơi đã giải T3-04 sẽ "nhớ" trước. Người chưa giải vẫn thắng được vì boss tự hiện thứ tự.

### 4.2 Đường chính tầng 3

T3-01 → T3-02 → T3-03 → T3-06 → T3-07 → T3-08 → T3-10 → T3-11 → T3-12. Không cần kỹ năng.

## 5. Boss cuối — Chủ Lễ Rỗng

> Người đứng đầu Hội đêm nghi lễ. Ông thắp Ngọn Lửa Không Tắt, lửa nuốt tên ông đầu tiên. Ông vẫn đi vòng quanh bốn lò, vẫn đọc lời lễ, không còn biết để làm gì. Đúng mô hình Kẻ Rỗng: lặp lại thói quen cuối cùng.

- Phòng đôi T3-11: vòng tròn nghi lễ ở giữa, **4 lò đá** ở 4 hướng (than / lá / nhựa / lửa), 4 cột tên ở 4 góc.
- Máu đề xuất **340** 🧪 (Quản Đốc 300, Lão Gạc 290; khu sau nên dài hơn một chút, Q7). Đổi pha ở 70 % và 35 %.
- Tuân thủ mọi nguyên tắc [BOSSES.md](BOSSES.md) mục 1: vòng lặp chỉ cho hiệu ứng tạm, đòn thật có **tia lóe 0,35 s + tiếng "đinh"**, đòn giả **không lóe, không "đinh"**, đổi pha 2 s bất tử + đẩy Maren ra + một câu thoại, **không rung màn hình**, vạch pha trên thanh máu, biểu tượng cơ chế + đồng hồ chu kỳ dưới thanh máu. Triệu hồi trồi lên cách Maren 80–120 px và săn ngay (luật BUG-015).
- Lần đầu vào mỗi pha (mỗi save), Maren nói một câu gợi ý cơ chế, như Quản Đốc.

### 5.1 Đòn dùng chung (cả 3 pha)

| Đòn | Hình | Sát thương | Ghi chú |
|---|---|---|---|
| **Gậy Lễ** combo 3 nhát | quét ngang, quét ngược, đập thẳng; vạch đỏ hình quạt | 1 / 1 / 2 | nhịp cố định để học |
| **Bước Lễ** | lùi 1 bước rồi lướt tới 64 px | 1 | |
| **Rắc Tro** | vung tay áo, 3 vệt tro trên sàn, nổ sau 0,8 s | 1 mỗi vệt | |
| **Giả: Giơ Gậy** | cùng tư thế đầu combo, **không lóe**, khựng 0,4 s | — | rồi Bước Lễ hoặc combo thật |

### 5.2 Pha 1 (100–70 %) — Thắp Bốn Lò

- **Vòng lặp (chu kỳ ~22 s):** Chủ Lễ đi tới lần lượt từng lò và **đọc lễ 2 s** để thắp (thanh đọc lễ nhỏ trên đầu, lò sáng dần). Mỗi lò thắp xong cho ông thêm một thứ trong chu kỳ đó:
  1 lò: bước chân để lại vệt lửa 2 s · 2 lò: đi nhanh hơn · 3 lò: Gậy Lễ có thêm nhát 4 (vòng lửa) · 4 lò: **Lửa Nuốt** (vòng lửa lớn lan từ tâm, phải đứng ngoài hoặc lăn qua đúng lúc).
- **Cửa sổ:** đánh vào ông **lúc đang đọc lễ** (3 nhát, hoặc 1 Bổ Giáp, hoặc Búa tụ cấp 2) thì ngắt: lò đó tắt, ông loạng choạng 1 s. **Ngắt đủ 2 lần trong một chu kỳ** → ông **quỳ 4 s** (không giáp, nhận thêm sát thương).
- Lò đã thắp có thể **dập**: đánh vào lò 2 nhát hoặc Nổ Than (lò tắt, Maren nhận +10 Hơi Ấm).
- **Thất bại** (để đủ 4 lò): Lửa Nuốt, rồi 4 lò tự tắt, chu kỳ mới. Không giữ gì sang chu kỳ sau.
- Câu gợi ý lần đầu (Maren): "Ông ta cần cả bốn ngọn lửa. Đừng để ông đọc xong."

### 5.3 Pha 2 (70–35 %) — Tro Nuốt Tên

- Chuyển pha: ông dập cả 4 lò bằng tay, phòng tối đi, tro rơi dày.
- **Vòng lặp (chu kỳ ~18 s):** ông **thổi tro** thành một đợt sóng xám chậm qua phòng. Bị sóng chạm thì Maren nhận một **Dấu Tro** (biểu tượng xám nhỏ trên đầu, tối đa 3). Đủ 3 Dấu Tro thì **một ô kỹ năng bị "quên" 3 s** (có báo trước 1 s) (ô xám đi, có viền tro, tiếng thì thầm). Đứng trong vòng sáng của **lò đang cháy** 1 s xóa hết Dấu Tro.
- **Cửa sổ:** mỗi chu kỳ ông **thắp lại 1 lò ngẫu nhiên** để tự sưởi (lò lóe sáng, có vạch chấm từ ông tới lò). Đánh ông trong lúc ông sưởi (đứng trong vòng sáng lò, 3 s) thì ông **bị chính lửa đó đốt**: choáng 2,5 s và lò tắt. Bỏ lỡ: ông hồi 4 % máu (không vượt vạch pha).
- Gọi **2 Người Giữ Lửa Rỗng** (áo choàng, đánh như Lính Gác không khiên) mỗi 20 s, trồi cách Maren 80–120 px.
- Đòn mới: **Gậy Lễ 4 nhát** (thêm nhát đập xoay), **Bước Lễ đôi** (nhắm lại giữa 2 lần).
- Đòn giả mới: **giả thổi tro**: hít vào, ngực phồng, không lóe, rồi đánh Gậy Lễ thật.
- Câu gợi ý lần đầu: "Tro làm mình quên. Đứng gần lửa thì nhớ lại."
- Ghi chú công bằng: **✅ chốt 2026-12-23 (Q5): ô bị quên chỉ 3 s, mỗi lần chỉ 1 ô, có báo trước** (Dấu Tro thứ 3 nhấp nháy trên đầu + ô sắp bị quên rung viền xám 1 s trước khi tắt); luôn có ít nhất 1 lò sáng trong phòng để xóa dấu.

### 5.4 Pha 3 (35–0 %) — Ngọn Lửa Không Tắt

- Chuyển pha: ông bước vào giữa vòng tròn, một **cột lửa trắng** bốc lên từ chỗ ông đứng. Từ đây ông **là** ngọn lửa: đi chậm, kéo nhẹ Maren về phía tâm (lực kéo nhỏ, chạy ngược thắng được).
- **Vòng lặp (chu kỳ ~20 s):** ông **đọc lời lễ**. 4 cột tên ở 4 góc **sáng lần lượt theo một thứ tự** (mỗi cột sáng 0,6 s, kèm đúng nốt nhạc của câu đố T3-04, biểu tượng than / lá / nhựa / lửa). Thứ tự đổi mỗi chu kỳ.
- **Cửa sổ:** sau khi đọc xong, Maren có **6 s** để đánh 4 cột **theo đúng thứ tự vừa sáng** ("gọi lại tên"). Đúng hết: cột lửa vỡ, ông **ngã ra khỏi vòng, choáng 5 s, mất giáp** (cửa sổ sát thương lớn nhất trận).
- **Sai một cột hoặc hết giờ:** 4 cột tắt, ông phát **Sóng Quên** (vòng tro lan rộng, 2 sát thương, đẩy lùi). Chu kỳ mới.
- Trong lúc đọc lễ ông vẫn đánh (Rắc Tro, Bước Lễ) để Maren phải vừa né vừa nhìn.
- Đòn giả mới: **giả đọc lễ**: cột đầu tiên sáng mờ **không có nốt nhạc**, rồi ông lao tới (Bước Lễ đôi). Cột thật luôn có nốt nhạc.
- Câu gợi ý lần đầu: "Bài đồng dao... than, lá, nhựa, lửa. Mình phải gọi lại theo đúng thứ tự ông ta đọc."
- **Trợ năng:** bật "giảm chớp" (P3) thì cột sáng bằng **viền dày** thay vì bừng sáng. Mỗi cột có nốt riêng nên giải được bằng tai. Đề xuất thêm một số thứ tự nhỏ (1–4) hiện trên cột khi bật "Gợi ý" trong Cài đặt (Q6).

### 5.5 Rơi khi hạ lần đầu

- ✦ **Mảnh Ký Ức Tàn Tích 3** (`MEM_RUINS_3`).
- **Than Gốc Vỡ** (đồ cốt truyện, không dùng được; Q9 nếu muốn dùng làm nguyên liệu lửa cấp 8).
- Mở **T3-12 Đường Than Gốc**.
- Tàn Lửa thức tỉnh (mục 7.2) cho kỹ năng đang gắn ở ô Phép (đề xuất, Q2).

## 6. Mini-boss (3, mỗi con 2 pha)

Chuẩn như mini-boss Mỏ/Rừng sau chơi thử C3: vòng lặp ngắn 1 cửa sổ, **pha 2 ở 50 % (gầm + bất tử 1 s)** có đòn mới, **ít nhất 1 đòn giả không lóe**, mọc lại các ngày sau với 70 % máu và chỉ rơi tài nguyên.

| Tầng | Mini-boss (phòng) | Máu 🧪 | Chiêu riêng | Vòng lặp (dạy bằng hình) | Pha 2 ở 50 % | Đòn giả (không lóe) | Vũ khí hợp | Rơi lần đầu |
|---|---|---|---|---|---|---|---|---|
| 1 | **Đội Trưởng Cấm Vệ Rỗng** (T1-12) | 90 | khiên tháp trước mặt (giáp hướng trước), giáo đâm 3 nhát | chu kỳ 11 s: **Húc Khiên** lao thẳng 96 px (vạch đỏ dài). Húc trượt vào cột/tường → khiên **cắm vào đá 2,5 s**, có dấu "!" vàng trên khiên. Bổ Giáp vào khiên hoặc đánh sau lưng → khiên vỡ, choáng 3 s, mất giáp tới chu kỳ sau. Trượt: ông rút khiên, đâm giáo 3 nhát liền | gọi 2 Lính Gác Khiên dàn hàng ngang (**Tường Khiên**) mỗi 16 s; Húc Khiên 2 lần liền (nhắm lại) | giơ khiên lấy đà, không lóe, khựng, rồi đâm giáo thật từ bên | Cuốc (Bổ Giáp), Dao (sau lưng) | **Ấn Hội** (cổng T1-13 + cửa ấn Mỏ/Rừng), Than Hồng ×6 |
| 2 | **Kẻ Chép Tên** (T2-12) | 110 | bay lơ lửng, viết **ký tự tro** trên sàn (nổ sau 1 s, 2 sát thương); trúng Maren thì **xóa** 10 Hơi Ấm | chu kỳ 12 s: hắn **chép lại** một ký tự lớn quanh mình, đứng yên đọc 3 s, **cuốn sổ** trong tay sáng. Đánh vào cuốn sổ (Dao ném hoặc áp sát 3 nhát) → sổ rơi, hắn quờ quạng 3 s, mọi ký tự trên sàn tắt. Trượt: ký tự lớn nổ toàn phòng trừ 4 ô an toàn có viền sáng | **tách 2 bản sao**; bản thật có **bóng dưới chân**, bản giả không có bóng (Mắt Lửa làm bản giả hiện viền xám); ký tự nổ nhanh hơn (0,8 s) | ký tự **xám nhạt không sáng** (giả): không nổ; ký tự thật luôn sáng cam dần | Dao Phay | **Chìa Đền** (cửa boss T3-11), Tài liệu `DOC_SCRIBE_LAST_PAGE` |
| 3 | **Người Rước Đuốc** (T3-06) | 130 | vác cột đuốc rước khổng lồ, quét vòng cung lửa để lại **làn cháy** 3 s | chu kỳ 13 s: **cắm đuốc** xuống sàn (vòng lửa quanh cột 4 s, hắn đứng cạnh thở dốc, đuốc nghiêng có viền cam). Nện Đất của Búa hoặc Xoay Rìu trúng cột → cột đổ đè lên hắn: choáng 3 s, mất giáp. Trượt: hắn nhổ đuốc lên, quét 360° | đuốc cháy hai đầu: quét **2 vòng** liền; cắm đuốc tạo 3 làn cháy tỏa ra như nan quạt | nhấc đuốc lên cao, không lóe, khựng, rồi quét thật ngược chiều | Búa, Rìu | Tài liệu `DOC_RITE_ORDER`, cuộn công thức (Q8), Than Hồng ×8 |

Ghi chú thiết kế:
- Mỗi mini-boss **hợp một vũ khí khác nhau** như chuẩn Mỏ/Rừng, nhưng vũ khí nào cũng thắng được.
- Kẻ Chép Tên là mini-boss duy nhất "xóa" tài nguyên (Hơi Ấm), dạy trước pha 2 của boss cuối ở mức nhẹ.

## 7. Phần thưởng để quay lại Mỏ và Rừng

Không có kỹ năng mới (đã đủ 10 Tàn Lửa). Tàn Tích cho hai thứ mở chỗ mới ở khu cũ. **Không đụng Mỏ tầng 1–2** (bản demo); chỉ thêm chỗ ở Mỏ tầng 3 và Rừng.

### 7.1 Ấn Hội (đồ khóa, từ mini-boss tầng 1)

Mở **Cửa Ấn Lửa**: cửa đá có khắc hình ngọn lửa trong vòng tròn, Maren đã thấy từ trước nhưng không mở được (gợi tò mò từ sớm, đặt sẵn khi làm khu này).

| Chỗ | Cửa Ấn ở đâu | Thưởng |
|---|---|---|
| Mỏ 3-05 | hốc tường phía tây (cạnh mini-boss Bọ Mẹ) | **Kho của Hội ở Mỏ**: `DOC_ROOT_COAL_SHIPMENT` (sổ giao Than Gốc về kinh đô), Than Hồng ×10 |
| Rừng R2-05 | gốc cây rỗng có cửa đá | `DOC_FOREST_ORDER` (lệnh của Hội cho đốt rừng, có dấu Ấn), Gỗ Tro ×6 |
| Rừng R3-09 | bệ đá giữa sương | **Đèn Rước** thứ hai ở rừng: bắt đầu chuyến ở R3-09 |

### 7.2 Tàn Lửa Thức Tỉnh (đề xuất, Q2)

Hạ boss cuối và mỗi mini-boss Tàn Tích lần đầu cho **1 lần thức tỉnh**. Người chơi chọn kỹ năng nào thức tỉnh ở Bàn Thờ Lửa trong quán. Mỗi kỹ năng thức tỉnh có thêm **một tác dụng mở đường** (không tăng sát thương, để không phá cân bằng chiến đấu đã chơi thử):

| Kỹ năng | Thức tỉnh | Chỗ quay lại dùng được |
|---|---|---|
| Móc Xích | kéo được **xe goòng / tảng đá có vòng móc** | Mỏ 3-08: kéo xe goòng chặn hầm → hầm phụ có rương Than Hồng ×12 |
| Bước Tro | lướt **2 lần liền** (khe 4 ô) | Rừng R1-08: khe vực rộng → gờ có cuộn công thức |
| Mắt Lửa | đọc được **chữ Hội** (chữ cổ hiện vàng) | Mỏ 3-07 và Rừng R2-02: 2 khắc đá Hội → `DOC_HEARTHKEEPER_CARVING_1/2` |
| Cầu Than | cầu dài 6 ô | Rừng R2-09: đầm rộng → rương |
| Đuốc Gốc | cháy 12 s thay 8 s, thắp **lò đá Hội** từ xa | Tàn Tích T2-07: giải Gương Lửa bằng một lần ném |

Thứ tự hợp lý: người chơi chọn thức tỉnh nào cũng mở được ít nhất một chỗ, không có chỗ nào bắt buộc.

### 7.3 Vũ khí

- **Đề xuất mặc định:** không thêm vũ khí thứ 5. Tàn Tích có **bản vẽ nâng cấp cấp 3** cho 4 vũ khí hiện có (rương khóa T1-09, T2-08, T3-09 và T1-04), mỗi cấp 3 thêm một hiệu ứng hình (ví dụ Cuốc cấp 3: Bổ Giáp để lại vết nứt cháy 1 s), không đổi bộ đòn.
- **Phương án khác (Q3):** vũ khí thứ 5 **Gậy Rước Lửa** (dài, quét rộng, đặc biệt "Cắm Đuốc" tạo vùng sáng). Hợp chủ đề nhưng tốn công cân bằng và hoạt ảnh. Chỉ làm nếu chủ dự án muốn.

## 8. Đồ cốt truyện trong Tàn Tích

Văn bản dưới đây là **bản nháp** (EN sẽ viết khi duyệt nội dung). Giọng giữ như các thư trước: ngắn, trầm, gợi. Luật mục 0: chỉ gợi, **không ai nói "bà ngoại"**, tên chủ cũ chỉ là chữ ký.

| Id | Loại | Phòng | Nội dung (bản nháp) |
|---|---|---|---|
| `DOC_RUINS_PROCLAMATION` | Tài liệu: Bản tin Hội | T1-08 | "Đêm trăng non, toàn kinh đô tắt mọi bếp lửa. Chỉ một ngọn sẽ cháy. Ai mang tên mình tới vòng lễ sẽ được nhớ mãi." |
| `RELIC_RUINS_LAMPHOOK` | Di vật: móc đèn | T1-S | móc đèn sắt cùng kiểu móc trên cửa quán, còn mới hơn móc ở Mỏ. Maren: "Ai đó ở đây treo đèn giống hệt cách treo ở quán." |
| `DOC_HEARTHKEEPER_ROSTER` | Tài liệu: Danh sách Người Giữ Lửa | T2-04 | 6 tên, 5 tên đã bị tro ăn mất nửa. Dòng cuối: "Y—, học trò, canh lò phía tây. **Không dự lễ.**" (dòng duy nhất còn nguyên chữ "không dự lễ") |
| `MEM_RUINS_1` | Mảnh Ký Ức | T2-06 | Maren nhỏ lục cái hộp gỗ trong quán, thấy một chiếc huy hiệu hình ngọn lửa. Một bàn tay lấy lại, nhẹ nhàng: "Cái đó là của người tôi từng là." |
| `RELIC_RUINS_BADGE` | Di vật: huy hiệu học trò | T2-S | huy hiệu ngọn lửa trong vòng tròn, **giống hệt cái trong Mảnh Ký Ức 1**. Mặt sau khắc "Y." (Q4). |
| `DOC_SCRIBE_LAST_PAGE` | Tài liệu: trang cuối của Kẻ Chép | rơi từ T2-12 | danh sách người dự lễ, nét chữ to dần rồi chỉ còn những vòng tròn. "Tôi chép tên họ để lửa nhớ hộ. Lửa không nhớ. Lửa ăn." |
| `MEM_RUINS_2` | Mảnh Ký Ức | T3-04 | Maren nhỏ ngồi cạnh lò, ai đó dạy bài đồng dao "than đen cho đêm dài..." và bảo phải hát đúng thứ tự, "không thì lửa giận". Maren cười, hát sai, người kia cũng cười. |
| `DOC_RITE_ORDER` | Tài liệu: Thứ tự nghi lễ | rơi từ T3-06 | bản gốc của bài đồng dao, viết như luật: "Than, Lá, Nhựa, Lửa. Gọi tên người dự lễ vào lửa theo thứ tự ấy." Lề có chữ khác: "Họ sẽ không ra." |
| `LETTER_RUINS_Y` | Thư | T3-S | thư cũ không gửi: "Tôi là người duy nhất không bước vào vòng. Tôi đã nhặt mẩu lửa còn lại và mang đi thật xa, tới một con đường có quán trọ. Nếu ai đọc được thư này ở đây, nghĩa là lửa của tôi vẫn còn. — Y." |
| `MEM_RUINS_3` | Mảnh Ký Ức | rơi từ boss | đêm có tro lần đầu (nối `MEM_MINE_3`), nhìn từ phía khác: Maren nhỏ thấy người kia cầm đèn bước xuống cầu thang tầng hầm, quay lại nói "Đừng để lửa tắt, nhé." Cửa hầm đóng. |

Ý đồ (để người duyệt nắm): Ysolde là **học trò duy nhất không dự lễ**, đã mang mẩu lửa cuối cùng (sau thành Ngọn Lửa Gốc của quán) ra khỏi kinh đô. Huy hiệu trong hộp ở quán (ký ức) và huy hiệu ở Tàn Tích là một kiểu, người chơi tự nối. Không ai nói quan hệ, không ai gọi "bà".

### 8.1 Câu nói của Maren (bản nháp, vài câu chốt)

- Nhặt `RELIC_RUINS_BADGE`: "Mình đã cầm thứ này rồi. Lâu lắm rồi. Trong quán."
- Đọc dòng cuối danh sách: "Không dự lễ... Vậy là có người đã không bước vào."
- Trước cửa boss (T3-10): "Họ muốn lửa nhớ hộ họ. Giờ không còn ai nhớ họ là ai."

## 9. Kết khu: dẫn tới tầng hầm quán

- **T3-12 Đường Than Gốc:** hầm hẹp đi xuống, vách đá có vân cam ấm. Tro thưa dần, không có quái. Mỗi bước sàn ấm hơn (hạt hơi nóng bay lên).
- Cuối hầm: **bức tường đá ấm** có khắc **dấu móc đèn** giống trên cửa quán, và ở giữa là một ổ khóa hình ngọn lửa. Không mở được từ phía này.
- Maren (bản nháp): "Đá này ấm... giống chỗ dưới chân cầu thang hầm quán." (nối `LETTER_FOREMAN`: "chỗ đá vẫn còn ấm").
- Về quán: **chân cầu thang tầng hầm** có một vết nứt sáng cam mới (lấp lánh như NewMarker). Bấm E: Maren nghe thấy tiếng lửa bên dưới. Khu 4 **Tầng Hầm** mở từ đây (thiết kế sau, Q10).
- Chìa khóa mà thư `LETTER_MAIL_BAG` và `LETTER_HEARTH_5` nhắc tới ("chìa khóa không mở cửa quán") là thứ mở ổ khóa hình ngọn lửa này. Tàn Tích chỉ cho thấy ổ khóa, không mở.

## 10. Câu hỏi cần chủ dự án chốt

| # | Câu hỏi | Đề xuất của Claude | Đã chốt (2026-12-23) |
|---|---|---|---|
| Q1 | Tàn Tích mở khi nào? | sau khi hạ Lão Gạc Tro **và** lửa cấp 7. Không mở ở bản demo. | ✅ đồng ý |
| Q2 | Phần thưởng quay lại khu cũ: "Tàn Lửa Thức Tỉnh" (mục 7.2) hay thêm kỹ năng thứ 11–12? | Thức Tỉnh: không thêm phím, không đổi cân bằng chiến đấu đã chơi thử, có lý do quay lại cả Mỏ lẫn Rừng. | ✅ Tàn Lửa Thức Tỉnh, không thêm kỹ năng mới |
| Q3 | Có thêm vũ khí thứ 5 (Gậy Rước Lửa) không? | chưa thêm; dùng bản vẽ cấp 3 cho 4 vũ khí. Xét lại sau khi chơi thử Tàn Tích. | ✅ chưa thêm vũ khí thứ 5 |
| Q4 | Huy hiệu khắc "Y." hay khắc đầy đủ tên? STORY_BIBLE 5.2 ghi "huy hiệu Hội có tên Ysolde", nhưng mục 0 chỉ cho tên xuất hiện ở chữ ký thư. | khắc "Y." và danh sách ghi "Y—". Người chơi tự nối với chữ ký "— Ysolde" ở thư túi thư. Sửa STORY_BIBLE 5.2 cho khớp. | ✅ chỉ khắc "Y."; STORY_BIBLE 5.2 đã sửa |
| Q5 | Pha 2 boss "quên một ô kỹ năng 5 s" có quá khó chịu? | giữ (đúng chủ đề Tro = Quên, có cách xóa rõ ràng); bot đo, nếu tỉ lệ thắng thấp thì đổi thành chậm 20 %. | ✅ giảm còn 3 s, chỉ 1 ô, có báo trước |
| Q6 | Pha 3 cần nhớ thứ tự 4 cột. Có thêm số thứ tự khi bật "Gợi ý" không? | có, cho người chơi khó nhớ/khó nghe; mặc định tắt số. | ✅ có hiện số thứ tự khi bật Gợi ý |
| Q7 | Máu khởi điểm: boss 340, mini-boss 90 / 110 / 130? | dùng làm điểm bắt đầu, chỉnh theo bot boss như C3/C5 (mục tiêu kiểu thường thắng 3/6 trong 5 lượt với boss, 4/6 trong 3 lượt với mini-boss). | ✅ đồng ý (🧪) |
| Q8 | Tàn Tích có nguyên liệu và món riêng không (ví dụ Sáp Nến Hội, Thảo Mộc Đền)? Có khách mới gắn với khu này (một học giả đi tìm kinh đô)? | có 1 nguyên liệu + 2 món + 1 khách, nhưng làm ở lô riêng sau, không nằm trong lô dựng màn. | ✅ để lô sau |
| Q9 | Than Gốc Vỡ (rơi từ boss) có dùng cho lửa cấp 8 không? | chưa; để dành cho khu Tầng Hầm quyết định. | ✅ dùng cho lửa cấp 8 |
| Q10 | Tầng Hầm mở từ trong quán (cầu thang hầm) hay đi thẳng từ Đường Than Gốc? | từ quán: đúng câu "tầng hầm sẽ là nơi cuối cùng", và lần đầu bước xuống là ở nhà. | ✅ mở từ cầu thang trong quán |
| Q11 | Tên tiếng Anh: Tàn Tích Vael = **Vael Ruins**, Hội Người Giữ Lửa = **Hearthkeepers**, Chủ Lễ Rỗng = **The Hollow Celebrant**, Kẻ Chép Tên = **The Name-Scribe**, Đội Trưởng Cấm Vệ = **Hollow Guard-Captain**, Người Rước Đuốc = **The Torchbearer**? | dùng các tên này nếu không có ý khác. | ✅ dùng tên Claude đề xuất |
| Q12 | Quái Tượng Canh (chỉ đi khi Maren không nhắm vào) có giữ không? | giữ thử ở tầng 1–2; bỏ được mà không ảnh hưởng gì khác. | ✅ giữ Tượng Canh |

## 11. Ước lượng khi làm (để lập kế hoạch, chưa làm)

Theo nhịp C2 + C3 + C5 đã làm:

| Mốc | Nội dung | Ước lượng |
|---|---|---|
| T1 | `tools/gen_ruins_floors.py`, 3 tầng, Đèn Rước, 4 câu đố, Ấn Hội và cửa ấn ở Mỏ 3 / Rừng | 2 phiên |
| T2 | 5 quái thường (Tượng Canh là phần lạ nhất) | 1 phiên |
| T3 | 3 mini-boss 2 pha + bot mini-boss | 1–2 phiên |
| T4 | Chủ Lễ Rỗng 3 pha + bot boss | 2 phiên |
| T5 | đồ cốt truyện, Sổ Ký Ức, Thức Tỉnh, vết nứt cầu thang hầm | 1 phiên |

Dùng lại: `FixedDungeon`, `BossEnemy` / `BossLoop` / `AttackGlint`, `MiniBossRage`, `SummonSpot`, `StoryBook`, `Unlocks`, bot `boss_bot.gd`. Code mới chủ yếu ở cơ chế từng boss và Tượng Canh.

## Lịch sử thay đổi

| Ngày | Phiên bản | Nội dung |
|---|---|---|
| 2026-12-23 | 0.2 | Chủ dự án chốt 12 câu hỏi mục 10; Pha 2 quên ô 3 s có báo trước |
| 2026-12-18 | 0.1 | Lô Hoàn Thiện P5: bản nháp khu 3 Tàn Tích (3 tầng 38 phòng + 3 bí mật, 4 câu đố, 5 quái, 3 mini-boss 2 pha, boss Chủ Lễ Rỗng 3 pha, Ấn Hội + Thức Tỉnh để quay lại Mỏ/Rừng, 10 đồ cốt truyện, kết nối tầng hầm, 12 câu hỏi) |
