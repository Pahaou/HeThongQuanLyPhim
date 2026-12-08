import express from 'express';
import { DatabaseSync } from 'node:sqlite';
import { createHash, randomBytes, scryptSync, timingSafeEqual } from 'node:crypto';
import { join } from 'node:path';
import sampleMovies from './movies.json' with { type: 'json' };

const db = new DatabaseSync(process.env.DB_PATH ?? join(import.meta.dirname, 'movies.db'));
const isNewDatabase = !db.prepare("SELECT 1 FROM sqlite_master WHERE name = 'movies'").get();
db.exec(`CREATE TABLE IF NOT EXISTS movies (
  id INTEGER PRIMARY KEY,
  title TEXT NOT NULL,
  genre TEXT NOT NULL,
  year INTEGER NOT NULL,
  duration INTEGER NOT NULL, -- phút
  director TEXT NOT NULL,
  description TEXT NOT NULL,
  poster_url TEXT NOT NULL
) STRICT;
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('admin', 'user'))
) STRICT`);

const httpError = (status, message) => Object.assign(new Error(message), { status });

// LIKE của SQLite không hiểu hoa/thường và dấu tiếng Việt ("Đ" khác "đ").
const normalize = (s) => s.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replaceAll('đ', 'd').trim();
db.function('normalize', { deterministic: true }, normalize);

const findMovie = (id) => db.prepare('SELECT * FROM movies WHERE id = ?').get(id);

