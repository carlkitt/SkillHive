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
        <aside class="sidebar" aria-label="Sidebar navigation">
            <div class="brand">
                <span class="logo">&#128187;</span>
                <span>SkillHive</span>
            </div>
            <button class="collapse-btn" title="Toggle sidebar" aria-label="Toggle sidebar" style="display:none">&#9776;</button>
            <nav class="nav" role="navigation">
                <a href="index.html" class="active"><span class="nav-icon">&#127968;</span><span>Dashboard</span></a>
                <a href="tutor-approval.html"><span class="nav-icon">&#128221;</span><span>Tutor Approval</span></a>
                <a href="session-monitoring.html"><span class="nav-icon">&#128250;</span><span>Session Monitoring</span></a>
                <a href="analytics.html"><span class="nav-icon">&#128200;</span><span>Analytics</span></a>
                <a href="user-management.html"><span class="nav-icon">&#128101;</span><span>User Management</span></a>
                <a href="payments.html"><span class="nav-icon">&#128179;</span><span>Payments</span></a>
                <a href="reports.html"><span class="nav-icon">&#128196;</span><span>Reports</span></a>
                <a href="notifications.html"><span class="nav-icon">&#128276;</span><span>Notifications</span></a>
            </nav>
            <button class="logout" aria-label="Logout"><span class="nav-icon">&#128682;</span><span>Logout</span></button>
        </aside>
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
                        <div class="heading">Tutor Applications Pending</div>
                        <?php
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            echo '<div class="number">0</div>';
                        } else {
                            $result = $conn->query("SELECT COUNT(*) AS pending_count FROM users WHERE role='student' AND is_verified=0");
                            $row = $result ? $result->fetch_assoc() : ['pending_count' => 0];
                            echo '<div class="number">' . $row['pending_count'] . '</div>';
                            $conn->close();
                        }
                        ?>
                        <a href="tutor-approval.php">
                            <button class="action-btn">&#128221; Review Applications</button>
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
                        <div class="chart-placeholder">[Chart]</div>
                    </div>
                    <div class="chart-card">
                        <div class="chart-title">&#128202; Session Trends</div>
                        <div class="chart-placeholder">[Chart]</div>
                    </div>
                </div>
            </main>
        </div>
    </div>
</body>
</html>
