// Tạo admin hoặc đặt lại mật khẩu: npm run admin -- <tên đăng nhập> <mật khẩu>
import { saveAdmin } from './server.js';

const [username, password] = process.argv.slice(2);
try {
  saveAdmin({ username, password });
  console.log(`Đã lưu tài khoản admin: ${username.toLowerCase()}`);
} catch (err) {
  console.error(err.message);
  process.exitCode = 1;
}
