<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Reports</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <link rel="stylesheet" href="css/index.css">
        <link rel="stylesheet" href="css/reports.css">
    
</head>
<body>
    <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
        <div class="main">
            <header class="topbar" aria-label="Top bar">
                <div>
                    <strong>Welcome, Admin</strong>
                </div>
                <div class="actions">
                    <button class="alert" aria-label="Notifications">&#128276;</button>
                    <button class="alert" aria-label="Quick Actions">&#9881;</button>
                </div>
            </header>
            <main class="content">
                <div class="section-header">
                    <h2>Downloadable PDF Reports</h2>
                </div>
                <div class="reports-grid">
                    <section class="card">
                        <h3>Session Report</h3>
                        <div class="desc">Download a summary of all tutoring sessions, including dates, tutors, learners, and session outcomes.</div>
                        <button class="download"><span>&#128190;</span>Download Session Report</button>
                    </section>
                    <section class="card">
                        <h3>Payment Report</h3>
                        <div class="desc">Download a detailed report of all payment transactions, including payouts and learner payments.</div>
                        <button class="download"><span>&#128190;</span>Download Payment Report</button>
                    </section>
                </div>
            </main>
        </div>
    </div>
</body>
</html>
