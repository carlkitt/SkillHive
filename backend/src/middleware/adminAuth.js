const jwt = require('jsonwebtoken');
const JWT_SECRET = require('../config/secret');

// Simple admin-check middleware
// Verifies Authorization: Bearer <token>
// Expects token payload to include either role: 'admin' or isAdmin: true
module.exports = function requireAdmin(req, res, next) {
  try {
    const auth = req.headers.authorization;
    if (!auth) return res.status(401).json({ error: 'Missing token' });
    const parts = auth.split(' ');
    if (parts.length !== 2) return res.status(401).json({ error: 'Invalid authorization header' });
    const token = parts[1];
    let payload;
    try {
      payload = jwt.verify(token, JWT_SECRET);
    } catch (err) {
      return res.status(401).json({ error: 'Invalid token' });
    }
    // allow admin by role or isAdmin flag
    if (payload && (payload.role === 'admin' || payload.isAdmin === true)) {
      // attach user payload for downstream handlers
      req.user = payload;
      return next();
    }
    return res.status(403).json({ error: 'Admin privileges required' });
  } catch (err) {
    console.error('Admin auth error', err && err.message ? err.message : err);
    return res.status(500).json({ error: 'Auth failure' });
  }
};
