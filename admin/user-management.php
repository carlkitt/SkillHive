<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - User Management</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="stylesheet" href="css/user-management.css">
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
                <a href="index.html"><span class="nav-icon">&#127968;</span><span>Dashboard</span></a>
                <a href="tutor-approval.html"><span class="nav-icon">&#128221;</span><span>Tutor Approval</span></a>
                <a href="session-monitoring.html"><span class="nav-icon">&#128250;</span><span>Session Monitoring</span></a>
                <a href="analytics.html"><span class="nav-icon">&#128200;</span><span>Analytics</span></a>
                <a href="user-management.html" class="active"><span class="nav-icon">&#128101;</span><span>User Management</span></a>
                <a href="payments.html"><span class="nav-icon">&#128179;</span><span>Payments</span></a>
                <a href="reports.html"><span class="nav-icon">&#128196;</span><span>Reports</span></a>
                <a href="notifications.html"><span class="nav-icon">&#128276;</span><span>Notifications</span></a>
            </nav>
            <button class="logout" aria-label="Logout"><span class="nav-icon">&#128682;</span><span>Logout</span></button>
        </aside>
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
                    <h2>User Management</h2>
                </div>
                <div class="user-tabs">
                    <button id="learners-tab" onclick="showTab('learners')">Learners</button>
                    <button id="tutors-tab" onclick="showTab('tutors')">Tutors</button>
                </div>
                <div class="user-table-container">
                    <table id="learners" class="user-table">
                        <thead>
                            <tr>
                                <th>Name</th>
                                <th>School ID</th>
                                <th>Email</th>
                                <th>Status</th>
                                <th>Actions</th>
                            </tr>
                        </thead>
                        <tbody>
                        <?php
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            die("Connection failed: " . $conn->connect_error);
                        }
                        $sql = "SELECT * FROM users WHERE role='student'";
                        $result = $conn->query($sql);
                        if ($result && $result->num_rows > 0) {
                            while ($row = $result->fetch_assoc()) {
                                // Check for any NULL field in the row
                                $hasNull = false;
                                foreach ($row as $value) {
                                    if (is_null($value)) {
                                        $hasNull = true;
                                        break;
                                    }
                                }
                                echo "<tr>";
                                echo "<td>";
                                if ($hasNull) {
                                    echo "<span style='display:inline-block; width:10px; height:10px; background:orange; border-radius:50%; margin-right:6px; vertical-align:middle;'></span>";
                                }
                                echo htmlspecialchars($row['full_name']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['student_id_no']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['email']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['STATUS']) . "</td>";
                                echo "<td class='actions-col'>
                                    <button type='button' onclick='showUserDetails(" . json_encode($row) . ")'>View</button>
                                    <button>Deactivate</button>
                                </td>";
                                echo "</tr>";
                            }
                        } else {
                            echo "<tr><td colspan='5'>No learners found.</td></tr>";
                        }
                        ?>
                        </tbody>
                    </table>
                    <table id="tutors" class="user-table" style="display:none">
                        <thead>
                            <tr>
                                <th>Name</th>
                                <th>School ID</th>
                                <th>Email</th>
                                <th>Status</th>
                                <th>Actions</th>
                            </tr>
                        </thead>
                        <tbody>
                        <?php
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            die("Connection failed: " . $conn->connect_error);
                        }
                        $sql = "SELECT * FROM users WHERE role='tutor'";
                        $result = $conn->query($sql);
                        if ($result && $result->num_rows > 0) {
                            while ($row = $result->fetch_assoc()) {
                                // Check for any NULL field in the row
                                $hasNull = false;
                                foreach ($row as $value) {
                                    if (is_null($value)) {
                                        $hasNull = true;
                                        break;
                                    }
                                }
                                echo "<tr>";
                                echo "<td>";
                                if ($hasNull) {
                                    echo "<span style='display:inline-block; width:10px; height:10px; background:orange; border-radius:50%; margin-right:6px; vertical-align:middle;'></span>";
                                }
                                echo htmlspecialchars($row['full_name']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['student_id_no']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['email']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['STATUS']) . "</td>";
                                echo "<td class='actions-col'>
                                    <button type='button' onclick='showUserDetails(" . json_encode($row) . ")'>View</button>
                                    <button>Deactivate</button>
                                </td>";
                                echo "</tr>";
                            }
                        } else {
                            echo "<tr><td colspan='5'>No tutors found.</td></tr>";
                        }
                        $conn->close();
                        ?>
                        </tbody>
                    </table>
                </div>
                <!-- User Details Popup -->
                <div id="user-details-popup" style="display:none; position:fixed; top:0; left:0; width:100vw; height:100vh; background:rgba(0,0,0,0.3); z-index:2000;">
                    <div style="background:#fff; padding:32px 28px 20px 28px; max-width:420px; margin:80px auto; border-radius:12px; box-shadow:0 4px 16px rgba(0,0,0,0.18); position:relative;">
                        <div style="font-size:1.3em; font-weight:600; margin-bottom:18px; text-align:center;">User Details</div>
                        <table style="width:100%; border-collapse:separate; border-spacing:0 8px;">
                            <tbody id="user-details-content"></tbody>
                        </table>
                        <button onclick="hideUserDetails()" style="position:absolute; top:12px; right:18px; background:none; border:none; font-size:22px; cursor:pointer;">&times;</button>
                    </div>
                </div>
            </main>
        </div>
    </div>
    <script>
        // Simple tab switcher for demo
        function showTab(tab) {
            document.querySelectorAll('.user-tabs button').forEach(btn => btn.classList.remove('active'));
            document.querySelectorAll('.user-table').forEach(tbl => tbl.style.display = 'none');
            document.getElementById(tab).style.display = '';
            document.getElementById(tab + '-tab').classList.add('active');
        }
        window.onload = function() {
            showTab('learners');
        }
        function showUserDetails(user) {
            let html = "";
            for (const key in user) {
                if (key.toLowerCase() === "password") continue; // Hide password
                html += `<tr>
                    <td style="font-weight:500; color:#444; width:40%; text-align:right; padding-right:16px;">${key.replace(/_/g, ' ')}</td>
                    <td style="color:#222; background:#f7f7f7; border-radius:6px; padding:6px 10px;">${user[key] ?? ''}</td>
                </tr>`;
            }
            document.getElementById('user-details-content').innerHTML = html;
            document.getElementById('user-details-popup').style.display = 'block';
        }
        function hideUserDetails() {
            document.getElementById('user-details-popup').style.display = 'none';
        }
    </script>
</body>
</html>
