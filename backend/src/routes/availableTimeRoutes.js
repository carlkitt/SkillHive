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

// GET /available-times
router.get('/available-times', async (req, res) => {
  try {
    // Optional filtering by session_id so frontend can request only slots for a given session
    const { session_id } = req.query || {};
    let rows;
    if (session_id) {
      const [r] = await pool.query(
        'SELECT id, session_id, day, time, booked, capacity, ongoing FROM available_times WHERE session_id = ?',
        [session_id]
      );
      rows = r;
    } else {
      const [r] = await pool.query(
        'SELECT id, session_id, day, time, booked, capacity, ongoing FROM available_times'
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
    }));
    res.json(mapped);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Database query failed' });
  }
});

module.exports = router;