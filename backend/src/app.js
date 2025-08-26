// =======================
// Imports (node_modules)
// =======================
const express = require('express');
const cors = require('cors');

// =======================
// Environment Variables
// =======================
require('dotenv').config();


// =======================
// MySQL Pool Setup
// =======================
const { createPool } = require('./utils/mysqlQuery');
const pool = createPool({
    host: 'localhost',
    user: 'root',
    password: '',
    database: 'skillhivedb',
});

// =======================
// Imports (local modules)
// =======================
const authRoutes = require('./routes/auth');
const protectedRoutes = require('./routes/protected');
const shopRoutes = require('./routes/shop');
const userRoutes = require('./routes/user');
const pointsRoutes = require('./routes/points');
const messageRoutes = require('./routes/message');
const paymongoRoutes = require('./routes/paymongo');
const inventoryRoutes = require('./routes/inventory');
const tutorsRoutes = require('./routes/tutors');
const sessionsRoutes = require('./routes/sessions');
const registrationsRoutes = require('./routes/registrations');
const conversationRoutes = require('./routes/conversation');
const availableTimeRoutes = require('./routes/availableTimeRoutes');
const bookingsRoutes = require('./routes/bookings');
const feedbackRoutes = require('./routes/feedback');
const featuredTutorsRoutes = require('./routes/featured_tutors');
const leaderboardRoutes = require('./routes/leaderboard');

// =======================
// App Setup
// =======================
const app = express();
app.use(cors());
app.use(express.json());

// =======================
// Routes
app.use('/api/sessions', sessionsRoutes);
app.use('/api/registrations', registrationsRoutes);
app.use('/api/paymongo', paymongoRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/tutors', tutorsRoutes);
app.use('/api/leaderboard', leaderboardRoutes);
// =======================
app.use('/api', authRoutes);
app.use('/api', protectedRoutes);
app.use('/api/shop', shopRoutes);
app.use('/api/user', userRoutes);
app.use('/api/user', pointsRoutes);
//app.use('/api', availableTimeRoutes);
app.use('/api/feedback', feedbackRoutes);
app.use('/api/featured_tutors', featuredTutorsRoutes);
app.use('/api/conversation', conversationRoutes);
app.use('/api/message', messageRoutes);
app.use('/api', availableTimeRoutes);
app.use('/api/bookings', bookingsRoutes);

// =======================
// Server Start (with WebSocket)
// =======================
const http = require('http');
const { setupWebSocket } = require('./ws');

const server = http.createServer(app);
// attach websocket (in-memory routing)
setupWebSocket(server);

// Ensure necessary conversation tables exist (useful when migrations haven't been run)
async function ensureConversationTables() {
    const { query, pool } = require('./utils/mysqlQuery');
        const sql1 = `CREATE TABLE IF NOT EXISTS \`conversations\` (
                \`conversation_id\` INT(11) NOT NULL AUTO_INCREMENT,
                \`type\` VARCHAR(50) NOT NULL DEFAULT 'direct',
                \`created_at\` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (\`conversation_id\`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;`;

        const sql2 = `CREATE TABLE IF NOT EXISTS \`conversation_participants\` (
                \`id\` INT(11) NOT NULL AUTO_INCREMENT,
                \`conversation_id\` INT(11) NOT NULL,
                \`user_id\` INT(11) NOT NULL,
                PRIMARY KEY (\`id\`),
                KEY \`idx_conv\` (\`conversation_id\`),
                KEY \`idx_user\` (\`user_id\`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;`;

        try {
            await query(pool, sql1);
            await query(pool, sql2);
            console.log('Ensured conversation tables exist');
        } catch (err) {
            console.error('Failed to ensure conversation tables:', err && err.message ? err.message : err);
        }
}

ensureConversationTables().then(() => {
    server.listen(3000, () => console.log('Backend running on http://192.168.31.224:3000'));
}).catch(err => {
    console.error('Startup error ensuring tables:', err && err.message ? err.message : err);
    server.listen(3000, () => console.log('Backend running on http://192.168.31.224:3000'));
});
