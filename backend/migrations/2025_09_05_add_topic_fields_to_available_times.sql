-- Migration: add topic_title and topic_description to available_times
-- Run this on your MySQL database (adjust lengths as needed)

ALTER TABLE available_times
  ADD COLUMN topic_title VARCHAR(255) NOT NULL DEFAULT '' AFTER time,
  ADD COLUMN topic_description TEXT NOT NULL DEFAULT '' AFTER topic_title;

-- Optional: populate from sessions table if session-level title/description exists
-- UPDATE available_times at
-- JOIN sessions s ON at.session_id = s.id
-- SET at.topic_title = s.title, at.topic_description = s.description
-- WHERE at.topic_title = '';
