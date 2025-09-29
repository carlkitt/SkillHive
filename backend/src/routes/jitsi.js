const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const { getModeratorToken } = require('../controllers/jitsiController');

// Simple route: GET /api/jitsi/moderator-token?tutor_id=...&room=...
router.get('/moderator-token', auth, getModeratorToken);

module.exports = router;
