# Garden Bird Counter

![](https://img.shields.io/badge/status-active-green?style=flat-square)

*Please note : well, it is the... 85th bird counter app, apparently... ([source](https://github.com/search?q=birds+counter))*

A mobile-friendly page for recording birds seen in your garden. Counts are saved in your browser, and the page shows when they were last updated.

- Use **Clear all** to reset the counts.
- Add a row to describe an unidentified bird; each row counts as one observation.
- The page uses English by default and French when your browser’s primary language is French.
- The resources include a printable checklist, an LPO Île-de-France inventory sheet, and a link to the list of bird species recorded in France.

This is an approximate mobile version of the [“Transmit observations from my garden”](https://www.oiseauxdesjardins.fr/) page.

## Use

Visit https://garelaplusproche.fr/oiseaux-jardins

## Run locally

Start a local server:

```sh
python -m http.server 8000
```

Then open http://localhost:8000/. Data is stored only in this browser and at this address; it does not sync across devices.

## Deploy

Set up `.sftp-deploy.conf` using `.sftp-deploy.conf.example` with your SFTP username and password. Run `.\deploy.ps1` to upload the page over SFTP to `www/oiseaux-jardins/index.html` (the `oiseaux-jardins` directory in the FTP web root). The script verifies the server's pinned SSH host key and updates the publication date on each successful deployment.

## Publishing changes

In requests, **pousse** means stage the relevant changes, commit them, and push to `origin main`. It does not deploy the site.

**Déploie** means run `.\deploy.ps1`. It updates the publication date and uploads and verifies `www/oiseaux-jardins/index.html` over SFTP. It does not commit or push changes.

When both are requested, deploy first, then commit and push so the published date is included in Git.
