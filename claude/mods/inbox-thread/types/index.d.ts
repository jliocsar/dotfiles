// /inbox-thread on|off|quiet for this session; unset follows the default
// (INBOX_THREAD env, then the off-by-default folders). quiet: the session keeps
// its one thread and the model's sends land there, but nothing posts by itself.
export type Mode = 'on' | 'off' | 'quiet'

// The thread this session posts to: its name (a short title the small model
// gave it, or `claude · <dir> · <id8>` from before titles and when that call
// fails), the subject its first message opens it with, and the session id it
// belongs to (a /clear or /resume moves on to another). id: the thread's id
// (its first message) once a send returned it, so later sends reply_to it and
// an archived thread's name never opens a new one.
export type Thread = { name: string; subject: string; session?: string; id?: string }

declare module 'claude-code' {
  interface PluginState {
    'inbox-thread': {
      mode: Mode
      thread: Thread
    }
  }
}
