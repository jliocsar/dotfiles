-- JC 12-08 15:25, captain thread: "Yes: the init.lua lines, rex's hook on the work account, rex-restart.sh as the fallback".
-- (was off since JC 12-01 17:28: "Turn it off: rex reopens plain shells, and the restart script (or I) brings everything back correctly".)
-- rex resumes claude itself now (preview.25+). it starts it with a new terminal's env: CLAUDE_CONFIG_DIR is kept by the built-in rule, the inbox thread vars are kept here.
-- rex-restart.sh stays the fallback for anything rex doesn't bring back.
rex.set("resume.trust.claude.env.INBOX_THREAD", "keep")
rex.set("resume.trust.claude.env.INBOX_THREAD_NAME", "keep")
-- flags the built-in rule doesn't list (a claude started with an unlisted flag isn't resumed):
rex.set("resume.trust.claude.flags.--enable-auto-mode", "keep")
rex.set("resume.trust.claude.flags.--dangerously-load-development-channels", { "keep", values = "many" })
