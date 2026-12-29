# P0 / 2026-12-30
- ChatView now obtains SwiftData ModelContext from environment and initializes its async model in a task.
- Offline practice is explicitly labeled and contains one reviewed basic question for each supplied curriculum lesson. No AI credentials or network requests are needed. Real service remains unconfigured.
- Result IDs use the legacy SHA-256 mapping consistently in chat, history, persistence, progress and home; existing result IDs are retained.
- Bundled descriptions use the Codable field name. All five bundled lessons are selectable. Review level is clamped.
- Tests cover legacy IDs, stored results and the selected offline topic.
- Static checks only in Linux; Xcode build, Simulator/real-device QA and existing database migration behavior require verification. Card catalog identity, full curriculum, real service and robust persistence error reporting remain follow-ups.
