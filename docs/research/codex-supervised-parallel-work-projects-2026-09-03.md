# Projects for supervised parallel Codex work

Status: research complete, checked 2026-09-03.

## Decision summary

The best match is not a heavy autonomous orchestrator. It is a thin host-side
session/worktree manager that continues to launch the real Codex CLI, with the
human remaining responsible for task selection, feedback, review, and merge.

No reviewed project satisfies all of these at once:

- a large, established community;
- true open-source licensing;
- automatic per-task isolation and lifecycle hooks;
- excellent phone supervision;
- and documented continuity with tasks in OpenAI's first-party Codex clients.

In particular, none of the reviewed project documentation promises that
sessions launched by the project will appear in OpenAI's native Codex clients.
Treat every candidate as a separate control surface around a locally installed
Codex CLI until a pilot proves otherwise.

The strict overall shortlist is:

1. **Claude Squad** — first pilot for the smallest step from the current SSH
   workflow to several supervised, isolated tasks.
2. **Superset** — strongest integrated option: Codex workspaces, isolation,
   attention state, reviews, automations, and MCP control. It ranks second, not
   first, because the SSH-host workflow depends on a commercial Remote Access
   service and Superset's clients, not documented continuity with native OpenAI
   clients.
3. **workmux** — best composable host-side option when repeatable worktree
   setup, lifecycle hooks, attention status, and recovery matter more than a
   polished cross-device UI.

This is an overall ranking, not an open-source ranking; the request did not make
OSI-approved licensing a requirement. Superset is **source available under the
Elastic License 2.0 (ELv2), not open source**, and its remote-host feature is
commercial. If OSI-open-source licensing is required, the top three become
**Claude Squad, workmux, and Happy**. Happy is also the best phone-first
alternative, but it overlaps the existing native clients and does not provide
automatic Git isolation. If replacing the Codex harness is acceptable,
**OpenCode** is the strongest mature open-source alternative.

## Evaluation method

Projects were ranked for this specific operating model, not for maximum agent
autonomy:

1. keep the human in the task, interruption, and acceptance loop;
2. preserve the installed Codex CLI and its project environment when the
   project explicitly supports that;
3. make multiple tasks visible and independently resumable;
4. isolate concurrent edits with Git worktrees;
5. support mid-run input instead of ticket-only handoffs;
6. work on a Linux SSH host and remain usable from a laptop or phone;
7. minimize new databases, queues, agents, and failure layers;
8. expose setup/cleanup hooks and reviewable Git state;
9. show credible current maintenance, releases, and community adoption; and
10. support or at least not replace the existing skills/MCP-equipped Codex
    runtime.

Only first-party project sites, documentation, repositories, releases, and
issues were used. GitHub stars and forks are volatile adoption signals, not a
quality guarantee. Counts below are snapshots from 2026-09-03.

## Comparison

