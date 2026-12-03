# Changelog

Every release of dotPen is listed here. Versions follow semantic versioning.

## 0.1.0 (December 3, 2026)

### Added

- App shell that opens Markdown files in a document window, with the Trail app icon and the dotPen green accent.
- App Sandbox from the start, so the same app can ship on the Mac App Store and as a direct download.
- Aa reading options for text size, font, line width and page color. The window follows the page color.
- Export as PDF (⌘E) and as a self-contained HTML file (⇧⌘E) from the File menu or the share menu. PDF pages are always white, and diagrams switch to match the page.
- Quick Look preview for Markdown files in Finder, drawn by the same renderer as the app.
- Quick Look previews use your reading options.
- Reading options, file list and Send settings sync across your Macs through your iCloud account.
- Check for Updates… in the dotPen menu, and automatic update checks, in the copy downloaded from dotpen.app. The Mac App Store updates its own copy.
- Opening several files puts them in tabs in one window, whatever the system tab setting is.
- Files open when you quit come back in their tabs the next time dotPen opens, whatever the system setting for closing windows on quit is.
- Files window that watches the folders where agents write and lists every Markdown file in them, grouped by folder, with kind icons, the git branch, and unread and changed marks. A pencil moves while an agent is writing a file.
- Filter, unread and changed toggles, sort by last changed or name, and pinned files in the file list. node_modules, build folders and .gitignore paths stay hidden until you show them.
- First launch finds the projects in your code folder by their CLAUDE.md, AGENTS.md or .cursor files and offers to watch them.
- Raw HTML in Markdown renders the way GitHub does. Images linked by relative path load from the document's folder, and relative Markdown links open in dotPen.
- Settings with a Folders pane to add, remove and reconnect watched folders.
- The reader page follows dotPen's design: a status line from front matter, the outline in the right margin, and task boxes.
- Changes since you last read a file: changed words struck and rewritten in green, a bar beside added blocks, and a tag where lines were removed. A chip counts them, Next (or N) walks through them, and Mark read clears them.
- A change map on the scrollbar and a dotted line where you stopped reading.
- Live writing: blocks an agent writes into an open file glow as they arrive.
- Comments: select text and press C to comment in the margin. Each comment underlines its passage, follows it when lines move, and shows as a dot on the change map.
- A comments panel with open and resolved comments, and Copy as prompt for any selection.
- Send to agent turns your comments into a prompt with the exact lines they point at, copies it, and marks them sent.
- The agent bridge: a local MCP server your agents use to read your comments and resolve them. Settings > Integrations has setup for Claude Code, Codex, Gemini CLI, Grok CLI and Cursor.
- dotPen names the agent that wrote a file, from Claude Code and Codex session logs you allow in Settings > Integrations.
- While an agent writes the open file, a pill follows along; when it stops, Review Changes takes you to what changed.
- A banner when an agent writes a new file, and "Connected to Claude Code in api-gateway" in the Send sheet.
- A menu bar item with what's being written, new and changed files, and Pause watching for 1 hour.
- Open anything with ⌘K: recent files, headings in the open file, and commands.
- A keyboard shortcuts overlay on ? or ⌘/, with Shift-N for the previous change, ⇧⌘M to mark read, ⇧⌘C to copy as prompt, and ⌘+ and ⌘− for text size.
- Watched files in Spotlight by title, headings and text.
- Shortcuts actions: Open File, Get Changes Since Last Read, List Open Tasks and Send Comments to Agent.
- Open in dotPen in Finder's Services menu, and a `dotpen` command that opens files and watches folders.
- A file that's moved or deleted while open stays on screen, faded, with Find It to locate it again.
- Large files open at their first 2,000 lines, with Show All for the rest.
- A diagram that doesn't render says which line Mermaid stopped at and shows its source.
- Screens for a folder dotPen can no longer open and for folders with no Markdown yet.
- Tick task boxes with a click, or Tab to one and press Space. The tick is written to the file and doesn't count as a change.
- J and K open the next and previous file in the list.
- A watched folder that moves is followed to its new place right away. One deleted or moved to the Trash asks to be chosen again.
- Show Source (⌘U) shows the file as written, with line numbers.
- Review changes one at a time: N moves through them, A accepts one, and Send back turns it into a comment for the agent. Accepting never edits the file.
- Agents can ask for your review and wait. The file gets an amber dot, the page shows the request, the Dock shows how many files are waiting, and Done Reviewing hands your comments to the agent.
- MDX pages and Cursor's .mdc rule files are watched, opened and previewed in Quick Look like any Markdown file. In MDX, imports, exports, components and expressions show under their names as written, and none of it runs.
- The outline shows the word count and reading time, and marks the section you're reading with a dot as you scroll.
- Wrap long code lines from the Aa options. Printed and exported code always wraps, so long lines aren't cut off.
- Print (⌘P) from the File menu, the share menu or ⌘K, on the same pages as the PDF export.
- Copy as Markdown (⌥⌘C) in the Edit menu and ⌘K, beside the share menu item.
- Multi-line code blocks keep their lines close together, as they read in an editor.
- Increase Contrast strengthens faint text and lines, Reduce Motion stills the remaining motion, and VoiceOver can name the share menu and the filter field.