function parseMovie(body) {
  const { title, genre, year, duration, director = '', description = '', poster_url = '' } = body ?? {};
  const errors = [];
  for (const [name, value] of Object.entries({ title, genre }))
    if (typeof value !== 'string' || !value.trim()) errors.push(`${name} là bắt buộc`);
  for (const [name, value] of Object.entries({ director, description, poster_url }))
    if (typeof value !== 'string') errors.push(`${name} phải là chuỗi`);
  if (!Number.isInteger(year) || year < 1888 || year > 2100) errors.push('year phải là số nguyên từ 1888 đến 2100');
  if (!Number.isInteger(duration) || duration < 1 || duration > 10000) errors.push('duration phải là số phút từ 1 đến 10000');
  if (poster_url && !/^https?:\/\//.test(poster_url)) errors.push('poster_url phải bắt đầu bằng http:// hoặc https://');
  if (errors.length) throw httpError(400, errors.join('; '));
  return [title.trim(), genre.trim(), year, duration, director, description, poster_url];
}

const insertMovie = (body) => db.prepare(`INSERT INTO movies
  (title, genre, year, duration, director, description, poster_url)
  VALUES (?, ?, ?, ?, ?, ?, ?)`).run(...parseMovie(body));

// Chỉ nạp phim mẫu khi vừa tạo database, để phim admin đã xóa không hiện lại.
if (isNewDatabase) sampleMovies.forEach(insertMovie);

function parseAccount(body) {
  const { username, password } = body ?? {};
  if (typeof username !== 'string' || !/^[a-z0-9_.]{3,30}$/i.test(username))
    throw httpError(400, 'Tên đăng nhập gồm 3-30 chữ không dấu, số, dấu _ hoặc dấu chấm');
  if (typeof password !== 'string' || password.length < 8 || password.length > 200)
    throw httpError(400, 'Mật khẩu phải có từ 8 đến 200 ký tự');
  return { username: username.toLowerCase(), password };
}

const hashPassword = (password, salt = randomBytes(16).toString('hex')) =>
  `${salt}:${scryptSync(password, salt, 32).toString('hex')}`;

const passwordMatches = (password, hash) =>
  timingSafeEqual(Buffer.from(hashPassword(password, hash.split(':')[0])), Buffer.from(hash));

const findUser = (username) => db.prepare('SELECT * FROM users WHERE username = ?').get(username);

// Tạo admin mới, hoặc đặt lại mật khẩu và cấp quyền admin cho tài khoản đã có.
export function saveAdmin(account) {
  const { username, password } = parseAccount(account);
  db.prepare(`INSERT INTO users (username, password_hash, role) VALUES (?, ?, 'admin')
    ON CONFLICT (username) DO UPDATE SET password_hash = excluded.password_hash, role = 'admin'`)
    .run(username, hashPassword(password));
}

// shortcut: phiên nằm trong RAM nên khởi động lại server là phải đăng nhập lại, chuyển vào database khi cần giữ lâu
const sessions = new Map();
const hashToken = (req) =>
  createHash('sha256').update((req.get('Authorization') ?? '').replace(/^Bearer /, '')).digest('hex');

function startSession(user) {
  const token = randomBytes(32).toString('hex');
  // Giữ password_hash để đổi mật khẩu là các phiên cũ mất hiệu lực.
  sessions.set(createHash('sha256').update(token).digest('hex'), [user.id, user.password_hash]);
  return { token, username: user.username, role: user.role };
}

const notFound = (res) => res.status(404).json({ error: 'Không tìm thấy' });

export const app = express();
app.use(express.json());
app.use(express.static(join(import.meta.dirname, '../frontend/build/web')));

app.post('/register', (req, res) => {
  const { username, password } = parseAccount(req.body);
  const { changes } = db.prepare(`INSERT INTO users (username, password_hash, role)
    VALUES (?, ?, 'user') ON CONFLICT DO NOTHING`).run(username, hashPassword(password));
  if (!changes) throw httpError(409, 'Tên đăng nhập đã có người dùng');
  res.status(201).json(startSession(findUser(username)));
});

app.post('/login', (req, res) => {
  const { username, password } = parseAccount(req.body);
  const user = findUser(username);
  if (!user || !passwordMatches(password, user.password_hash))
    throw httpError(401, 'Sai tên đăng nhập hoặc mật khẩu');
  res.json(startSession(user));
});

app.post('/logout', (req, res) => {
  sessions.delete(hashToken(req));
  res.status(204).end();
});

// Đăng nhập mới được xem, chỉ admin được thêm/sửa/xóa.
app.use('/movies', (req, res, next) => {
  const session = sessions.get(hashToken(req));
  const user = session && db.prepare('SELECT role FROM users WHERE id = ? AND password_hash = ?').get(...session);
  if (!user) throw httpError(401, 'Vui lòng đăng nhập');
  if (req.method !== 'GET' && user.role !== 'admin') throw httpError(403, 'Chỉ admin mới có quyền này');
  next();
});

// shortcut: trả về toàn bộ danh sách, thêm phân trang khi có vài nghìn phim
app.get('/movies', (req, res) => {
  res.json(db.prepare(`SELECT * FROM movies
    WHERE instr(normalize(title), normalize(?)) > 0
    ORDER BY id DESC`).all(String(req.query.q ?? '')));
});

app.get('/movies/:id', (req, res) => {
  const movie = findMovie(req.params.id);
  movie ? res.json(movie) : notFound(res);
});

app.post('/movies', (req, res) => {
  const { lastInsertRowid } = insertMovie(req.body);
  res.status(201).json(findMovie(lastInsertRowid));
});

app.put('/movies/:id', (req, res) => {
  const { changes } = db.prepare(`UPDATE movies SET
    title = ?, genre = ?, year = ?, duration = ?, director = ?, description = ?, poster_url = ?
    WHERE id = ?`).run(...parseMovie(req.body), req.params.id);
  changes ? res.json(findMovie(req.params.id)) : notFound(res);
});

app.delete('/movies/:id', (req, res) => {
  const { changes } = db.prepare('DELETE FROM movies WHERE id = ?').run(req.params.id);
  changes ? res.status(204).end() : notFound(res);
});

app.use((req, res) => notFound(res));
app.use((err, req, res, next) => {
  const status = err.status ?? 500;
  if (status === 500) console.error(err);
  res.status(status).json({ error: status === 500 ? 'Lỗi máy chủ' : err.message });
});

if (import.meta.main) {
  const port = process.env.PORT ?? 3001;
  // shortcut: chỉ mở trên máy này, thêm HTTPS và giới hạn số lần đăng nhập sai trước khi mở ra mạng
  app.listen(port, '127.0.0.1', (err) => {
    if (err) throw err;
    console.log(`http://localhost:${port}`);
  });
}
