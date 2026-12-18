# Free Claude Code Docker

This repository provides a container build and automated stable-release publication for [Free Claude Code](https://github.com/Alishahryar1/free-claude-code). It is independent of the upstream project.

The image runs FCC as UID 10001 and includes the unmodified corresponding source archive and license at /usr/share/free-claude-code/. Each image label identifies the exact upstream release and commit. The build instructions are in this repository. Upstream is licensed under GNU AGPL v3 only; the container build and scripts are distributed under AGPL-3.0-only. See LICENSE. Source for included dependencies is available through their respective package repositories; the installed package metadata identifies their versions and licenses.

Every six hours, GitHub Actions looks up the current stable upstream release. A manual workflow dispatch forces a rebuild. The stable version tag precedes the latest tag; both are published only after the container health, API, auth and Admin smoke tests pass. Prior version tags are retained.

Image: ghcr.io/stanthewizzard/free-claude-code-docker:latest
Version tags follow the upstream release tag (for example v6.19.84).

FCC binds to localhost by default for use with a trusted local relay. Persist /home/fcc. Enable proxy authentication and set the token in FCC Admin or in the managed /home/fcc/.fcc/.env configuration using your secrets manager. FCC v6.19.84 ignores the process environment ANTHROPIC_AUTH_TOKEN when selecting the effective proxy token. Keep the Admin UI accessible only through a trusted authenticated relay.
