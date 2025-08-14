const express = require('express');
const router = express.Router();
const users = require('../models/user');

// GET /api/user - return all users
router.get('/', async (req, res) => {
  try {
    const allUsers = await users.getAllUsers();
    res.json(allUsers);
  } catch (err) {
    res.status(500).json({ error: err.message });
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

module.exports = router;
