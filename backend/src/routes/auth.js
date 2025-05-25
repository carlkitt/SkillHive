const express = require('express');
const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const rateLimit = require('express-rate-limit');
const users = require('../models/user');
const JWT_SECRET = require('../config/secret');

const router = express.Router();

// Add rate limiter: max 5 requests per minute per IP
const loginLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 5,
  message: { error: 'Too many login attempts. Please try again later.' }
});

router.post('/login', loginLimiter, async (req, res) => {
  const { username, password } = req.body;
  console.log('Received username:', username);
  console.log('Received password:', password);

  if (!password) {
    console.log('No password provided');
    return res.status(400).json({ error: 'Password is required.' });
  }

  const user = users.find(u => u.username === username);
  if (!user) {
    console.log('User not found');
    return res.status(401).json({ error: 'Invalid credentials.' });
  }

  // Direct password comparison (no hash)
  let valid = user.password && password === user.password;
  console.log('Password valid:', valid);
  if (!valid) {
    console.log('Password mismatch');
    return res.status(401).json({ error: 'Invalid credentials.' });
  }

  const token = jwt.sign({ userId: user.id, username: user.username }, JWT_SECRET, { expiresIn: '1h' });
  res.json({ token });
});

module.exports = router;
