const request = require('supertest');
const app = require('../src/app');

describe('API', () => {
  test('GET /health renvoie ok', async () => {
    const res = await request(app).get('/health');
    expect(res.statusCode).toBe(200);
    expect(res.body.status).toBe('ok');
  });

  test('GET /api/hello renvoie un message', async () => {
    const res = await request(app).get('/api/hello');
    expect(res.body.message).toMatch(/Bonjour/);
  });
});
