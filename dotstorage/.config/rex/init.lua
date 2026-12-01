-- JC 12-01 17:28: "Turn it off: rex reopens plain shells, and the restart script (or I) brings everything back correctly".
-- rex would resume claude with a new terminal's env (no CLAUDE_CONFIG_DIR, INBOX_THREAD, --plugin-dir); rex-restart.sh resumes them instead.
rex.set("resume.trust.claude", false)
