# Owner profile

Standing preferences for every new project. Detect what can be detected (GitHub login, git identity, OS, installed tools) instead of storing it here, and confirm anything below that might not fit a particular project.

## Working style
- Wants questions and pushback, not silent compliance: disagree with reasons when a direction looks wrong, and ask when something is ambiguous.
- Design discussion before any code. The foundation docs are written before M0.
- Learning to run projects without an assistant: the docs must work on their own, and explanations cover the commands behind an action, not just the result.
- Comes from GitLab CI; GitHub Actions is newer. When explaining CI, map it to GitLab concepts and use the project's real files as examples.

## Environment
- Development in **WSL2 (Ubuntu)** on a **Windows 11 Home** laptop, inside VS Code. WSLg works (Linux GUI apps open on the Windows desktop); KVM is available.
- **No development tools on Windows**: no JDK, Node, Python, Gradle, IDE, or SDKs there. Builds run in WSL or CI. Windows only receives the app itself (a deletable portable folder or an installer).
- WSL uses NAT networking: it reaches LAN devices by IP address but can't discover them by multicast.
- Windows 11 Home has no Windows Sandbox.

## GitHub
- Personal account, Free plan. New code repos are **public**: everything committed, plus issues, Actions logs, and releases, is visible to anyone from the first push.
- Public repos on Free get free standard Actions runners and can enforce rules on `main` with a ruleset (D-001), so the kit does.
- No default license: the kickoff asks for each project.

## Git and releases
- One branch per milestone, squash merges, Conventional Commits, CI picks the versions (D-001–D-003 in the templates).
- Local commits without asking. Anything that leaves the machine (push, tag, PR, merge, workflow run, settings, secrets) only after an explicit go-ahead, every time.
