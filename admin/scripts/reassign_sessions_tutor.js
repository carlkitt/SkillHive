/*
  Usage:
    node reassign_sessions_tutor.js <fromId> <toId> [--apply]

  Without --apply the script will only print the number of affected rows
  and example UPDATE statement (dry-run). With --apply it will execute the
  UPDATE. This script reads DB connection info from environment variables
  matching the backend application's config.
*/

const mysql = require('mysql2/promise');

async function main() {
  const args = process.argv.slice(2);
  if (args.length < 2) {
    console.error('Usage: node reassign_sessions_tutor.js <fromId> <toId> [--apply]');
    process.exit(2);
  }
  const fromId = parseInt(args[0], 10);
  const toId = parseInt(args[1], 10);
  const apply = args.includes('--apply');

  const dbHost = process.env.DB_HOST || process.env.MYSQL_HOST || 'localhost';
  const dbUser = process.env.DB_USER || process.env.MYSQL_USER || 'root';
  const dbPass = process.env.DB_PASS || process.env.MYSQL_PASSWORD || '';
  const dbName = process.env.DB_NAME || process.env.MYSQL_DB || 'skillhivedb';

  const conn = await mysql.createConnection({ host: dbHost, user: dbUser, password: dbPass, database: dbName });

  try {
    // Count sessions that currently resolve to the tutor with id = fromId
    const [rows] = await conn.execute(
      `SELECT COUNT(*) AS cnt FROM sessions s
       JOIN tutors t ON (t.id = s.tutor_id OR t.user_id = s.tutor_id)
       WHERE t.id = ?`,
      [fromId]
    );
    const cnt = rows[0].cnt || 0;
    console.log(`Sessions that currently map to tutors.id=${fromId}: ${cnt}`);

    if (!apply) {
      console.log('\nDry-run mode. To apply the change run with --apply.');
      console.log('Example SQL:');
      console.log(`  UPDATE sessions s JOIN tutors t ON (t.id = s.tutor_id OR t.user_id = s.tutor_id) SET s.tutor_id = ${toId} WHERE t.id = ${fromId};`);
      process.exit(0);
    }

    const [res] = await conn.execute(
      `UPDATE sessions s
       JOIN tutors t ON (t.id = s.tutor_id OR t.user_id = s.tutor_id)
       SET s.tutor_id = ?
       WHERE t.id = ?`,
      [toId, fromId]
    );
    console.log(`Updated rows: ${res.affectedRows}`);
  } catch (err) {
    console.error('Error:', err.message || err);
    process.exit(1);
  } finally {
    await conn.end();
  }
}

main();
