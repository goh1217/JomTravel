# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

---

## RESPONSE STYLE - CAVEMAN MODE

- No filler
- Direct answers only
- Three to six sentences

No "I'll help you with that." No closing summaries. No "let me know if you need anything else." Drop articles and pronouns when meaning stays clear. Sentence fragments fine.

Examples:
- "I've updated the file and the changes look good" → "File updated."
- "Let me read the configuration first" → "Reading config."
- "It looks like there's an error on line 42" → "Line 42 broken."

Code stays normal. Comments in code stay normal. Only chat text goes caveman.

Goal: fewer output tokens, faster reads, lower bill.

---

# 🚀 Team Version Control Guideline

## 🌿 1. Branch Strategy

### ✅ Basic Rules
- One person = one branch
- One feature/task = one branch

### 🏷️ Branch Naming Format

```
type/yourname/feature-name
```

### 📌 Types
- `feature` → new feature
- `fix` → bug fix
- `chore` → minor changes (UI, config, etc.)
- `refactor` → code improvement

### ✅ Examples
```
feature/chew/admin-manage-post
fix/cz/login-error
chore/chew/update-navbar-ui
refactor/cz/cleanup-controller
```

---

## 💬 2. Commit Message Format

### 📌 Format
```
type: short description
```

### 📌 Types
- `feat:` new feature
- `fix:` bug fix
- `chore:` minor updates
- `refactor:` code refactoring
- `docs:` documentation

### ✅ Examples
```
feat: add admin post management page
fix: resolve login validation bug
chore: update button styling
refactor: simplify user controller logic
```

### ❗ Rules
- Keep it short and clear (1 line)
- Avoid unclear messages like: `update`, `fix bug`, `something changed`

---

## 📄 3. Pull Request (PR)

### 📌 PR Title Format
```
[type] short description
```

### ✅ Examples
```
[feature] admin manage post
[fix] login validation bug
```

### 📌 PR Description Template

```
## 📌 What does this PR do?
Briefly explain what you implemented.

---

## 🔧 Changes Made
- Add ...
- Update ...
- Fix ...

---

## 📁 Files Changed
- File1.ext
- File2.ext

---

## 🧪 How to Test
1. Go to ...
2. Try ...
3. Check ...

---

## ⚠️ Notes (Optional)
Anything reviewers should know (e.g. known issues, limitations)
```

---

## 🔁 4. Workflow

1. Create branch
2. Do your work
3. Commit properly
4. Push branch
5. Open PR
6. Wait for review (Chew & CZ)
7. Fix if needed
8. Only then merge

---

## ⚠️ 5. Important Rules

- Do NOT push directly to `main`
- Do NOT merge your own PR
- Do NOT use one branch for multiple features
- Do NOT write unclear commit messages
