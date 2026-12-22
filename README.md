# Quin — 2.5D Kiếm Tiên Hành Động (Godot 4.8)

Project game **2.5D** phong cách **tu tiên / kiếm tiên** (dựng bằng **model 3D** thật trên mặt phẳng đánh 2D `Z = 0`), hỗ trợ cả **PC** và **Android** (có sẵn nút cảm ứng ảo).

## Cách mở & chạy
1. Mở **Godot 4.8** → **Import** → chọn file `project.godot` trong thư mục `Quin/`.
2. Nhấn **F5** (Play) để chạy thử ngay.

## Điều khiển
| Hành động | PC | Android (nút ảo) |
|---|---|---|
| Di chuyển | `A` / `D` hoặc `←` / `→` | `◀` / `▶` |
| Nhảy (nhảy đôi) | `Space` / `W` / `↑` | `Nhảy` |
| Dash (né + dư ảnh) | `Shift` / `K` | `Dash` |
| Đánh thường (combo 3 đòn) | `J` | `Chém` |
| Chiêu 1 — **Kiếm Khí** | `Q` | `Kiếm Khí` |
| Chiêu 2 — **Phi Kiếm** | `E` | `Phi Kiếm` |
| Chiêu 3 — **Phá Không** (hất tung) | `R` | `Phá Không` |
| Chiêu 4 — **Vạn Kiếm Quy Tông** (mưa kiếm) | `F` | `Vạn Kiếm` |

## Cấu trúc thư mục
- `project.godot` — cấu hình Godot 4.8 (`mobile` renderer, phù hợp PC + Android)
- `scenes/main.tscn` — scene chính
- `scripts/main.gd` — đấu trường tu tiên 3D, ánh sáng/sương mù/trăng, camera rung + hitstop, sinh đợt quái
- `scripts/player.gd` — nhân vật **Quin** (model 3D tạm dựng bằng primitive, tách riêng `Visual3D` để sau này thay bằng model Blender `.glb` dễ dàng)
- `scripts/enemy.gd` — quái Ma Tu 3D, thanh máu nổi, hất tung & knockback
- `scripts/projectile.gd` — kiếm khí & phi kiếm 3D
- `scripts/vfx.gd` — hiệu ứng vệt chém, tia lửa, dư ảnh dash, vòng linh lực
- `scripts/hud.gd` — thanh HP / Linh Lực, bộ đếm liên trảm, hồi chiêu & nút cảm ứng Android

## Hướng nâng cấp tiếp theo
- Thay model `Visual3D` trong `scripts/player.gd` / `scripts/enemy.gd` bằng model `.glb` dựng bằng Blender (có xương + animation thật).
- Thêm âm thanh kiếm khí, tiếng chém, nhạc nền cổ phong.
- Thêm boss Ma Tu lớn với chiêu thức riêng.
- Xuất APK Android (cài Export Templates cho Godot 4.8 + Android SDK có sẵn).
