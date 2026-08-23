# 📘 Git Reference Guide for Agent Control Plane (Agents & Users)

This document covers the **standard Git workflow** for working inside your agent workspace:

```bash
/home/<USER>/agent-workspace/<ORG>/<AGENT>/repos
```

---

# 🚀 1. Clone a Repository

```bash
cd /home/<USER>/agent-workspace/<ORG>/<AGENT>/repos

git clone git@bitbucket_<ORG>_<AGENT>:<ORG>/<REPO>.git
cd <REPO>
```

Verify everything is correct:

```bash
git remote -v
git status
```

---

# 🌿 2. Create a New Branch

Always branch off latest `main` (or `master` depending on repo).

```bash
git checkout main
git pull origin main

git checkout -b feature/<short-description>
```

Example:

```bash
git checkout -b feature/add-audio-normalization
```

Optionally set the upstream tracking relationship so it doesn't need to be done later:

```
git push -u origin HEAD
```

---

# ✍️ 3. Make Changes & Stage Files

Check what changed:

```bash
git status
```

Stage files:

```bash
git add <file>
```

Or everything:

```bash
git add .
```

---

# 💾 4. Commit Changes

```bash
git commit -m "feat: add feature etc."
```

Common prefixes:

```text
feat:     new functionality
fix:      bug fix
refactor: internal changes
docs:     documentation only
```

---

# ☁️ 5. Push Branch to Remote

```bash
git push origin feature/<short-description>
```

First push may set upstream:

```bash
git push -u origin feature/<short-description>
```

---

# 🔁 6. Keep Branch Updated with Main

```bash
git checkout main
git pull origin main

git checkout feature/<branch>
git merge main
```

---

# 🔍 7. Check Differences

```bash
git diff
```

Compare branch to main:

```bash
git diff main
```

---

# 📦 8. Pull Latest Changes

```bash
git pull origin main
```

---

# 🧪 9. Test Read-Only Protection (IMPORTANT)

Ensure agents **cannot push to main**:

```bash
git checkout main

# make a harmless change
touch test.txt
git add test.txt
git commit -m "test"

git push origin main
```

Expected result:

```text
❌ PUSH REJECTED (branch protection working)
```

Cleanup:

```bash
git reset --hard origin/main
```

---

# 🧹 10. Delete Branch (After Merge)

### Delete local branch:

```bash
git branch -d feature/<branch>
```

Force delete if needed:

```bash
git branch -D feature/<branch>
```

### Delete remote branch:

```bash
git push origin --delete feature/<branch>
```

---

# 🧼 11. Cleanup Local Repo

Remove stale branches:

```bash
git fetch --prune
```

List branches:

```bash
git branch
```

---

# 🔄 12. Reset Repo to Clean State

⚠️ Destroys local changes

```bash
git reset --hard
git clean -fd
```

---

# 🔙 13. Undo Last Commit

Keep changes:

```bash
git reset --soft HEAD~1
```

Discard changes:

```bash
git reset --hard HEAD~1
```

---

# 🔎 14. View Commit History

```bash
git log --oneline
```

---

# ⚠️ 15. Abort a Bad Merge

```bash
git merge --abort
```

---

# 🧠 16. Agent Workflow Rules (Critical)

Agents MUST follow:

```text
- NEVER commit directly to main
- ALWAYS create a feature branch
- ALWAYS push branch only
- NEVER merge PRs
- STOP if repo is dirty or conflicts occur
```

---

# 🧪 17. Full Example Workflow

```bash
git clone git@bitbucket_<ORG>_<AGENT>:<ORG>/<REPO>.git
cd <REPO>

git checkout main
git pull origin main

git checkout -b feature/test-change

echo "test" >> test.txt
git add .
git commit -m "feat: test change"

git push -u origin feature/test-change
```

---

# 🧼 18. Full Cleanup After Work

```bash
git checkout main
git pull origin main

git branch -d feature/test-change
git fetch --prune
```

---

# 🧩 Key Concept (Control Plane Mental Model)

```text
main branch     = protected truth
feature branch  = agent workspace
PR              = human approval boundary
```

