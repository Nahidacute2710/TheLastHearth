# ĐO HIỆU NĂNG (Lô D6, 2026-12-27)

**Kết luận ngắn:** phần tính toán của game rất nhẹ, không có chỗ nào tụt. Phần vẽ hình thì chưa đo được trên card đồ họa thật, vì máy đo không có card. Trong một khung hình, quầng sáng và ánh sáng tốn nhất, nên bản này thêm nút tắt quầng sáng cho máy yếu.

## Máy đo

Máy ảo trên cloud: Intel Xeon 2,60 GHz (4 nhân), 15 GB RAM, **không có card đồ họa** (Mesa llvmpipe, vẽ hình bằng CPU), Ubuntu 24.04, Godot 4.7.2, GL Compatibility.

## 1. Phần tính toán của game (không vẽ hình)

Bot đánh ở 98 phòng của 12 tầng Mỏ, Rừng Tro và Tàn Tích, rồi trận Quản Đốc và trận Hơi Thở. Để chạy 60 hình/giây, mỗi khung có 16,7 ms.

| Chỗ đo | Quái | Trung bình mỗi khung | 1 % khung chậm nhất | Khung chậm nhất |
|---|---|---|---|---|
| 3-10 (phòng đông nhất) | 8 | 1,4 ms | 3,5 ms | 5,1 ms |
| V1-11 (phòng nặng nhất) | 5 | 1,5 ms | 3,2 ms | 3,7 ms |
| R4-11 | 4 | 1,3 ms | 3,1 ms | 3,5 ms |
| 3-12, Quản Đốc Rỗng | 4 | 1,4 ms | 2,7 ms | 10,4 ms |
| H2-08, Hơi Thở | 1 | 1,2 ms | 2,3 ms | 31,6 ms (một lần, trong 12.996 khung) |

Bộ nhớ của game: 161–226 MB, đỉnh 243 MB. Hình trong bộ nhớ card đồ họa: 82–129 MB.

**Quán ở ngày 27 (đủ nhân viên và khách) có vài khung khựng thật, do game chứ không do bot.** Bot trọn game ghi các khung 50–110 ms ở quán lúc máy đang chạy nhiều ván cùng lúc. Đo lại khi máy nhẹ hơn (vẫn còn 2 ván bot chạy cùng), tách riêng thời gian bot và thời gian game, 2 ván:

| Lúc | Cả khung | Phần của bot |
|---|---|---|
| Quanh lúc bưng món | 31–37 ms | 0–0,1 ms |
| Đốt lửa lên cấp 8 | 51–53 ms | 0 ms |
| 1,6 giây sau khi vào ngày | 81–89 ms | chưa tách: trùng lúc bot kiểm tra lại save |
| Vừa vào Mỏ | 162–166 ms | 160–164 ms (bot tìm đường, người chơi không gặp) |

Đo từng thao tác một: mở bảng bếp 8–9 ms, bấm nấu 11–13 ms, lưu game 1,5 ms. Mỗi lần khựng chỉ một khung (ở 60 FPS một khung là 16,7 ms), không phải tụt FPS kéo dài. Chưa tìm ra đúng hàm nào nặng và **chưa tối ưu**; cần xem trên máy người chơi thật. Đây là số phần tính toán, không gồm vẽ hình.

## 2. Phần vẽ hình (vẽ bằng CPU, chỉ để so sánh các phần với nhau)

Đây **không phải** số hình/giây trên máy người chơi. Card đồ họa tích hợp cũng nhanh hơn nhiều lần so với cách vẽ này.

| Trận Hơi Thở | Hình/giây |
|---|---|
| 1920×1080, đủ hiệu ứng | 3,4 |
| 1920×1080, tắt quầng sáng | 6,0 |
| 1920×1080, tắt ánh sáng | 4,8 |
| 1920×1080, tắt cả hai | 23,2 |
| 640×360, đủ hiệu ứng | 23,9 |
| 640×360, tắt quầng sáng | 34,5 |

Phòng 3-10 (8 quái): 4,5 hình/giây ở 1920×1080 và 25,5 ở 640×360. Số lệnh vẽ mỗi khung: 134–252, là thấp.

Quầng sáng chiếm khoảng 43 % công vẽ một khung ở 1920×1080. Vì vậy Cài đặt có thêm **"Quầng sáng: Bật / Tắt (nhẹ máy)"**, mặc định Bật. Khi tắt, vùng cảnh báo đòn và tia lóe vẫn thấy rõ như cũ.

## 3. Cần đo trên máy thật

Đặt `do_hieu_nang.bat` cạnh `NamesInTheAsh_full_debug.exe` rồi bấm đúp. Chơi vài phút (hoặc bấm "Xem bot chơi"), thoát game là Notepad mở bảng hình/giây từng phòng, kèm tên CPU, card đồ họa và RAM. Nên đo thêm trên một laptop chỉ có card tích hợp trước khi ghi cấu hình tối thiểu lên Steam; hiện cấu hình trong `steam/STORE_TEXT.md` là ước lượng.

## Cách đo lại

```
<godot> --headless --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=rooms area=mine floor=3 room=all reps=1 seed=1 style=good perf=1500
<godot> --fixed-fps 60 --path . -s res://tests/bot/boss_bot.gd -- target=breath saved=6 seed=1 style=good tries=1 perf=60 size=1920x1080 glow=off
```
