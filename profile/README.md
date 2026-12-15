<p align="center">
  <img src="https://raw.githubusercontent.com/datacrew-space/.github/main/profile/logo-datacrew-banner.png" alt="DataCrew" width="320">
</p>

# Welcome to DataCrew

DataCrew is a community of pretend-gineers: data and business analysts who've ended up in engineering with AI doing most of the typing. We swap open-source tooling and ideas in our Slack community while we vibe our way through scaffolding apps, websites and workflows. If you vibe-code with pride and wanna trade the slop for something SOLID, you found the right spot.

The Slack started as the largest independent Domo User Group. When AI opened up what a data person can build, we made room for that too.

**Find us:** [Website](https://datacrew.space) · [YouTube](https://www.youtube.com/@datacrew) · [Slack](https://join.slack.com/t/domousergroup/shared_invite/zt-3u8n0h9sh-igBlIJS_TcAR~7sr7xYXmQ)

## Where to start

New here? Start with the vibe-coder series and work outwards.

```mermaid
flowchart LR
    start["<b>Start here</b><br/>ci-for-vibe-coders"] --> example["greenhouse<br/>a worked example"]
    start --> solid["<b>Keep it solid</b><br/>ci-workflows<br/>app-baseline"]
    solid --> blocks["<b>Building blocks</b><br/>domain-state<br/>crew-logger<br/>crew-auth<br/>crew-redact"]
```

### Start here

- [**ci-for-vibe-coders**](https://github.com/datacrew-space/ci-for-vibe-coders): a syllabus for the vibe-coder series. You install one step at a time into your own repository.
- [**ci-for-vibe-coders-greenhouse**](https://github.com/datacrew-space/ci-for-vibe-coders-greenhouse): a worked example, a small greenhouse monitoring website with one branch per video.

### Keep it solid

- [**ci-workflows**](https://github.com/datacrew-space/ci-workflows): reusable GitHub Actions workflows, including a Claude code-review loop.
- [**app-baseline**](https://github.com/datacrew-space/app-baseline): scaffolds, design-system tooling and CI callers for application repos.

### Building blocks

- [**domain-state**](https://github.com/datacrew-space/domain-state): a spec and reference implementation for durable, editable state that humans and agents both change through small typed operations.
- [**crew-logger**](https://github.com/datacrew-space/crew-logger): structured logging for Python and TypeScript.
- [**crew-auth**](https://github.com/datacrew-space/crew-auth): verification for `dc_` JWTs and RFC 9068 access tokens.
- [**crew-redact**](https://github.com/datacrew-space/crew-redact): find and replace secret values in data, by name and by shape.
