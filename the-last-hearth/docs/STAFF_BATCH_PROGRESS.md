# NAMES IN THE ASH — Tiến độ Lô Nhân Viên (N1–N3)

> File này để làm tiếp nếu phiên bị ngắt. Yêu cầu gốc: chủ dự án, 2026-12-18 15:48 (giờ VN). Quy trình: skill `.claude/skills/checkpoint/SKILL.md`, chế độ lô (commit + test mỗi mốc, merge fast-forward, push, không dừng giữa mốc trừ điều kiện 1–4).

## Yêu cầu tóm tắt

- Bỏ hoãn Lô Nhân Viên: Bảng Tuyển Người, 3 vai, lương mỗi ngày. Mục đích: chỗ tiêu vàng chính sau lửa cấp 5.
- Chỉ mở **sau mục tiêu demo** (có Chìa Sắt), tức chỉ ở bản đầy đủ. **Không đổi gì trong demo** (Mỏ tầng 1–2, nhịp, giá).
- Mở khóa dần: bảng ẩn hẳn tới khi mở, lấp lánh khi xuất hiện.
- Cân bằng bằng bot ở bản đầy đủ: có nhân viên thì vàng không còn dư vô hạn sau lửa cấp 7, nhưng thuê đủ 3 người vẫn có lời.
- Mỗi vai có tác dụng thấy rõ trong quán, không chỉ là con số.
- Sửa Cầu Đá và art vẫn hoãn. Cuối lô: báo cáo `D:\Thanh\Báo cáo TLH\<ngày>_nhan-vien.md`, đồng bộ máy, hash, rồi dừng.
- **Không có bản thiết kế chi tiết nào trước đó** trong repo hay tài liệu dự án (chỉ một dòng ở `GAMEPLAY_SYSTEMS.md` 4.5). Claude tự viết thiết kế chi tiết trong khung trên (`GAMEPLAY_SYSTEMS.md` 4.5, `DECISION_LOG.md`).

## Trạng thái

| Mốc | Nội dung | Trạng thái |
|---|---|---|
| N1 | `StaffData`/`StaffTable`, `StaffRoster`, lương mỗi sáng + nghỉ khi không được trả, Bảng Tuyển Người ẩn tới `key_iron` + lấp lánh, bảng thuê, save `staff`, test | ✅ |
| N2 | Nhân viên trong quán: Phụ Bếp (khuấy nồi, bếp nhanh gấp đôi, nấu sáng), Chạy Bàn (đi bưng món + boa), Khuân Vác (thùng hàng mỗi sáng) | ✅ |
| N3 | Bot `trial=staff` ở bản đầy đủ (lửa 7), chỉnh số, tài liệu | ✅ |
