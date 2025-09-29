const jwt = require('jsonwebtoken');
const JWT_SECRET = require('../config/secret');

// Express middleware: verifies Authorization: Bearer <token>
// Attaches req.user = decodedPayload when valid, otherwise returns 401.
module.exports = async function authMiddleware(req, res, next) {
  try {
    const auth = req.headers.authorization;
    if (!auth) return res.status(401).json({ error: 'Missing token' });
    const token = (auth.split(' ')[1] || '').toString();
    if (!token) return res.status(401).json({ error: 'Missing token' });
    let payload;
    try {
      payload = jwt.verify(token, JWT_SECRET);
    } catch (err) {
      return res.status(401).json({ error: 'Invalid token' });
    }
    req.user = payload;
    next();
  } catch (err) {
    console.error('Auth middleware error', err && err.message ? err.message : err);
    return res.status(500).json({ error: 'Server error' });
  }
};
