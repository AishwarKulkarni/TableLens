# Atomic Design and Layered Architecture

We decided to structure the project using a layered architecture (`domain`, `data`, `application`, `ui`) with UI components strictly decomposed according to Atomic Design (`atoms`, `molecules`, `organisms`, `templates`, `pages`). This ensures modular, self-contained widgets, eliminates logic leakage into presentation, and provides clean test seams across all layers.

