
const request = require('supertest');
const app = require('../src/app');

test('GET /health returns ok', async () => {
  const res = await request(app).get('/health');
  expect(res.status).toBe(200);
  expect(res.body.status).toBe('ok');
});
//New
test('GET /files/:key returns a presigned URL that expires in 5 minutes', async () => {
  process.env.BUCKET_NAME = 'test-bucket';
  process.env.AWS_REGION = 'us-east-1';
  process.env.AWS_ACCESS_KEY_ID = 'test';
  process.env.AWS_SECRET_ACCESS_KEY = 'test';

  const res = await request(app).get('/files/report.pdf');
  expect(res.status).toBe(200);
  expect(res.body.url).toContain('test-bucket');
  expect(res.body.url).toContain('X-Amz-Expires=300');
});