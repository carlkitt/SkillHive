<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin Dashboard</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="stylesheet" href="css/index.css">
    <script>
        // function toggleSidebar() {
        //     document.querySelector('.sidebar').classList.toggle('collapsed');
        // }
    </script>
</head>
<body>
    <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
        <div class="main">
            <header class="topbar" aria-label="Top bar">
                <div class="left">
                    <span class="admin">&#128100; Welcome, Admin</span>
                </div>
                <div class="actions">
                    <button class="alert" aria-label="Notifications">&#128276;</button>
                    <button class="settings" aria-label="Settings">&#9881;</button>
                </div>
            </header>
            <main class="content">
                <div class="metrics-grid">
                    <div class="metric-card">
                        <div class="icon">&#128221;</div>
                        <div class="heading">Pending Registrations</div>
                        <?php
                        $c = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($c->connect_error) {
                            echo '<div class="number">0</div>';
                        } else {
                            $r1 = $c->query("SELECT COUNT(*) AS c FROM pending_registrations WHERE status='pending' AND role='student'");
                            $r2 = $c->query("SELECT COUNT(*) AS c FROM pending_registrations WHERE status='pending' AND role='tutor'");
                            $srow = $r1 ? $r1->fetch_assoc() : ['c' => 0];
                            $trow = $r2 ? $r2->fetch_assoc() : ['c' => 0];
                            echo '<div class="number">Students: ' . $srow['c'] . ' &nbsp; Tutors: ' . $trow['c'] . '</div>';
                            $c->close();
                        }
                        ?>
                        <a href="pending_registrations.php">
                            <button class="action-btn">&#128221; Review Pending Registrations</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128250;</div>
                        <div class="heading">Active Sessions</div>
                        <div class="number">12</div>
                        <a href="session-monitoring.html">
                            <button class="action-btn">&#128065; View Sessions</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128200;</div>
                        <div class="heading">Revenue (GCash)</div>
                        <div class="number">₱18,500</div>
                        <a href="payments.html">
                            <button class="action-btn">&#128179; View Transactions</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#127891;</div>
                        <div class="heading">Enrolled Students</div>
                        <?php
                        $ec = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($ec->connect_error) {
                            echo '<div class="number">0</div>';
                        } else {
                            $resE = $ec->query("SELECT COUNT(*) AS c FROM enrolled_students WHERE is_active=1");
                            $erow = $resE ? $resE->fetch_assoc() : ['c' => 0];
                            echo '<div class="number">' . $erow['c'] . '</div>';
                            $ec->close();
                        }
                        ?>
                        <a href="enrolled_students.php">
                            <button class="action-btn">&#127891; Manage Enrolled</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128269;</div>
                        <div class="heading">Compare Registrations</div>
                        <div class="number">Quick reconcile</div>
                        <a href="compare_registrations.php">
                            <button class="action-btn">&#128269; Reconcile Pending</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128101;</div>
                        <div class="heading">Learners</div>
                        <?php
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            echo '<div class="number">0</div>';
                        } else {
                            $result = $conn->query("SELECT COUNT(*) AS student_count FROM users WHERE role='student'");
                            $row = $result ? $result->fetch_assoc() : ['student_count' => 0];
                            echo '<div class="number">' . $row['student_count'] . '</div>';
                            $conn->close();
                        }
                        ?>
                        <a href="user-management.html">
                            <button class="action-btn">&#128101; Manage Users</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128101;</div>
                        <div class="heading">Tutors</div>
                        <?php
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            echo '<div class="number">0</div>';
                        } else {
                            $result = $conn->query("SELECT COUNT(*) AS tutor_count FROM users WHERE role='tutor'");
                            $row = $result ? $result->fetch_assoc() : ['tutor_count' => 0];
                            echo '<div class="number">' . $row['tutor_count'] . '</div>';
                            $conn->close();
                        }
                        ?>
                        <a href="user-management.php">
                            <button class="action-btn">&#128101; Manage Users</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128196;</div>
                        <div class="heading">PDF Reports</div>
                        <div class="number">2</div>
                        <a href="reports.html">
                            <button class="action-btn">&#128190; Download Reports</button>
                        </a>
                    </div>
                    <div class="metric-card">
                        <div class="icon">&#128276;</div>
                        <div class="heading">Unread Notifications</div>
                        <div class="number">3</div>
                        <a href="notifications.html">
                            <button class="action-btn">&#128276; Manage Notifications</button>
                        </a>
                    </div>
                </div>
                <div class="charts-grid">
                    <div class="chart-card">
                        <div class="chart-title">&#128200; Tutor Performance</div>
                        <div class="chart-placeholder">
                            <canvas id="tutorChart" height="160" aria-label="Tutor performance chart" role="img"></canvas>
                        </div>
                    </div>
                    <div class="chart-card">
                        <div class="chart-title">&#128202; Session Trends</div>
                        <div class="chart-placeholder">
                            <canvas id="sessionChart" height="160" aria-label="Session trends chart" role="img"></canvas>
                        </div>
                    </div>
                </div>
                <div class="recent-panel">
                    <h2>Recent Pending Registrations</h2>
                    <div class="recent-list">
                        <?php
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            echo '<p>Unable to load recent items.</p>';
                        } else {
                            $res = $conn->query("SELECT id, student_id, full_name, role, submitted_at FROM pending_registrations WHERE status='pending' ORDER BY submitted_at DESC LIMIT 3");
                            if ($res && $res->num_rows > 0) {
                                echo '<ul>';
                                while ($r = $res->fetch_assoc()) {
                                    $label = htmlspecialchars($r['full_name']) . ' (' . htmlspecialchars($r['student_id']) . ') - ' . htmlspecialchars($r['role']);
                                    echo '<li><a href="pending_registrations.php#reject-' . (int)$r['id'] . '">' . $label . '</a> <small>' . htmlspecialchars($r['submitted_at']) . '</small></li>';
                                }
                                echo '</ul>';
                            } else {
                                echo '<p>No recent pending registrations.</p>';
                            }
                            $conn->close();
                        }
                        ?>
                    </div>
                </div>
            </main>
        </div>
    </div>
    <!-- Chart.js -->
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <?php
    // Prepare data for charts with safe fallbacks
    $tutorLabels = ['T1','T2','T3','T4','T5'];
    $tutorScores = [75,82,68,90,55];

    // Attempt to fetch real tutor performance if table exists
    try {
        $db = new mysqli("localhost", "root", "", "skillhivedb");
        if (!$db->connect_error) {
            $q = $db->query("SELECT tutor_name, AVG(rating) AS avg_rating FROM tutor_ratings GROUP BY tutor_id ORDER BY avg_rating DESC LIMIT 5");
            if ($q && $q->num_rows > 0) {
                $tutorLabels = [];
                $tutorScores = [];
                while ($row = $q->fetch_assoc()) {
                    $tutorLabels[] = htmlspecialchars($row['tutor_name']);
                    $tutorScores[] = round((float)$row['avg_rating'], 1);
                }
            }
            $db->close();
        }
    } catch (Exception $e) {
        // keep defaults
    }

    // Session trends: last 6 months
    $sessionLabels = ['Jan','Feb','Mar','Apr','May','Jun'];
    $sessionCounts = [120,150,100,180,170,190];
    try {
        $db2 = new mysqli("localhost", "root", "", "skillhivedb");
        if (!$db2->connect_error) {
            // Expect a sessions table with started_at datetime
            $q2 = $db2->query("SELECT DATE_FORMAT(started_at, '%b %Y') AS mon, COUNT(*) AS c FROM sessions WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) GROUP BY mon ORDER BY MIN(started_at)");
            if ($q2 && $q2->num_rows > 0) {
                $sessionLabels = [];
                $sessionCounts = [];
                while ($r = $q2->fetch_assoc()) {
                    $sessionLabels[] = htmlspecialchars($r['mon']);
                    $sessionCounts[] = (int)$r['c'];
                }
            }
            $db2->close();
        }
    } catch (Exception $e) {
        // keep defaults
    }
    ?>

    <script>
        // Data passed from PHP
        const tutorLabels = <?php echo json_encode($tutorLabels); ?>;
        const tutorScores = <?php echo json_encode($tutorScores); ?>;
        const sessionLabels = <?php echo json_encode($sessionLabels); ?>;
        const sessionCounts = <?php echo json_encode($sessionCounts); ?>;

        // Chart.js global defaults to match site styles
        if (window.Chart) {
            Chart.defaults.font.family = "'Segoe UI', Arial, sans-serif";
            Chart.defaults.color = '#2d3748';
            Chart.defaults.plugins.tooltip.backgroundColor = 'rgba(45,55,72,0.95)';
        }

        function createBarChart(ctx, labels, data, label, color) {
            return new Chart(ctx, {
                type: 'bar',
                data: {
                    labels: labels,
                    datasets: [{
                        label: label,
                        data: data,
                        backgroundColor: color,
                        borderColor: color,
                        borderWidth: 1
                    }]
                },
                options: {
                    maintainAspectRatio: false,
                    scales: {
                        y: { beginAtZero: true }
                    },
                    plugins: { legend: { display: false } }
                }
            });
        }

        document.addEventListener('DOMContentLoaded', function () {
            const tCtx = document.getElementById('tutorChart').getContext('2d');
            createBarChart(tCtx, tutorLabels, tutorScores, 'Avg Rating', 'rgba(54, 162, 235, 0.7)');

            const sCtx = document.getElementById('sessionChart').getContext('2d');
            new Chart(sCtx, {
                type: 'line',
                data: {
                    labels: sessionLabels,
                    datasets: [{
                        label: 'Sessions',
                        data: sessionCounts,
                        fill: true,
                        backgroundColor: 'rgba(75, 192, 192, 0.2)',
                        borderColor: 'rgba(75, 192, 192, 1)',
                        tension: 0.2
                    }]
                },
                options: {
                    maintainAspectRatio: false,
                    scales: { y: { beginAtZero: true } }
                }
            });
        });
    </script>

</body>
</html>
