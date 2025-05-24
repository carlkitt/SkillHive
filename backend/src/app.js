// =======================
// Imports (node_modules)
// =======================
const express = require('express');
const cors = require('cors');

// =======================
// Imports (local modules)
// =======================
const authRoutes = require('./routes/auth');
const protectedRoutes = require('./routes/protected');

// =======================
// App Setup
// =======================
const app = express();
app.use(cors());
app.use(express.json());

// =======================
// Routes
// =======================
app.use('/api', authRoutes);
app.use('/api', protectedRoutes);

// =======================
// Server Start
// =======================
app.listen(3000, () => console.log('Backend running on http://192.168.31.224:3000'));