# Quin — 2D Shadow Knight × Kiếm Tiên (Godot 4.8)

Project game **2D** phong cách **Shadow Knight × Tu Tiên / Kiếm Tiên** (bóng đen silhouette, ánh sáng ngọc thanh, trăng rằm, khăn choàng bay động, 3 tiểu phi kiếm xoay sau lưng), hỗ trợ cả **PC** và **Android** (có sẵn nút cảm ứng ảo).

## Cách mở & chạy
1. Mở **Godot 4.8** → **Import** → chọn file `project.godot` trong thư mục `Quin/`.
2. Nhấn **F5** (nút **▶ Play** góc trên phải) để chạy ngay.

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
- `project.godot` — cấu hình Godot 4.8 (`gl_compatibility`, cực nhẹ cho PC & Android)
- `scenes/main.tscn` — scene chính (`Node2D`)
- `scripts/main.gd` — đấu trường tu tiên 2D parallax (trăng, núi 2 lớp, cột đá, đèn linh thạch, bụi linh khí), camera rung + hitstop, sinh đợt quái
- `scripts/player.gd` — nhân vật **Quin** 2D silhouette có chân chạy động, khăn choàng bay vật lý, vòng 3 phi kiếm xoay sau lưng, combo & 4 chiêu
- `scripts/enemy.gd` — quái Ma Tu 2D silhouette có mắt đỏ, sừng, thanh máu & số sát thương nảy lên
- `scripts/projectile.gd` — kiếm khí & phi kiếm phát sáng 2D
- `scripts/vfx.gd` — vệt chém lưỡi liềm, tia lửa, dư ảnh dash, vòng linh lực, số sát thương nổi
- `scripts/hud.gd` — thanh HP / Linh Lực, bộ đếm liên trảm, hồi chiêu & nút cảm ứng Android
