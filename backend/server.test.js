import test from 'node:test';
import assert from 'node:assert/strict';
import sampleMovies from './movies.json' with { type: 'json' };

process.env.DB_PATH = ':memory:';
const { app, saveAdmin } = await import('./server.js');

test('API tài khoản và quản lý phim', async (t) => {
  const server = app.listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  t.after(() => server.close());

  let token = '';
  const call = async (method, path, body) => {
    const res = await fetch(`http://127.0.0.1:${server.address().port}${path}`, {
      method,
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: typeof body === 'string' ? body : JSON.stringify(body),
    });
    return { status: res.status, body: res.status === 204 ? null : await res.json() };
  };
  const movie = { title: 'Đất Rừng Phương Nam', genre: 'Phiêu lưu', year: 2023, duration: 110 };

  for (const [method, path] of [['GET', '/movies'], ['GET', '/movies/1'], ['POST', '/movies'], ['DELETE', '/movies/1']])
    assert.equal((await call(method, path, method === 'POST' ? movie : undefined)).status, 401);

  const account = { username: 'Khach', password: 'matkhau123' };
  assert.equal((await call('POST', '/register', { ...account, password: 'ngan' })).status, 400);
  const registered = await call('POST', '/register', { ...account, role: 'admin' });
  assert.equal(registered.status, 201);
  assert.equal(registered.body.role, 'user');
  assert.equal((await call('POST', '/register', { ...account, username: 'khach' })).status, 409);
  token = registered.body.token;
  assert.equal((await call('GET', '/movies')).status, 200);
  for (const [method, path] of [['POST', '/movies'], ['PUT', '/movies/1'], ['DELETE', '/movies/1']])
    assert.equal((await call(method, path, movie)).status, 403);
  assert.equal((await call('POST', '/logout')).status, 204);
  assert.equal((await call('GET', '/movies')).status, 401);

  const admin = { username: 'admin', password: 'matkhaucu1' };
  saveAdmin(admin);
  assert.equal((await call('POST', '/login', { ...admin, password: 'saimatkhau' })).status, 401);
  token = (await call('POST', '/login', admin)).body.token;
  assert.equal((await call('GET', '/movies')).status, 200);
  saveAdmin({ ...admin, password: 'matkhaumoi1' });
  assert.equal((await call('GET', '/movies')).status, 401);
  const login = await call('POST', '/login', { ...admin, password: 'matkhaumoi1' });
  assert.equal(login.body.role, 'admin');
  token = login.body.token;

  const samples = (await call('GET', '/movies')).body;
  assert.equal(samples.length, sampleMovies.length);
  for (const { id } of samples) assert.equal((await call('DELETE', `/movies/${id}`)).status, 204);

  const created = await call('POST', '/movies', movie);
  assert.equal(created.status, 201);
  const path = `/movies/${created.body.id}`;
  assert.deepEqual((await call('GET', path)).body, created.body);

  const count = async (query) => (await call('GET', `/movies?${new URLSearchParams(query)}`)).body.length;
  assert.equal(await count({}), 1);
  assert.equal(await count({ q: 'dat rung' }), 1);
  assert.equal(await count({ q: 'ĐẤT' }), 1);
  assert.equal(await count({ q: '%' }), 0);

  for (const bad of [undefined, '{hỏng', {}, { ...movie, title: ' ' }, { ...movie, year: '2023' },
    { ...movie, duration: 0 }, { ...movie, director: null }, { ...movie, poster_url: 'javascript:1' }])
    assert.equal((await call('POST', '/movies', bad)).status, 400);
  assert.equal(await count({}), 1);

  const updated = await call('PUT', path, { ...movie, year: 2024 });
  assert.equal(updated.status, 200);
  assert.equal(updated.body.year, 2024);

  assert.equal((await call('DELETE', path)).status, 204);
  for (const [method, body] of [['GET'], ['PUT', movie], ['DELETE']])
    assert.equal((await call(method, path, body)).status, 404);
  assert.equal((await call('GET', '/movies/abc')).status, 404);
});
