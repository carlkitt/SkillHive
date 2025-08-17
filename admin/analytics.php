<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Analytics</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="stylesheet" href="css/index.css">
    <link rel="stylesheet" href="css/analytics.css">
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
            <main class="content" id="main-content" tabindex="-1">
                <h1 class="visually-hidden">Analytics Dashboard</h1>
                <nav aria-label="Analytics quick links" class="analytics-nav" style="margin-bottom:1.5rem;">
                    <a href="#tutor-performance" class="export-btn" tabindex="0">Tutor Performance</a>
                    <a href="#session-counts" class="export-btn" tabindex="0">Session Counts</a>
                    <a href="#user-growth" class="export-btn" tabindex="0">User Growth</a>
                    <a href="#revenue" class="export-btn" tabindex="0">Revenue</a>
                </nav>
                <section class="analytics-grid" aria-label="Analytics overview">
                    <section class="card" id="tutor-performance" role="region" aria-labelledby="tutor-performance-title" tabindex="0">
                        <h2 id="tutor-performance-title">Tutor Performance</h2>
                        <div class="chart-placeholder" aria-label="Tutor Performance Chart" role="img">
                            <canvas id="tutorChart" height="220" aria-label="Tutor Performance Chart Canvas" role="img"></canvas>
                        </div>
                        <ul class="stats-list">
                            <li>Top Tutor: <strong>Jane Tutor</strong></li>
                            <li>Avg. Rating: <strong>4.8/5</strong></li>
                            <li>Sessions Completed: <strong>120</strong></li>
                        </ul>
                        <button class="export-btn" aria-label="Export Tutor Performance data" tabindex="0">&#128190; Export</button>
                    </section>
                    <section class="card" id="session-counts" role="region" aria-labelledby="session-counts-title" tabindex="0">
                        <h2 id="session-counts-title">Session Counts</h2>
                        <div class="chart-placeholder" aria-label="Session Counts Chart" role="img">
                            <canvas id="sessionChart" height="220" aria-label="Session Counts Chart Canvas" role="img"></canvas>
                        </div>
                        <ul class="stats-list">
                            <li>Today: <strong>24</strong></li>
                            <li>This Week: <strong>110</strong></li>
                            <li>This Month: <strong>420</strong></li>
                        </ul>
                        <button class="export-btn" aria-label="Export Session Counts data" tabindex="0">&#128190; Export</button>
                    </section>
                    <section class="card" id="user-growth" role="region" aria-labelledby="user-growth-title" tabindex="0">
                        <h2 id="user-growth-title">User Growth</h2>
                        <div class="chart-placeholder" aria-label="User Growth Chart" role="img">
                            <canvas id="userGrowthChart" height="220" aria-label="User Growth Chart Canvas" role="img"></canvas>
                        </div>
                        <ul class="stats-list">
                            <li>New Users Today: <strong>8</strong></li>
                            <li>Total Users: <strong>383</strong></li>
                        </ul>
                        <button class="export-btn" aria-label="Export User Growth data" tabindex="0">&#128190; Export</button>
                    </section>
                    <section class="card" id="revenue" role="region" aria-labelledby="revenue-title" tabindex="0">
                        <h2 id="revenue-title">Revenue (GCash)</h2>
                        <div class="chart-placeholder" aria-label="Revenue Chart" role="img">
                            <canvas id="revenueChart" height="220" aria-label="Revenue Chart Canvas" role="img"></canvas>
                        </div>
                        <ul class="stats-list">
                            <li>Today: <strong>₱1,200</strong></li>
                            <li>This Month: <strong>₱18,500</strong></li>
                        </ul>
                        <button class="export-btn" aria-label="Export Revenue data" tabindex="0">&#128190; Export</button>
                    </section>
                </section>
            </main>
        </div>
    </div>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <?php
    // Defaults
    $tutorLabels = ['Tutor A','Tutor B','Tutor C','Tutor D','Tutor E'];
    $tutorData = [4.5,4.2,4.8,3.9,4.0];

    $sessionLabels = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    $sessionData = [20,30,25,40,38,15,10];

    $userLabels = ['Jan','Feb','Mar','Apr','May','Jun'];
    $userData = [10,20,30,45,60,80];

    $revenueLabels = ['Week 1','Week 2','Week 3','Week 4'];
    $revenueData = [2500,4200,3800,5000];

    // Try to fetch some real data if available
    try {
        $db = new mysqli('localhost','root','','skillhivedb');
        if (!$db->connect_error) {
            $q = $db->query("SELECT tutor_name, AVG(rating) AS avg_rating FROM tutor_ratings GROUP BY tutor_id ORDER BY avg_rating DESC LIMIT 5");
            if ($q && $q->num_rows) {
                $tutorLabels = [];
                $tutorData = [];
                while ($r = $q->fetch_assoc()) {
                    $tutorLabels[] = htmlspecialchars($r['tutor_name']);
                    $tutorData[] = round((float)$r['avg_rating'],2);
                }
            }

            $q2 = $db->query("SELECT DATE_FORMAT(started_at,'%a') AS day, COUNT(*) AS c FROM sessions WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) GROUP BY DAYOFWEEK(started_at)");
            if ($q2 && $q2->num_rows) {
                $sessionLabels = [];
                $sessionData = [];
                while ($r = $q2->fetch_assoc()) {
                    $sessionLabels[] = htmlspecialchars($r['day']);
                    $sessionData[] = (int)$r['c'];
                }
            }

            $q3 = $db->query("SELECT DATE_FORMAT(created_at, '%b %Y') AS mon, COUNT(*) AS c FROM users WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) GROUP BY mon ORDER BY MIN(created_at)");
            if ($q3 && $q3->num_rows) {
                $userLabels = [];
                $userData = [];
                while ($r = $q3->fetch_assoc()) {
                    $userLabels[] = htmlspecialchars($r['mon']);
                    $userData[] = (int)$r['c'];
                }
            }

            $q4 = $db->query("SELECT WEEK(started_at) AS wk, SUM(amount) AS s FROM payments WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 28 DAY) GROUP BY wk ORDER BY wk");
            if ($q4 && $q4->num_rows) {
                $revenueLabels = [];
                $revenueData = [];
                while ($r = $q4->fetch_assoc()) {
                    $revenueLabels[] = 'W' . (int)$r['wk'];
                    $revenueData[] = (float)$r['s'];
                }
            }

            $db->close();
        }
    } catch (Exception $e) {
        // leave defaults
    }
    ?>

    <script>
        const tutorLabels = <?php echo json_encode($tutorLabels); ?>;
        const tutorData = <?php echo json_encode($tutorData); ?>;
        const sessionLabels = <?php echo json_encode($sessionLabels); ?>;
        const sessionData = <?php echo json_encode($sessionData); ?>;
        const userLabels = <?php echo json_encode($userLabels); ?>;
        const userData = <?php echo json_encode($userData); ?>;
        const revenueLabels = <?php echo json_encode($revenueLabels); ?>;
        const revenueData = <?php echo json_encode($revenueData); ?>;

        // Chart.js global defaults to match site styles
        if (window.Chart) {
            Chart.defaults.font.family = "'Segoe UI', Arial, sans-serif";
            Chart.defaults.color = '#2d3748';
            Chart.defaults.plugins.tooltip.backgroundColor = 'rgba(45,55,72,0.95)';
        }

        document.addEventListener('DOMContentLoaded', function () {
            const tutorCtx = document.getElementById('tutorChart').getContext('2d');
            new Chart(tutorCtx, {type: 'bar', data: {labels: tutorLabels, datasets: [{label: 'Avg Rating', data: tutorData, backgroundColor: 'rgba(54,162,235,0.6)'}]}, options: {maintainAspectRatio:false, scales:{y:{beginAtZero:true}}}});

            const sessionCtx = document.getElementById('sessionChart').getContext('2d');
            new Chart(sessionCtx, {type:'line', data:{labels:sessionLabels, datasets:[{label:'Sessions', data:sessionData, fill:true, backgroundColor:'rgba(75,192,192,0.2)', borderColor:'rgba(75,192,192,1)'}]}, options:{maintainAspectRatio:false, scales:{y:{beginAtZero:true}}}});

            const userCtx = document.getElementById('userGrowthChart').getContext('2d');
            new Chart(userCtx, {type:'line', data:{labels:userLabels, datasets:[{label:'New Users', data:userData, fill:false, borderColor:'rgba(153,102,255,1)'}]}, options:{maintainAspectRatio:false, scales:{y:{beginAtZero:true}}}});

            const revCtx = document.getElementById('revenueChart').getContext('2d');
            new Chart(revCtx, {type:'bar', data:{labels:revenueLabels, datasets:[{label:'Revenue', data:revenueData, backgroundColor:'rgba(255,159,64,0.6)'}]}, options:{maintainAspectRatio:false, scales:{y:{beginAtZero:true}}}});
        });
    </script>
</body>
</html>
