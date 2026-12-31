# TRAILER — bản dựng cảnh và cách làm lại (Lô D6.1, quay lại các cảnh quán ở D7.1)

Trailer dài 46,7 giây, 1920×1080, 60 hình/giây, H.264 + AAC 48 kHz. Hình, đòn đánh, hiệu ứng và tiếng đều từ game thật (bản tiếng Anh), nhạc là nhạc của game. **Cảnh được dàn:** kịch bản trong `tests/bot/film_director.gd` quyết định ai đứng đâu, trùm mở đầu bằng đòn nào và máy quay nhìn vào đâu, để Maren không che trùm. Máy quay gần gấp 2 hoặc 3 lần lúc chơi và giấu các thanh trên màn hình; ảnh ở `screenshots/` thì đúng khung hình người chơi thấy.

**File phim không để trong repo.** Bản gửi nằm ở `Báo cáo TLH\d7-1\steam\names_in_the_ash_trailer.mp4`.

## Bản dựng cảnh

| Giây | Cảnh | Chữ trên hình | Nhạc |
|---|---|---|---|
| 0,0–2,1 | Quản Đốc Rỗng bổ gậy, Maren đỡ bật, búa đáp trả | | `mus_mini_boss_high` |
| 2,1–9,0 | Quán: bưng Súp Nấm cho khách, bếp và món Súp Nấm, Thợ Mỏ Già ở quầy | By day, cook for whoever still comes. | `mus_tavern_day` |
| 9,0–14,7 | Mỏ, Rừng Tro, Tàn Tích Vael | Then go down for what the kitchen lacks. | `mus_mine_fight` |
| 14,7–22,0 | Bầy thợ mỏ và dơi, Đốc Công Xích, Lão Gạc Tro húc | | `mus_mine_fight` |
| 22,0–26,9 | Thắp Lại Wenna: đứng lặng, vỡ tro, giơ đèn, nhớ ra tên mình | The Hollow were people. | `mus_tavern_night` |
| 26,9–32,5 | Thắp Lại Đốc Công Xích | Raise the lantern. Call them back. | `mus_tavern_night` |
| 32,5–36,3 | Buổi tối, những người đã về quây quanh lò sưởi | Some of them come home. | `mus_tavern_night` |
| 36,3–42,8 | Vợ Chồng Thợ Bánh, Đội Trưởng Vệ Binh, Lão Gạc Tro, Quản Đốc lao | | `version_b/mus_boss_foreman_high_b` (bản game đang chơi) |
| 42,8–46,7 | Quán trong đêm tro, logo | | `mus_menu` |

Không có Tầng Hầm, Ysolde hay đoạn kết. Trailer có cảnh Rừng Tro và Tàn Tích, là phần chỉ có ở bản đầy đủ.

## Làm lại

1. Quay từng cảnh, khoảng 1 hình mỗi giây trên máy không có card đồ họa, nhanh hơn nhiều trên máy thật. Đang thử thì dùng `960x540 cue 6` và bỏ `SOUND=1`.

```
GODOT=<godot> SOUND=1 tools/film/film.sh S_fore staged_film 1920x1080 cue 1 shot=fore save=film_late
```

| Cảnh | Tham số |
|---|---|
| S_fore, S_crowd, S_over, S_antler, S_captain, S_bakers, S_charge | `shot=<tên> save=film_late` |
| S_sweep | `shot=antler_sweep save=film_late` |
| S_worker, S_relight, S_home, S_stove | `shot=<tên> save=film_day` |
| S_table | `shot=serve save=film_day guest=WearyTraveler from=80,30 to=20,7 look=-14,-14 near=3` |
| S_miner | `shot=serve save=film_day guest=OldMiner from=74,12 to=18,8 look=8,-8 near=3` |
| S_mine | `shot=walk save=film_day boss=demolisher room=2-07 from=60,10 to=170,-20 look=60,-20 pan=20,0` |
| S_forest | `shot=walk save=film_late boss=elder room=R3-02 from=-150,10 to=-20,10 look=-60,0 pan=20,0` |
| S_ruins | `shot=walk save=film_late boss=captain room=V1-02 from=-10,20 to=130,20 look=60,-36 pan=16,0` |
| S_logo | `menu_film` thay cho `staged_film`, `6-10.3` thay cho `cue` |

2. Thứ tự, độ dài, chữ và nhạc ở `tools/film/trailer_cut.py`; giây trong đó đếm từ lúc đạo diễn hô quay.
3. `python3 tools/film/make_trailer.py --stills` để xem mỗi đoạn một ảnh, rồi `python3 tools/film/make_trailer.py out.mp4` (khoảng 90 giây).

Khi nhạc đổi, chỉ cần chạy lại bước 3 nếu còn giữ các cảnh đã quay.

## Ảnh chụp trang Steam

Lô D7.1: cả 10 ảnh chụp lại bằng cùng công cụ với `still=1` (khung hình và các thanh đúng như lúc chơi, trùm còn 80 % máu), để không ảnh nào có Maren bị che:

```
GODOT=<godot> tools/film/film.sh ST_over staged_film 1920x1080 cue 3 shot=over save=film_day still=1
```

| Ảnh | Tham số |
|---|---|
| 01 | `shot=crowd save=film_day boss=demolisher room=2-07 from=-34,-8` |
| 02 | `shot=serve save=film_day guest=WearyTraveler from=80,30 to=20,7` |
| 03 | `shot=over save=film_day` |
| 04 | `shot=stove save=film_day toast=1` |
| 05 | `shot=worker save=film_day boss=demolisher room=2-12 spot=0,24` |
| 06 | `shot=fore save=film_day shift=0,-10` |
| 07 | `shot=alpha save=film_late` |
| 08 | `shot=antler_sweep save=film_late shift=24,-26` |
| 09 | `shot=bakers save=film_late` |
| 10 | `shot=full save=film_day who=harl,ilse,wenna,corr,tam` |

`hearth=<1-8>` mở cùng ngày đó với cấp lửa khác. Quán trong ảnh dừng ở cấp 5 (mức cao nhất của demo): không lộ ba cấp sau và người ở Rừng hay Tàn Tích.
