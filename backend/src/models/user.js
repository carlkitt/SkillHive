// Deduct points from user in gamification table
async function deductPoints(userId, cost) {
  const [result] = await pool.query(
    'UPDATE gamification SET points = points - ? WHERE user_id = ? AND points >= ?',
    [cost, userId, cost]
  );
  return result;
}
// Use MySQL database for users
const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  host: 'localhost', // or your DB host
  user: 'root',      // your DB user
  password: '',      // your DB password
  database: 'skillhivedb',
});

async function getUsers() {
  const [rows] = await pool.query('SELECT * FROM users');
  return rows;
}

async function findUserByCredentials(username, password) {
  const [rows] = await pool.query(
    'SELECT * FROM users WHERE username = ? AND PASSWORD = ?',
    [username, password]
  );
  return rows[0]; // returns user object if found, else undefined
}

// Fetch user stats (xp, points, level) by user_id from gamification table
async function getUserStatsById(userId) {
  try {
    const [rows] = await pool.query(
      `SELECT g.xp AS exp, g.points, g.level, u.full_name, u.profile_pic_url
       FROM gamification g
       JOIN users u ON g.user_id = u.user_id
       WHERE g.user_id = ?`,
      [userId]
    );
    return rows[0]; // returns stats object if found, else undefined
  } catch (err) {
    console.error('SQL error in getUserStatsById:', err);
    throw err;
  }
}

module.exports = {
  getUsers,
  findUserByCredentials,
  getUserStatsById,
  deductPoints,
  pool,
};
