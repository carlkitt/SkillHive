const jwt = require('jsonwebtoken');
const JWT_SECRET = require('../config/secret');

// GET /api/jitsi/moderator-token?tutor_id=...&room=...
exports.getModeratorToken = async (req, res) => {
  try {
    // Prefer middleware-provided req.user; fall back to inline verification for backwards compatibility
    let payload = req.user;
    if (!payload) {
      const auth = req.headers.authorization;
      if (!auth) return res.status(401).json({ error: 'Missing token' });
      try {
        const token = auth.split(' ')[1];
        payload = jwt.verify(token, JWT_SECRET);
      } catch (err) {
        return res.status(401).json({ error: 'Invalid token' });
      }
    }

    const requesterId = (payload && (payload.userId || payload.id || payload.user_id)) ? (payload.userId || payload.id || payload.user_id).toString() : null;
    const requesterRole = (payload && (payload.role || payload.roles || payload.userRole || payload.type)) ? (payload.role || payload.roles || payload.userRole || payload.type) : null;

    const tutorId = (req.query.tutor_id || req.query.tutor || req.query.id || req.query.user_id || '') .toString();
    const room = (req.query.room || req.query.r || '').toString();

    if (!tutorId) return res.status(400).json({ error: 'tutor_id required' });

    // Allow if requester is the tutor or an admin
    let isAllowed = false;
    try {
      if (requesterId && requesterId === tutorId) isAllowed = true;
      if (!isAllowed && requesterRole) {
        const rr = (typeof requesterRole === 'string') ? requesterRole.toLowerCase() : JSON.stringify(requesterRole).toLowerCase();
        if (rr.includes('admin') || rr.includes('administrator')) isAllowed = true;
      }
      if (!isAllowed && (payload && (payload.isAdmin === true || payload.is_admin === true || payload.admin === true))) isAllowed = true;
    } catch (e) {
      // ignore
    }

    if (!isAllowed) return res.status(403).json({ error: 'forbidden' });

    // Ensure Jitsi signing secret and domain set
    const domain = process.env.JITSI_DOMAIN;
    const appId = process.env.JITSI_APP_ID || 'skillhive';
    const secret = process.env.JITSI_JWT_SECRET;
    if (!domain || !secret) {
      return res.status(500).json({ error: 'Jitsi not configured' });
    }

    const now = Math.floor(Date.now() / 1000);
    const exp = now + (60 * 60); // 1 hour

    const userName = (payload && (payload.name || payload.full_name || payload.fullName || payload.username)) ? (payload.name || payload.full_name || payload.fullName || payload.username) : 'Tutor';
    const userEmail = (payload && (payload.email || payload.user_email)) ? (payload.email || payload.user_email) : '';

    const jitsiPayload = {
      aud: 'jitsi',
      iss: appId,
      sub: domain,
      iat: now,
      nbf: now,
      exp: exp,
      context: {
        user: {
          id: requesterId || tutorId,
          name: userName,
          email: userEmail,
          moderator: true,
        }
      }
    };

    // Optionally include room in payload to scope token
    if (room && room.length > 0) {
      // Jitsi will accept a `room` claim; keep it top-level and in context for compatibility
      jitsiPayload.room = room;
      jitsiPayload.context.room = room;
    }

    // Include a key id (kid) in the JWT header so prosody/Jitsi can identify the key.
    const keyId = process.env.JITSI_JWT_KID || process.env.JITSI_KEY_ID || 'skillhive-key';

    const token = jwt.sign(jitsiPayload, secret, { algorithm: 'HS256', keyid: keyId });
    return res.json({ token });
  } catch (err) {
    console.error('Jitsi moderator token error', err && err.message ? err.message : err);
    return res.status(500).json({ error: 'internal' });
  }
};
