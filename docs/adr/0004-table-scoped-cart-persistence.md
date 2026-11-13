# Table-Scoped Cart Persistence

We decided to persist in-progress Cart state to local browser storage (`shared_preferences` / `localStorage`) partitioned by the active Table Session key. This prevents accidental loss of selected items when dining guests lock screens or reload their mobile browser tabs during service.

