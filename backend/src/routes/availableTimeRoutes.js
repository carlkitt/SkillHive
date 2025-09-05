const express = require('express');
const router = express.Router();
const mysql = require('mysql2/promise');

// Create a MySQL connection pool
const pool = mysql.createPool({
   host: process.env.DB_HOST || 'localhost',
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'skillhivedb',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

const requireAdmin = require('../middleware/adminAuth');

// GET /available-times
router.get('/available-times', async (req, res) => {
  try {
    // Optional filtering by session_id so frontend can request only slots for a given session
    const { session_id } = req.query || {};
    let rows;
    if (session_id) {
      const [r] = await pool.query(
        'SELECT id, session_id, day, time, booked, capacity, ongoing, topic_title, topic_description FROM available_times WHERE session_id = ?',
        [session_id]
      );
      rows = r;
    } else {
      const [r] = await pool.query(
        'SELECT id, session_id, day, time, booked, capacity, ongoing, topic_title, topic_description FROM available_times'
      );
      rows = r;
    }

    // Normalize column names (some DB exports may use different casing)
    const mapped = rows.map(r => ({
      id: r.id || r.ID || r.available_time_id || null,
      session_id: r.session_id || r.SESSION_ID || null,
      day: r.day,
      time: r.time,
      booked: r.booked || 0,
      capacity: r.capacity || 0,
      ongoing: !!r.ongoing,
      topic_title: r.topic_title || r.topicTitle || r.title || '',
      topic_description: r.topic_description || r.topicDescription || r.description || '',
    }));
    res.json(mapped);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Database query failed' });
  }
});

// PUT /available-times/:id/topic
// Body: { topic_title: string, topic_description: string }
router.put('/available-times/:id/topic', requireAdmin, async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (!id) return res.status(400).json({ error: 'Invalid id' });
    const { topic_title, topic_description } = req.body || {};
    // Normalize inputs to strings (avoid nulls)
    const tt = (topic_title || '').toString();
    const td = (topic_description || '').toString();

    const [result] = await pool.query(
      'UPDATE available_times SET topic_title = ?, topic_description = ? WHERE id = ?',
      [tt, td, id]
    );

    // Return the updated row if available
    const [rows] = await pool.query('SELECT id, session_id, day, time, booked, capacity, ongoing, topic_title, topic_description FROM available_times WHERE id = ?', [id]);
    if (!rows || rows.length === 0) return res.status(404).json({ error: 'Not found' });
    const r = rows[0];
    return res.json({
      id: r.id || null,
      session_id: r.session_id || null,
      day: r.day,
      time: r.time,
      booked: r.booked || 0,
      capacity: r.capacity || 0,
      ongoing: !!r.ongoing,
      topic_title: r.topic_title || r.topicTitle || '',
      topic_description: r.topic_description || r.topicDescription || '',
    });
  } catch (err) {
    console.error('Failed to update topic for available_time:', err && err.message ? err.message : err);
    res.status(500).json({ error: 'Update failed' });
  }
});

module.exports = router;