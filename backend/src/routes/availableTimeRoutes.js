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
    const [rows] = await pool.query(
      'SELECT day, time, booked, capacity, ongoing FROM available_times'
    );
    res.json(rows);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Database query failed' });
  }
});

module.exports = router;