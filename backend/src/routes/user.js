const express = require('express');
const router = express.Router();
const users = require('../models/user');
const jwt = require('jsonwebtoken');
const { query, pool } = require('../utils/mysqlQuery');
const JWT_SECRET = require('../config/secret');

// GET /api/user - return all users
router.get('/', async (req, res) => {
  try {
    const allUsers = await users.getAllUsers();
    res.json(allUsers);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// GET /api/user/search?q=... - search users by id, username or full_name
router.get('/search', async (req, res) => {
  const q = (req.query.q || '').toString().trim();
  if (!q) return res.json([]);
  try {
    const like = `%${q}%`;
    // Use the exported pool from the users model to run a safe parameterized query
    const [rows] = await users.pool.query(
      'SELECT * FROM users WHERE user_id = ? OR username LIKE ? OR full_name LIKE ? LIMIT 50',
      [q, like, like]
    );
    if (!rows || rows.length === 0) return res.status(404 ).json({ error: 'User not found' });
    const mapped = rows.map(r => {
      const normalized = Object.assign({}, r);
      normalized.id = r.user_id ?? r.id ?? '';
      normalized.profile_pic_url = (r.profile_pic_url || r.profile_pic || r.profile_picture || '').toString();
      return normalized;
    });
    res.json(mapped);
  } catch (err) {
    console.error('Error searching users:', err);
    res.status(500).json({ error: 'Server error' });
  }
});

// GET /api/user/:id - return single user
router.get('/:id', async (req, res) => {
  const { id } = req.params;
  try {
    const user = await users.getUserById(id);
    if (!user) return res.status(404).json({ error: 'User not found' });

    // Normalize common profile fields so frontend can rely on consistent keys
    const normalized = Object.assign({}, user);
    normalized.id = user.user_id ?? user.id ?? '';
    normalized.profile_pic_url = (user.profile_pic_url || user.profile_pic || user.profile_picture || '').toString();
    // If your DB has a different column for border/badge adjust mappings here
    normalized.profile_border_url = (user.profile_border_url || user.profile_border || '').toString();
    // Map current_badge or badge_url to badge_url
    normalized.badge_url = (user.badge_url || user.current_badge || user.badge || '').toString();

    // Return consistent object wrapper
    res.json({ user: normalized });
  } catch (err) {
    console.error('Error fetching user by id:', err);
    res.status(500).json({ error: 'Server error' });
  }
});

// GET /api/user/:user_id/stats
router.get('/:user_id/stats', async (req, res) => {
  const { user_id } = req.params;
  try {
    const stats = await users.getUserStatsById(user_id);
    if (!stats) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json(stats);
  } catch (err) {
    console.error('Error fetching user stats:', err);
    res.status(500).json({ error: 'Server error' });
  }
});

// POST /api/user/status - update a user's status (requires Authorization Bearer token)
router.post('/status', async (req, res) => {
  const auth = req.headers.authorization;
  if (!auth) return res.status(401).json({ error: 'Missing token' });

  let payload;
  try {
    const token = auth.split(' ')[1];
    payload = jwt.verify(token, JWT_SECRET);
  } catch (err) {
    console.error('User status jwt verify error:', err && err.message ? err.message : err);
    return res.status(401).json({ error: 'Invalid token' });
  }

  const fromUserId = payload.userId;
  const { user_id, status } = req.body || {};
  const targetId = user_id || fromUserId;

  if (!status) return res.status(400).json({ error: 'Missing status' });

  try {
    // Update STATUS column (database uses STATUS in several queries)
    const sql = 'UPDATE users SET STATUS = ? WHERE user_id = ?';
    await query(pool, sql, [status, targetId]);
    return res.json({ ok: true, user_id: targetId, status });
  } catch (err) {
    console.error('Error updating user status:', err && err.message ? err.message : err);
    return res.status(500).json({ error: 'Server error' });
  }
});

// PATCH /api/user/:id - update allowed profile fields for the authenticated user
router.patch('/:id', async (req, res) => {
  const auth = req.headers.authorization;
  if (!auth) return res.status(401).json({ error: 'Missing token' });

  let payload;
  try {
    const token = auth.split(' ')[1];
    payload = jwt.verify(token, JWT_SECRET);
  } catch (err) {
    console.error('User PATCH jwt verify error:', err && err.message ? err.message : err);
    return res.status(401).json({ error: 'Invalid token' });
  }

  const { id } = req.params;
  const callingUserId = payload.userId && payload.userId.toString ? payload.userId.toString() : String(payload.userId);
  if (!callingUserId || callingUserId !== id.toString()) {
    return res.status(403).json({ error: 'Forbidden: can only update own profile' });
  }

  const allowed = ['username', 'email', 'contact_num', 'full_name', 'profile_pic_url'];
  const updates = [];
  const params = [];
  for (const k of allowed) {
    if (req.body && Object.prototype.hasOwnProperty.call(req.body, k)) {
      updates.push(`${k} = ?`);
      params.push(req.body[k]);
    }
  }

  if (updates.length === 0) return res.status(400).json({ error: 'No updatable fields provided' });

  try {
    const sql = `UPDATE users SET ${updates.join(', ')} WHERE user_id = ?`;
    params.push(id);
    await query(pool, sql, params);
    return res.json({ ok: true, user_id: id });
  } catch (err) {
    console.error('Error updating user profile:', err && err.message ? err.message : err);
    return res.status(500).json({ error: 'Server error' });
  }
});

module.exports = router;
