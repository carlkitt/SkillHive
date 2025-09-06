const { pool, query } = require('../utils/mysqlQuery');
const router = require('express').Router();

// GET /api/categories -> list categories
router.get('/', async (req, res) => {
  try {
    const sql = `SELECT id, slug, name, description, image_url, created_at, updated_at FROM categories ORDER BY name`;
    const rows = await query(pool, sql);
    return res.json(rows || []);
  } catch (err) {
    console.error('Error fetching categories', err);
    return res.status(500).json({ error: err && err.message ? err.message : 'Server error' });
  }
});

// POST /api/categories -> create a category
// Body: { name: string, slug?: string, description?: string, image_url?: string }
router.post('/', async (req, res) => {
  const { name, slug, description, image_url } = req.body || {};
  if (!name || name.toString().trim().length === 0) {
    return res.status(400).json({ error: 'name is required' });
  }
  try {
    const sql = 'INSERT INTO categories (slug, name, description, image_url, created_at, updated_at) VALUES (?, ?, ?, ?, NOW(), NOW())';
    const params = [slug || null, name.toString().trim(), description || null, image_url || null];
    const result = await query(pool, sql, params);
    // mysql2/mysql result for insert may include insertId on the result object
    const insertId = (result && result.insertId) ? result.insertId : (Array.isArray(result) && result[0] && result[0].insertId ? result[0].insertId : null);
    return res.status(201).json({ id: insertId });
  } catch (err) {
    console.error('Error creating category', err);
    if (err && err.code === 'ER_DUP_ENTRY') return res.status(409).json({ error: 'Category exists' });
    return res.status(500).json({ error: err && err.message ? err.message : 'Server error' });
  }
});

module.exports = router;
