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

module.exports = {
  getUsers,
  findUserByCredentials,
  pool,
};
