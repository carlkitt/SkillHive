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
//const availableTimeRoutes = require('./availableTimeRoutes');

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
//app.use('/api', availableTimeRoutes);

// =======================
// Server Start
// =======================
app.listen(3000, () => console.log('Backend running on http://192.168.31.224:3000'));