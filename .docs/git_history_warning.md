# GIT HISTORY WARNING

This repository is periodically cleaned up—including Git object pruning, commit history rewrites, and force pushes.

## Potential Impacts
- **Commit Hash (SHA) Changes:** Old commit hashes may change or become unavailable after history cleanup and garbage collection.
- **Diverged Branches:** Previously cloned local branches may diverge from the remote, causing conflicts when running `git pull`.

## Recommendations for Users & Scripts
- **Do not rely on raw commit hashes** (such as checking out a specific SHA inside automated scripts).
- If you encounter errors during `git pull` or `git checkout` after a history cleanup, perform a **fresh clone** or force-sync your local copy (`git fetch` followed by `git reset --hard origin/<branch>`).