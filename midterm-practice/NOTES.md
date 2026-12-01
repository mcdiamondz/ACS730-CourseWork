# Midterm Practice -- Notes

## Task 5: git hygiene

Deleting the `.tfstate` file and credential strings in the latest commit is not sufficient because Git retains the full history: the sensitive data and state file remain accessible in prior commits via `git log`, `git show`, or `git checkout <old-commit>`, and anyone with repository access can recover them. True remediation requires rewriting history (e.g., `git filter-repo` or BFG Repo-Cleaner) and force-pushing, plus rotating any exposed credentials.