| Project | Actual Codex CLI | Parallel isolation | Phone supervision | Mid-run steering | Hooks / automation | Release and community signal | Main trade-off |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Claude Squad](https://github.com/smtg-ai/claude-squad) | Explicitly supported | Git worktree + tmux per task | SSH terminal only | Attach, reprompt, pause, resume | Minimal | 8.4k stars, 618 forks; v1.0.20 on 2026-08-20 | Simple and proven, but little workflow automation and no mobile UI |
| [Superset](https://github.com/superset-sh/superset) | Explicitly fully supported | Automatic worktree per workspace | Remote-host access; iOS client still announced as coming soon | Terminal, agent status, diff comments | Schedules, setup scripts, CLI, SDK, MCP | 13.7k stars, 1.2k forks; desktop 1.25.1 on 2026-08-31 | Closest all-in-one fit, but Elastic License 2.0 and Remote Access is a Pro relay service |
| [workmux](https://github.com/raine/workmux) | Explicitly detected and launched | Git worktree + tmux/window or session | SSH terminal only | Dashboard can preview and send input; Codex working/waiting/done status | Strong lifecycle hooks, layouts, setup and recovery | 2.4k stars, 314 forks; v0.1.254 on 2026-09-03 | Excellent fit but still pre-1.0 and changing rapidly |
| [Happy](https://github.com/slopus/happy) | Wraps an installed, logged-in Codex CLI | Multiple sessions; caller must supply separate paths/worktrees | Native iOS/Android plus web, push notifications | Send, stop, approve, resume, inspect history | Persistent daemon and remote-control CLI; no worktree lifecycle | 23.6k stars, 2.0k forks; CLI 1.2.2 on 2026-08-27 | Open-source #3 and best mobile UX, but adds its own daemon/client/relay and lacks automatic isolation |
| [OpenCode](https://github.com/anomalyco/opencode) | No; it is a different agent harness using OpenAI or other models | Multiple/child sessions, but no documented automatic worktree per session | Web UI served from the host | Full interactive sessions and approval rules | Skills, MCP, plugins, server API, subagents | 203.5k stars, 26.6k forks; v1.18.27 on 2026-09-02 | Large and capable, but replaces Codex behavior/session semantics rather than supervising Codex |

### What “Codex-compatible” means here

Claude Squad, Superset, workmux, and Happy explicitly launch or wrap the
installed `codex` executable. That is materially different from a product that
merely supports OpenAI models. It should allow the CLI to see the working
directory and its normal project instructions. However, their documentation
does not provide a compatibility contract for every Codex skill, MCP server,
hook, approval mode, or native-client feature. Preservation of the current
setup is therefore a pilot criterion, not an assumed fact.

## 1. Claude Squad

### Why it ranks first

[Claude Squad's README](https://github.com/smtg-ai/claude-squad#readme)
describes exactly the smallest useful abstraction: a terminal application that
runs Codex and other CLI agents in separate tmux sessions and Git worktrees. It
keeps an instance list, shows a preview or diff, lets the operator attach and
reprompt, pauses/resumes work, and can commit and push a selected branch. There
is no Jira-like ticket model, supervisor agent, or distributed execution graph.

That makes it the lowest-risk test of the core hypothesis: whether a single
roster of three to five independent Codex sessions increases completed work
without increasing supervision and recovery cost too much.

The project is past 1.0 and is still maintained. The
[release history](https://github.com/smtg-ai/claude-squad/releases) shows
v1.0.20 on 2026-08-20, including recovery of instances whose tmux process died,
and earlier 2026 releases include UI-loop performance work, stale-preview fixes,
worktree cleanup tests, selectable source branches, and session profiles. Its
8.4k stars and 618 forks form a meaningful community for this young category.

### Important limits

- It is a TUI, not a phone application. Mobile supervision means SSH into the
  same tmux environment, not using the native Codex client.
- The feature set is intentionally small: no documented schedules, lifecycle
  hooks, MCP control plane, attention notifications, or browser dashboard.
- The README still tells Codex users to set `OPENAI_API_KEY`. Because current
  Codex installations may use a different login path, confirm that the existing
  authenticated CLI works without changing billing or credential handling.
- Automatic worktrees improve isolation but also impose a lifecycle that must
  agree with the repository's own worktree policy.

### Best pilot question

Can one terminal roster run three ordinary tasks, surface enough state to know
which needs attention, and let the operator review/accept each branch with less
overhead than three native-client tasks?

## 2. Superset

### Why it ranks second

[Superset](https://github.com/superset-sh/superset#readme) combines more of the
desired capabilities than any other reviewed project: first-class Codex CLI
workspaces, an automatic Git worktree per workspace, persistent terminals,
agent attention indicators, a diff viewer with comments, project setup scripts,
scheduled agent work, a CLI/SDK, and an
[MCP server](https://docs.superset.sh/mcp-server) that can create workspaces,
launch agents, and read or write their terminals. Its repository had about
13.7k stars and 1.2k forks, and
[desktop release 1.25.1](https://github.com/superset-sh/superset/releases) shipped
on 2026-08-31.

This puts useful human controls around parallel workers without requiring the
Jira-style planning hierarchy that the user rejected. The MCP surface is
especially relevant: an MCP-equipped Codex task could act as a thin dispatcher
or inspector for Superset workspaces when that is useful, without introducing
another planning agent.

### Important limits

- Superset's repository explicitly describes the code as **source available
  under Elastic License 2.0 (ELv2)**. It is not OSI-approved open source.
- Its documented [Remote Access](https://docs.superset.sh/remote-access) path is
  a **Pro** feature. It runs a headless host daemon, sends access through
  Superset Relay, and connects from another Superset desktop app. Enabling or
  disabling remote access restarts the host and interrupts its terminals.
- The repository still describes the iOS client as “coming soon.” The remote
  workflow therefore improves laptop access today, but is not a mature native
  phone answer on the reviewed evidence.
- Superset's MCP endpoint lets another agent manage Superset tasks, workspaces,
  devices, and terminals. That does **not** mean a worker task appears in an
  OpenAI first-party client. Neither the README nor remote-access/MCP docs
  promise native OpenAI-client session continuity; the documented control
  surfaces are Superset clients and Superset MCP. Using a native Codex task as
  an MCP intermediary may also add an avoidable layer and extra model turns.
- A scheduled automation reports success when its workspace is created, not
  when the agent's requested outcome is correct. Human review still owns the
  acceptance boundary.

### Best pilot question

Do Superset's integrated status, review, automation, and worktree controls save
enough supervision time to justify ELv2, Remote Access Pro, and a separate
client surface?

## 3. workmux

### Why it ranks third

[workmux](https://github.com/raine/workmux#readme) deliberately builds on Git,
tmux (with optional alternative terminal backends), and the user's existing
coding agent instead of replacing them. It creates a worktree and matching
terminal window/session, injects a task prompt into the configured `codex`
command, and provides a dashboard for agents and worktrees.

It has the best operational fit of the candidates:

- configurable `post_create`, `pre_merge`, and `pre_remove` hooks;
- configurable file copy/symlink operations for worktree-local dependencies;
- pane layouts for agent, tests, server, and logs;
- background task creation and prompt files;
- merge, rebase, removal, and one-command cleanup;
- a dashboard with diff review and command sending;
- `resurrect` support after a crash; and
- bundled setup for status hooks and skills.

These capabilities are documented in the
[README and command reference](https://github.com/raine/workmux#commands). The
[release history](https://github.com/raine/workmux/releases) is exceptionally
active: v0.1.254 shipped on 2026-09-03, with several other releases in the same
week. The repository had about 2.4k stars, 314 forks, and more than 2,200 commits
at the time of review.

### Important limits

- The same rapid release cadence and `0.1.x` version line make it less mature
  than its feature depth suggests. Pin a version during a pilot.
- Its current [status-tracking documentation](https://workmux.raine.dev/guide/status-tracking/)
  explicitly supports Codex working, waiting, and done states. Codex permission
  prompts use the waiting state, and `last-done` cycles through completed or
  waiting agents. Registration begins on the first turn because the Codex
  session hook is turn-bound. This is a strength, not a limitation; the residual
  risk is compatibility with the user's exact Codex build and hook setup.
- It is terminal-first. The phone path is still SSH/tmux; it does not add a
  native mobile client or first-party Codex task integration.
- More hooks and layout options create more configuration surface than Claude
  Squad, though still far less than a ticket/database-driven orchestrator.

### Best pilot question

Do setup hooks, status, recovery, and one-command worktree cleanup save enough
time to justify a small per-repository configuration file?

## Open-source #3 and phone-first alternative: Happy

### Why it remains conditional

[Happy](https://github.com/slopus/happy#readme) is the strongest open-source
mobile control surface in the reviewed set. Its normal mode runs `happy codex`
around an installed and authenticated Codex CLI. The mobile/web clients can
start and resume sessions, take control between devices, and send push
notifications when attention is needed. Session payloads are described as
end-to-end encrypted.

The [Happy CLI documentation](https://github.com/slopus/happy/blob/main/packages/happy-cli/README.md)
documents a persistent local daemon that can spawn and manage sessions without
an open terminal. The separate
[remote-control CLI](https://github.com/slopus/happy/blob/main/packages/happy-agent/README.md)
can list machines and sessions, spawn a Codex session on a machine/path, send
messages, read history, query status, wait for idle, and stop a session. This is
useful for a thin personal queue without introducing Jira or a planning agent.

The project has the largest community among direct Codex wrappers in this
shortlist: about 23.6k stars and 2.0k forks. The
[release history](https://github.com/slopus/happy/releases) shows CLI 1.2.2 on
2026-08-27 and multiple 2026 releases with multi-session, reconnect, resume,
mobile, and Codex fixes.

### Important limits

- Happy manages sessions, not source isolation. Starting several sessions in
  one checkout can create exactly the write collisions that a throughput tool
  must prevent. Create a worktree per task first, or pair it with a separate
  worktree manager.
- It introduces a Node-based daemon, Happy account/pairing, a mobile/web client,
  and by default the Happy relay/server. A custom server is supported, but
  self-hosting adds the operational complexity the user wants to avoid.
- It overlaps the user's existing mobile/native OpenAI-client capability. Its
  incremental value must come from better multi-session listing, push
  attention, or programmatic session control.
- The high issue/PR volume and recent session reliability fixes show a healthy
  but fast-moving product. Test reconnect, approval, interrupt, and resume paths
  before depending on it.

### Best pilot question

Does Happy reduce time-to-notice and time-to-answer for blocked agents compared
with the current native clients, after accounting for its extra daemon and
relay?

## Conditional alternatives

### OpenCode: mature alternative harness, not a Codex manager

[OpenCode](https://github.com/anomalyco/opencode) is by far the largest active
open-source project reviewed. It offers a
[hosted web interface](https://dev.opencode.ai/docs/web/) with session listing,
a client/server architecture, granular approvals,
[SKILL.md discovery](https://opencode.ai/docs/skills), MCP servers, plugins,
custom agents, and foreground/background subagents. Its
[provider documentation](https://dev.opencode.ai/docs/providers) also documents
ChatGPT Plus/Pro OAuth.

It is not the Codex CLI. It has its own prompts, tools, permission model,
session semantics, and client. It also does not document automatic per-session
Git worktree isolation. It is worth a contained comparison if changing harness
is on the table, but it should not be presented as a way to scale the current
Codex environment unchanged.

### OpenHands: mature but operationally wider than needed

[OpenHands](https://github.com/OpenHands/OpenHands) has a very large community,
a self-hosted web GUI, persisted conversations, skills, hooks, and
[MCP configuration](https://docs.openhands.dev/openhands/usage/cli/mcp-servers).
Its recommended local GUI uses Docker and a sandbox container, and it is its own
agent runtime rather than a Codex session manager. The extra runtime, model
configuration, container lifecycle, and migration of current instructions make
it a poor match for a user explicitly avoiding orchestration and debugging
layers.

## Rejected or watch-list projects

- **Agent Deck** is the strongest watch-list candidate and may already be worth
  a small technical spike. Its
  [official repository](https://github.com/asheshgoplani/agent-deck#readme)
  documents Codex status detection through the Codex notify hook, MCP attachment,
  session organization and forking, Git worktree creation with setup/destruction
  scripts, remote SSH session listing/attach/drain, and a token-protected browser
  terminal. [Release 1.15.0](https://github.com/asheshgoplani/agent-deck/releases/tag/v1.15.0)
  shipped on 2026-08-23. This is an unusually exact feature match, but its
  community is much smaller than the finalists and the project is explicitly
  recruiting one or two additional co-maintainers. Its optional conductor and
  Telegram/Slack routing also move toward the multi-agent complexity the user
  dislikes; evaluate the session manager alone if piloting it.
- **Cline Kanban** comes from a much larger parent community and its
  [official documentation](https://docs.cline.bot/usage/kanban) describes
  parallel Codex tasks in isolated worktrees, live output/status, dependencies,
  diff comments, and commit/PR handling. Its
  [remote-access guide](https://docs.cline.bot/kanban/remote-access) supports a
  phone browser through LAN, Tailscale, or an SSH tunnel. The blocker is the
  project's own label: Kanban is a “research preview,” experimental, and
  expected to change. It therefore fails the current stability bar despite the
  excellent feature fit.
- **Vibe Kanban** would previously have been a top fit—workspaces with branch,
  terminal, dev server, diff comments, and Codex—but its
  [official README](https://github.com/BloopAI/vibe-kanban#readme) now states
  that it is sunsetting. Its 28k stars do not offset that lifecycle decision.
- **CC Pocket** has a compelling feature set—mobile Codex control, approvals,
  Git/diff views, reconnect handling, and worktree sessions—but
  [the repository](https://github.com/K9i-0/ccpocket) was created in February
  2026 and had about 1.1k stars and 103 forks. It is active, but not yet large or
  old enough to meet the requested stability bar.
- **webmux**, **Chimaera**, **Arbor**, **agent-overseer**, and similar dashboards
  often match the desired workflow unusually well. Their first-party
  repositories were very new and had communities ranging from single digits to
  low hundreds at the review date. They belong on a watch list, not in a
  stability-first top three.

## Recommended experiment

Do not stack the projects. The extra layers would recreate the complexity this
exercise is meant to avoid. Compare them as mutually exclusive control planes.

1. Pilot **Claude Squad** on a disposable or low-risk repository with three
   independent tasks. Confirm current Codex login, project instructions, skills,
   MCP servers, permission requests, interruption, resume, diff review, and
   cleanup.
2. Compare **Superset** only after deciding that ELv2 and Remote Access Pro are
   acceptable. Use the same tasks and measure whether its integrated review,
   status, and automation justify leaving the native OpenAI-client task surface.
3. Repeat with a pinned **workmux** version and the smallest possible config if
   open-source, host-local operation and lifecycle hooks are more important than
   a cross-device UI.

Trial **Happy** separately only if phone attention latency remains a real
bottleneck, or substitute it for Superset in an OSI-open-source-only evaluation.
Compare it directly with the existing OpenAI clients; do not add it merely
because it has more surfaces.

Measure:

- accepted tasks completed per day;
- active human supervision minutes per accepted task;
- time between an agent needing input and receiving it;
- failed resume/reconnect attempts;
- worktree collisions or cleanup failures;
- time spent debugging the orchestration layer; and
- whether existing skills, MCP servers, approvals, and repository rules behave
  identically.

Stop after the first tool that improves accepted throughput without raising
orchestration/debugging time. A sensible steady state is one host-side
worktree/session manager and one client surface, not a stack of managers.

## Games Factory repository constraint

This repository requires each active game to use a persistent linked worktree
and to run `./tool/gf worktree bind <game>` immediately after creation. Generic
ephemeral worktree creation or automatic removal can violate that contract.
For Games Factory specifically, configure any chosen tool around already-bound
game worktrees, or prove the required bind and retention lifecycle in an
isolated pilot before letting it create game workspaces.
