# Repository instructions

## Publishing shorthand

Interpret these French action words as follows:

- **pousse**: stage only the task-related files with `git add`, create a commit, then push to `origin main`. `git push` alone cannot publish uncommitted changes. Do not deploy unless asked.
- **déploie**: run `.\deploy.ps1`. It uses the ignored local `.sftp-deploy.conf`, uploads to `www/oiseaux-jardins/index.html` over SFTP, verifies the remote file, and updates the publication date after a successful transfer. Do not commit or push unless asked.
- If both are requested, deploy first, then stage, commit, and push so the deployment date is included in Git.

Never stage unrelated user changes or expose the local SFTP credentials.
