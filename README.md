# Hệ thống quản lý phim

- `backend/`: API viết bằng Node.js, Express và SQLite
- `frontend/`: ứng dụng Flutter

Admin được xem, thêm, sửa, xóa phim. Người dùng đăng ký trong app và chỉ được xem, tìm, lọc phim.

## Cài đặt

Cần Node.js 24.2 trở lên và Flutter 3.50 trở lên. Đặt Flutter và project ở đường dẫn không dấu.

```
cd frontend
flutter build web --no-web-resources-cdn

cd ../backend
npm install
npm run admin -- <tên đăng nhập> <mật khẩu>
npm start
```

Mở http://localhost:3001. Lệnh `npm run admin` tạo tài khoản admin, hoặc đặt lại mật khẩu nếu tài khoản đã có. Mật khẩu cần ít nhất 8 ký tự.

Dữ liệu nằm trong `backend/movies.db`, được tạo ở lần chạy đầu với các phim mẫu trong `backend/movies.json`. File `movies.db` chứa tài khoản nên không đưa lên git.

## Kiểm thử

```
cd backend
npm test

cd ../frontend
flutter test
```

## API

Trừ đăng ký, đăng nhập và đăng xuất, mọi API cần header `Authorization: Bearer <token>`.

| API | Quyền | Chức năng |
|---|---|---|
| `POST /register` | Tất cả | Đăng ký tài khoản người dùng |
| `POST /login` | Tất cả | Đăng nhập, trả về token |
| `POST /logout` | Tất cả | Đăng xuất |
| `GET /movies?q=` | Đã đăng nhập | Danh sách phim, tìm theo tên |
| `GET /movies/:id` | Đã đăng nhập | Chi tiết phim |
| `POST /movies` | Admin | Thêm phim |
| `PUT /movies/:id` | Admin | Sửa phim |
| `DELETE /movies/:id` | Admin | Xóa phim |
