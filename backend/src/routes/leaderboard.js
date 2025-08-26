const express = require('express');
const router = express.Router();
const { query, pool } = require('../utils/mysqlQuery');

// GET /leaderboard?role=tutor|student&college=ALL|CCS&sort=sessions|rating|overall
router.get('/', async (req, res) => {
  try {
    const role = (req.query.role || 'tutor').toLowerCase();
    const college = (req.query.college || 'ALL');
    const sort = (req.query.sort || 'overall');

    // Build base WHERE
    const whereClauses = [];
    const params = [];
    if (role) {
      whereClauses.push('LOWER(u.role) = ?');
      params.push(role);
    }
    if (college && college !== 'ALL') {
      // college is now stored on users table as `college`
      whereClauses.push('(u.college = ? OR u.college IS NULL)');
      params.push(college);
    }

    const whereSql = whereClauses.length > 0 ? ('WHERE ' + whereClauses.join(' AND ')) : '';

    // Main query: select users and compute session counts via correlated subquery.
    // Use college from users table (u.college) and tutors to get ratings.
    const sql = `
      SELECT
        u.user_id AS id,
        COALESCE(u.full_name, '') AS name,
        COALESCE(u.year_level, '') AS year,
        COALESCE(u.course, '') AS course,
        COALESCE(NULLIF(u.college, ''), 'Unknown') AS college,
        COALESCE(u.profile_pic_url, '') AS profile_pic_url,
        COALESCE(t.rating, 0) AS rating,
        (
          SELECT COUNT(*) FROM sessions s
          LEFT JOIN tutors tt ON tt.id = s.tutor_id
          WHERE s.tutor_id = u.user_id OR tt.user_id = u.user_id
        ) AS sessions
      FROM users u
      LEFT JOIN tutors t ON t.user_id = u.user_id
      ${whereSql}
      LIMIT 200
    `;

    let results = await query(pool, sql, params);

    // Compute derived metrics and sort in JS for flexibility
    results = results.map(r => ({
      id: r.id,
      name: r.name,
      year: r.year,
      course: r.course,
      college: r.college,
      profile_pic_url: r.profile_pic_url,
      sessions: Number(r.sessions) || 0,
      rating: Number(r.rating) || 0,
      points: (Number(r.sessions) || 0) * 10,
      overall: (Number(r.sessions) || 0) * (Number(r.rating) || 0),
    }));

    if (sort === 'sessions') {
      results.sort((a, b) => b.sessions - a.sessions);
    } else if (sort === 'rating') {
      results.sort((a, b) => b.rating - a.rating);
    } else {
      results.sort((a, b) => b.overall - a.overall);
    }

    res.json(results);
  } catch (err) {
    console.error('Error in leaderboard route', err && err.message ? err.message : err);
    res.status(500).json({ error: 'Server error' });
  }
});

module.exports = router;
