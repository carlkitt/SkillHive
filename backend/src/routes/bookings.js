const express = require('express');
const jwt = require('jsonwebtoken');
const { pool } = require('../models/user') || require('../utils/mysqlQuery');
const JWT_SECRET = require('../config/secret');

const router = express.Router();

// POST /bookings
// Body: { available_time_id: int, session_id?: int }
router.post('/', async (req, res) => {
  const auth = req.headers.authorization;
  if (!auth) return res.status(401).json({ error: 'Missing token' });
  let payload;
  try {
    const token = auth.split(' ')[1];
    payload = jwt.verify(token, JWT_SECRET);
  } catch (err) {
    return res.status(401).json({ error: 'Invalid token' });
  }

  const userId = payload.userId;
  const { available_time_id } = req.body || {};
  if (!available_time_id) return res.status(400).json({ error: 'available_time_id required' });

  try {
    // Start transaction using mysql2 pool
    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();

      // Insert booking
      const insertSql = 'INSERT INTO bookings (available_time_id, user_id, status, booked_at) VALUES (?, ?, ?, NOW())';
      const [ins] = await conn.query(insertSql, [available_time_id, userId.toString(), 'booked']);

      // Increment booked count on available_times
      const updSql = 'UPDATE available_times SET booked = booked + 1 WHERE id = ?';
      await conn.query(updSql, [available_time_id]);

      await conn.commit();
      conn.release();
      return res.status(201).json({ booking_id: ins.insertId || null });
    } catch (err) {
      await conn.rollback();
      conn.release();
      console.error('Booking transaction failed', err);
      return res.status(500).json({ error: 'Server error' });
    }
  } catch (err) {
    console.error('Booking route error', err);
    return res.status(500).json({ error: 'Server error' });
  }
});

module.exports = router;
