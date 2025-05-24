const express = require('express');
const jwt = require('jsonwebtoken');
const users = require('../models/user');
const JWT_SECRET = require('../config/secret');

const router = express.Router();

router.post('/login', async (req, res) => {
  const { username, password } = req.body;
  console.log('Received username:', username);
  console.log('Received password:', password);
  const user = users.find(u => u.username === username);
  if (!user) {
    console.log('User not found');
    return res.status(401).json({ message: 'Invalid credentials' });
  }

  // Plaintext password check for testing
  const valid = password === user.password;
  console.log('Password valid:', valid);
  if (!valid) {
    console.log('Password mismatch');
    return res.status(401).json({ message: 'Invalid credentials' });
  }

  const token = jwt.sign({ userId: user.id, username: user.username }, JWT_SECRET, { expiresIn: '1h' });
  res.json({ token });
});

module.exports = router;
