const { pool, query } = require('../utils/mysqlQuery');
const router = require('express').Router();

// Route to get all sessions
router.get('/', async (req, res) => {
  try {
    const results = await query(
      pool,
      'SELECT session_id AS id, price, title, tutor_id, skill_tag, successful_sessions, rating, rating_count FROM sessions'
    );
    res.json(results);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});
// backend/src/routes/sessions.js
router.get('/:id', async (req, res) => {
  const { id } = req.params;
  try {
    const results = await query(
      pool,
      'SELECT session_id AS id, price, title, successful_sessions, rating, rating_count FROM sessions WHERE session_id = ?',
      [id]
    );
    if (results.length === 0) return res.status(404).json({ error: 'Not found' });
    res.json(results[0]);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;