<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Session Monitoring</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <!-- shared admin styles -->
    <link rel="stylesheet" href="css/index.css">
    <!-- page-specific styles -->
    <link rel="stylesheet" href="css/session-monitoring.css">
</head>
<body>
    <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
        <div class="main">
            <header class="topbar" aria-label="Top bar">
                <div class="left">
                    <span class="admin">&#128100; Session Monitoring</span>
                </div>
                <div class="actions">
                    <button class="alert" aria-label="Notifications">&#128276;</button>
                    <button class="alert" aria-label="Quick Actions">&#9881;</button>
                </div>
            </header>
            <main class="content">
                <div class="section-header">
                    <h2>Live Sessions</h2>
                </div>
                <div class="live-sessions">
                    <div class="session-card">
                        <div class="meta">
                            <div class="title">Basic Math with Tutor #42</div>
                            <div class="participants">Learner: anne@example.com</div>
                        </div>
                        <div class="controls">
                            <button>Join</button>
                            <button>End</button>
                        </div>
                    </div>
                    <div class="session-card">
                        <div class="meta">
                            <div class="title">English Conversation with Tutor #7</div>
                            <div class="participants">Learner: bob@example.com</div>
                        </div>
                        <div class="controls">
                            <button>Join</button>
                            <button>End</button>
                        </div>
                    </div>
                </div>
            </main>
        </div>
    </div>
</body>
</html>
