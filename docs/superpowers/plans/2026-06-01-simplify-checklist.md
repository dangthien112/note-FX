# Simplify Checklist & Add Veto Warning Toggle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this task-by-task.

**Goal:** Simplify the checklist editor by removing complex types (`quantitative`, `option`), keeping only `question`, and adding a simple "Cảnh báo" (Veto) toggle to block trades when checked.

**Architecture:** 
- Clean up `models.dart` to make `NodeType` simpler (or remove it entirely, treating everything as a question with an `isVetoWarning` boolean).
- Update `checklist_editor_screen.dart` to show a toggle/checkbox "Cảnh báo (Chặn lệnh nếu chọn)" with a red badge, and remove unused quantitative/option dialogs.
- Update `plan_entry_screen.dart` to properly evaluate `isVetoWarning` nodes to block trade entry.

## Tasks

### Task 1: Update Models
- **Modify:** `lib/models/models.dart`
  - Remove `NodeType.quantitative`, `NodeType.option`, keeping only `NodeType.question` (or keep enum simple with just `question` and `veto` if we want backwards compatibility, but better yet, keep `NodeType.question` and add `bool isVetoWarning`).
  - Add `bool isVetoWarning` to `CheckNode` and its `toJson`/`fromJson`.

### Task 2: Update Checklist Editor Screen
- **Modify:** `lib/ui/screens/checklist_editor_screen.dart`
  - Simplify node settings dialog: remove complex type selection, keep Label, Weight, and add a SwitchListTile for "Cảnh báo (Block lệnh khi chọn)".
  - Update `_buildNodeCard` to show a red badge/theme if `node.isVetoWarning` is true.

### Task 3: Update Plan Entry Screen Veto Logic
- **Modify:** `lib/ui/screens/plan_entry_screen.dart`
  - Update `_hasVeto` logic to check `node.isVetoWarning` where any option is selected.
  - Simplify checklist run UI to clearly highlight warning nodes.
