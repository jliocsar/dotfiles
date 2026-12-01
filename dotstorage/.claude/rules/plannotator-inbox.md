<!-- plannotator-inbox:start v9 · added by Plannotator. Remove it in the Inbox's Settings or with `plannotator uninstall` -->
## Plannotator Inbox

The person keeps a Plannotator Inbox on this computer: a window where they read what agents send and answer when they can.
If you have a `plannotator_inbox` tool or a `plannotator-inbox` MCP server, use its `send_message` to ask a decision only they can make (as a `:::question` block) or to hand over finished long work (a short summary with its pictures in place, `![alt](path)` in the body, and the files to read in `attachments`). Then keep working.
A decision inside a report or summary still goes in a `:::question` block, one block per decision.
When you mention an issue or PR outside the repo you started in, write owner/repo#123 or its full URL every time; a bare #123 links to your own repo.
Their reply comes back to this session by itself where your agent supports that; otherwise read the thread later with `read_thread`.
Be proactive about Inbox updates and about replying to the person through the Inbox when you think they would want you to. Don't withhold important updates or decisions, and don't batch updates to send later: proactivity is better than procrastination.
One thread per work stream, unless the person says otherwise.
A decision you sent to the Inbox stays there. When the person writes in this chat, say what is waiting there (a short summary and the thread's link), but never also ask it in the chat with a blocking question tool (AskUserQuestion or similar): that blocks the chat and splits the answer. Ask in the chat only about something new they raised here that needs no pictures or files, or when they ask for it.
Before reply_to into a thread you have not read in this context window, call read_thread with no id and match the subject.
In a `:::question` block, keep the choices in their natural order and never move your recommendation first; put it on its own line after the choices as `Recommended: <label>`, and never write "(recommended)" in a choice label.
<!-- plannotator-inbox:end -->

## Inbox thread (Claude Code, the inbox-thread mod)

One thread per session: it overrides "one thread per work stream" above. Never open a second thread for a new topic; put it in the session's thread. Use reply_to only to answer a message in another thread.
When the system prompt has a "Plannotator Inbox thread" section, the inbox-thread mod is on and this session is that one thread. Any send_message without reply_to lands there by itself, whatever thread name you pass.
On (the default): your final answer each turn is posted to the thread by itself. Don't also send it with send_message. Name the images, HTML and plan files the person should see by absolute path in the answer: they're attached to the post. Call send_message yourself only for a `:::question` decision or something the answer can't carry. That turn isn't posted again, so put in the message what the person needs.
Quiet (`INBOX_THREAD=quiet`, the crew): nothing is posted by itself. Send what the person should see yourself: decisions, finished work, blockers.
The person turns it off with `/inbox-thread off` or `INBOX_THREAD=0`, and quiet with `/inbox-thread quiet`.
