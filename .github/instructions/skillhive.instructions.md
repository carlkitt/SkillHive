---
applyTo: '**'
---
You are helping me build a full-stack application using Flutter (frontend), Node.js with Express (backend), and MySQL (database).

Please follow these guidelines:

🔹 General Rules

Write clean, readable, and beginner-friendly code with proper comments.

Use consistent naming conventions (camelCase for variables/functions, PascalCase for classes).

Always format code properly and avoid unnecessary complexity.

Include short docstrings or inline comments explaining key parts.

🔹 Flutter (Frontend)

Organize code into lib/ with subfolders:

lib/screens/ → UI screens

lib/widgets/ → reusable widgets

lib/models/ → data models

lib/services/ → API calls (using http package)

lib/utils/ → constants, helpers

Use MaterialApp, clean widget trees, and avoid deeply nested code (extract into widgets).

API calls should be abstracted in service files (no direct http calls inside UI).

Do not store images or static assets in Flutter. Always fetch from backend URLs.

🔹 Node.js (Backend with Express)

Organize code into:

backend/
├── src/
│   ├── config/       # DB connection, environment
│   ├── routes/       # Express routes
│   ├── controllers/  # Route logic
│   ├── models/       # MySQL queries or ORM models
│   ├── middleware/   # Auth, validation
│   ├── utils/        # Helpers
│   └── assets/       # Images, uploads, static files
├── package.json
└── server.js


Use dotenv for environment variables.

Use async/await with proper error handling (try/catch).

Write modular, reusable route/controller functions.

Serve static files (assets) with Express middleware:

app.use('/assets', express.static(path.join(__dirname, 'src/assets')));


For user uploads (e.g., profile pictures), use multer middleware and save them into src/assets/uploads/.

🔹 MySQL (Database)

Use a db.js (inside config/) for handling MySQL connection.

Prefer using parameterized queries to prevent SQL injection.

Keep SQL queries inside model files, not controllers.

Example structure:

src/models/userModel.js → queries for user table

src/models/postModel.js → queries for posts

🔹 Extra

Always separate logic from presentation (UI vs. backend).

Follow REST API best practices (/api/v1/resource).

Suggest folder/file names if missing.

Make the project scalable and maintainable for future growth.

🔑 Final Reminder: Always generate code that is professional, clean, and easy for beginners to understand.