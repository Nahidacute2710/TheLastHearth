# TRAILER — bản dựng cảnh và cách làm lại (Lô D6)

Trailer dài 49,4 giây, 1920×1080, 60 hình/giây, H.264 7,2 Mbps + AAC 48 kHz, độ lớn −16,5 LUFS, đỉnh −1,0 dBFS. Hình quay từ game thật (bản tiếng Anh, bot chơi), tiếng đòn đánh lấy đúng từ những giây đó, nhạc là nhạc của game.

**File phim nặng 46 MB nên không để trong repo.** Bản gửi nằm ở `Báo cáo TLH\<ngày>\d6\the_last_hearth_trailer.mp4`.

## Bản dựng cảnh

| Giây | Cảnh | Chữ trên hình | Nhạc |
|---|---|---|---|
| 0,0–2,8 | Đốc Công Xích quay xích, cận cảnh; Quản Đốc Rỗng chuyển pha II | | `mus_mini_boss_high` |
| 2,8–5,0 | Quán đông khách, lò sưởi sáng | | chuyển sang `mus_tavern_day` |
| 5,0–12,4 | Nấu ăn ở bếp, bưng món cho khách, nhận vàng | By day, cook for whoever still comes. | `mus_tavern_day` |
| 12,4–16,6 | Xuống mỏ, guồng nước, bầy dơi và thợ mỏ | Then go down for what the kitchen lacks. | `mus_mine_fight` |
| 16,6–25,0 | Kho thuốc nổ, Sói Đầu Đàn, Lão Gạc Tro, Thủ Thư Mù | | `mus_mine_fight` |
| 25,0–31,7 | Thắp lại một thợ mỏ, rồi Đốc Công Xích | The Hollow were people. Relight them. | `mus_tavern_night` |
| 31,7–34,9 | Quán có người trở về | Some of them come home. | `mus_tavern_night` |
| 34,9–43,2 | Đội Trưởng Vệ Binh, Vợ Chồng Thợ Bánh, Lão Gạc Tro, Quản Đốc | | `story/mus_boss_foreman_high` |
| 43,2–49,4 | Quán nhìn từ ngoài trong đêm tro, logo | | `mus_menu` |

Không có Tầng Hầm, Ysolde hay đoạn kết. Trailer có cảnh Rừng Tro và Tàn Tích, là phần chỉ có ở bản đầy đủ.

## Làm lại

1. Quay từng cảnh (1920×1080, khoảng 1 hình mỗi giây trên máy không có card đồ họa, nhanh hơn nhiều trên máy thật). Tên cảnh, giây bắt đầu và lệnh:

```
GODOT=<godot> SOUND=1 tools/film/film.sh R_over boss_bot 1920x1080 40-62 1 save=film_day target=overseer seed=1 style=good tries=1
R_day2 / R_day3   bot_runner  save=film_day seed=3 style=good minutes=4      4-9,13-17,36-42 / 57-60,99-104
R_dem             bot_runner  save=film_day seed=3 style=good minutes=5      128-136
R_late            bot_runner  save=film_late seed=3 style=good minutes=4     34-43
R_fore            boss_bot    save=film_day target=foreman seed=2            34-44
R_alpha / R_antler / R_captain / R_librarian / R_bakers   boss_bot save=film_late target=<tên> seed=1   26-35 / 112-125 / 48-64 / 60-70 / 49-59
R_logo            menu_film                                                  6-13
```

2. Tách tiếng: `ffmpeg -i /tmp/film/<cảnh>.avi -vn /tmp/film/<cảnh>.wav`.
3. Xem các hình đã quay: `python3 tools/film/contact.py <cảnh>`. **Mỗi lần quay bot đánh khác đi một chút**, nên phải chọn lại số giây trong `tools/film/trailer_cut.py` (cảnh, giây bắt đầu, độ dài, độ lớn tiếng, tâm cận cảnh).
4. `python3 tools/film/make_trailer.py --stills` để xem mỗi đoạn một ảnh, rồi `python3 tools/film/make_trailer.py out.mp4` (khoảng 90 giây).

Khi nhạc đổi, chỉ cần chạy lại bước 4 nếu còn giữ các cảnh đã quay.
