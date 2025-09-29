const request = require('supertest');
const app = require('../src/app');
const jwt = require('jsonwebtoken');
const JWT_SECRET = require('../src/config/secret');

describe('GET /api/jitsi/moderator-token', () => {
  it('returns 400 when missing tutor_id', async () => {
    const token = jwt.sign({ userId: '1', role: 'tutor' }, JWT_SECRET);
    const res = await request(app).get('/api/jitsi/moderator-token').set('Authorization', `Bearer ${token}`);
    expect(res.statusCode).toBe(400);
  });

  it('returns 403 when requester is not tutor or admin', async () => {
    const token = jwt.sign({ userId: '2', role: 'student' }, JWT_SECRET);
    const res = await request(app).get('/api/jitsi/moderator-token?tutor_id=1').set('Authorization', `Bearer ${token}`);
    expect(res.statusCode).toBe(403);
  });

  it('returns token for tutor who matches tutor_id', async () => {
    const token = jwt.sign({ userId: '5', role: 'tutor', name: 'Tutor A' }, JWT_SECRET);
    const res = await request(app).get('/api/jitsi/moderator-token?tutor_id=5').set('Authorization', `Bearer ${token}`);
    expect(res.statusCode).toBe(200);
    expect(res.body).toHaveProperty('token');
    expect(typeof res.body.token).toBe('string');
  });

  it('returns token for admin user', async () => {
    const token = jwt.sign({ userId: '9', role: 'admin', name: 'Admin' }, JWT_SECRET);
    const res = await request(app).get('/api/jitsi/moderator-token?tutor_id=5').set('Authorization', `Bearer ${token}`);
    expect(res.statusCode).toBe(200);
    expect(res.body).toHaveProperty('token');
  });
});

describe('Jitsi token contents', () => {
  it('returns a Jitsi JWT with expected header and payload claims', async () => {
    // Ensure env vars used by the controller are present for the test
    process.env.JITSI_DOMAIN = process.env.JITSI_DOMAIN || 'meet.jit.si';
    process.env.JITSI_APP_ID = process.env.JITSI_APP_ID || 'skillhive';
    process.env.JITSI_JWT_SECRET = process.env.JITSI_JWT_SECRET || 'test_jitsi_secret';
    process.env.JITSI_JWT_KID = process.env.JITSI_JWT_KID || 'skillhive-key';

    // Sign a valid requester token (application JWT) so the endpoint authorizes
    const requester = jwt.sign({ userId: '6', role: 'tutor', name: 'Tutor Test' }, JWT_SECRET);

    const roomName = 'skillhive_testroom';
    const res = await request(app)
      .get(`/api/jitsi/moderator-token?room=${roomName}&tutor_id=6`)
      .set('Authorization', `Bearer ${requester}`);

    expect(res.statusCode).toBe(200);
    expect(res.body).toHaveProperty('token');
    const jToken = res.body.token;

    // Decode without verification to inspect header and payload
    const decoded = jwt.decode(jToken, { complete: true });
    expect(decoded).not.toBeNull();

    const header = decoded.header || {};
    const payload = decoded.payload || {};

    // Header should include kid
    expect(header.kid).toBe(process.env.JITSI_JWT_KID);

    // Standard claims
    expect(payload.aud).toBe('jitsi');
    expect(payload.iss).toBe(process.env.JITSI_APP_ID);
    expect(typeof payload.iat).toBe('number');
    expect(typeof payload.nbf).toBe('number');
    expect(typeof payload.exp).toBe('number');
    expect(payload.exp).toBeGreaterThan(payload.iat);

    // Context user
    expect(payload.context).toBeDefined();
    expect(payload.context.user).toBeDefined();
    expect(payload.context.user.moderator).toBe(true);

    // Room claim present
    expect(payload.room).toBe(roomName);
  });
});
