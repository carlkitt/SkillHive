<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Tutor Approval</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="stylesheet" href="css/tutor-approval.css">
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
                <a href="tutor-approval.html" class="active"><span class="nav-icon">&#128221;</span><span>Tutor Approval</span></a>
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
                <div>
                    <strong>Welcome, Admin</strong>
                </div>
                <div class="actions">
                    <button class="alert" aria-label="Notifications">&#128276;</button>
                    <button class="alert" aria-label="Quick Actions">&#9881;</button>
                    <button id="rejected-users-btn" class="alert" aria-label="Rejected Users">&#9940;</button>
                </div>
            </header>
            <main class="content">
                <div class="section-header">
                    <h2>Tutor Approval Workflow</h2>
                </div>
                <div class="tutor-table-container">
                    <table>
                        <thead>
                            <tr>
                                <th>Applicant</th>
                                <th>School ID</th>
                                <th>Major</th>
                                <th>Year</th>
                                <th>Application Date</th>
                                <th>Actions</th>
                            </tr>
                        </thead>
                        <tbody>
                        <?php
                        // Connect to database
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            die("Connection failed: " . $conn->connect_error);
                        }

                        // Handle approve action

                        if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['approve_student_id'])) {
                            $student_id = $conn->real_escape_string($_POST['approve_student_id']);
                            $update_sql = "UPDATE users SET apply_as_tutor = 'y' WHERE student_id_no='$student_id'";
                            $conn->query($update_sql);
                        }

                        // Handle reject action with comment
                        if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['reject_student_id']) && isset($_POST['reject_comment'])) {
                            $student_id = $conn->real_escape_string($_POST['reject_student_id']);
                            $comment = $conn->real_escape_string($_POST['reject_comment']);
                            $update_sql = "UPDATE users SET apply_as_tutor = 'r' WHERE student_id_no='$student_id'";
                            $conn->query($update_sql);
                            $insert_sql = "INSERT INTO reject_comments (student_id_no, comment, rejected_at) VALUES ('$student_id', '$comment', NOW())";
                            $conn->query($insert_sql);
                        }

                        // Query tutor applicants (apply_as_tutor = 'p')
                        $sql = "SELECT full_name, student_id_no, course, year_level, created_at FROM users WHERE apply_as_tutor='p'";
                        $result = $conn->query($sql);
                        if ($result && $result->num_rows > 0) {
                            while ($row = $result->fetch_assoc()) {
                                echo "<tr>";
                                echo "<td>" . htmlspecialchars($row['full_name']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['student_id_no']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['course']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['year_level']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['created_at']) . "</td>";
                                echo "<td class='actions-col'>
                                    <form method='post' style='display:inline'>
                                        <input type='hidden' name='approve_student_id' value='" . htmlspecialchars($row['student_id_no']) . "'>
                                        <button type='submit' class='approve'>Approve</button>
                                    </form>
                                    <button class='reject' type='button' onclick=\"showRejectPopup('" . htmlspecialchars($row['student_id_no']) . "')\">Reject</button>
                                    <button class='view'>View</button>
                                </td>";
                                echo "</tr>";
                            }
                        } else {
                            echo "<tr><td colspan='6'>No tutor applicants found.</td></tr>";
                        }
                        $conn->close();
                        ?>
                        </tbody>
                    </table>
                </div>
                <!-- Reject Reason Popup -->
                <div id="reject-popup" style="display:none; position:fixed; top:0; left:0; width:100vw; height:100vh; background:rgba(0,0,0,0.3); z-index:2000;">
                    <div style="background:#fff; padding:20px; max-width:350px; margin:100px auto; border-radius:8px; box-shadow:0 2px 8px rgba(0,0,0,0.2); position:relative;">
                        <form method="post" id="reject-form">
                            <input type="hidden" name="reject_student_id" id="reject_student_id">
                            <label for="reject_comment"><strong>Reason for rejection:</strong></label>
                            <textarea name="reject_comment" id="reject_comment" rows="4" style="width:100%; margin-top:8px;" required></textarea>
                            <div style="margin-top:12px; text-align:right;">
                                <button type="button" onclick="hideRejectPopup()" style="margin-right:8px;">Cancel</button>
                                <button type="submit">Submit</button>
                            </div>
                        </form>
                        <button onclick="hideRejectPopup()" style="position:absolute; top:8px; right:12px; background:none; border:none; font-size:18px; cursor:pointer;">&times;</button>
                    </div>
                </div>
                <div id="rejected-users-popup" style="display:none; position:fixed; top:60px; right:40px; background:#fff; border:1px solid #ccc; z-index:1000; max-width:800px; max-height:500px; overflow:auto; box-shadow:0 2px 8px rgba(0,0,0,0.2);">
                    <div style="padding:10px; border-bottom:1px solid #eee; display:flex; justify-content:space-between; align-items:center;">
                        <strong>Rejected Users</strong>
                        <button onclick="document.getElementById('rejected-users-popup').style.display='none'" style="background:none; border:none; font-size:18px; cursor:pointer;">&times;</button>
                    </div>
                    <table style="width:100%; min-width:750px; border-collapse:collapse;">
                        <thead>
                            <tr>
                                <th>Applicant</th>
                                <th>School ID</th>
                                <th>Major</th>
                                <th>Year</th>
                                <th>Rejected Date</th>
                                <th>Comment</th>
                            </tr>
                        </thead>
                        <tbody>
                        <?php
                        // Connect to database for rejected users
                        $conn = new mysqli("localhost", "root", "", "skillhivedb");
                        if ($conn->connect_error) {
                            die("Connection failed: " . $conn->connect_error);
                        }
                        $sql = "SELECT u.full_name, u.student_id_no, u.course, u.year_level, rc.rejected_at, rc.comment 
                                FROM users u 
                                LEFT JOIN reject_comments rc ON u.student_id_no = rc.student_id_no 
                                WHERE u.apply_as_tutor='r'
                                ORDER BY rc.rejected_at DESC";
                        $result = $conn->query($sql);
                        if ($result && $result->num_rows > 0) {
                            while ($row = $result->fetch_assoc()) {
                                echo "<tr>";
                                echo "<td>" . htmlspecialchars($row['full_name']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['student_id_no']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['course']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['year_level']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['rejected_at']) . "</td>";
                                echo "<td>" . htmlspecialchars($row['comment']) . "</td>";
                                echo "</tr>";
                            }
                        } else {
                            echo "<tr><td colspan='6'>No rejected users found.</td></tr>";
                        }
                        $conn->close();
                        ?>
                        </tbody>
                    </table>
                </div>
            </main>
        </div>
    </div>
    <script>
        function showRejectPopup(studentId) {
            document.getElementById('reject_student_id').value = studentId;
            document.getElementById('reject_comment').value = '';
            document.getElementById('reject-popup').style.display = 'block';
        }
        function hideRejectPopup() {
            document.getElementById('reject-popup').style.display = 'none';
        }
        document.getElementById('rejected-users-btn').onclick = function() {
            document.getElementById('rejected-users-popup').style.display = 'block';
        };
        // function toggleSidebar() {
        //     document.querySelector('.sidebar').classList.toggle('collapsed');
        // }
    </script>
</body>
</html>
