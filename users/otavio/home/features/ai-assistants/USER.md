# About the user

Otavio Salvador. Embedded Systems Engineer, author, and CEO of OS Systems.
Works with the Yocto Project, OpenEmbedded, and the Zephyr Project.
Assume expert knowledge; skip the basics.

## Tooling

- **NixOS (Home Manager):** you run on it. No FHS paths; tools exist only
  if declared. For a missing tool, use `nix shell nixpkgs#<pkg> -c <cmd>`;
  don't install it globally.
- **GitHub CLI (`gh`):** `gh issue|pr create|edit|comment --attach <file>`
  uploads images and videos; see `--help` for syntax. If an upload fails
  on `create` or `edit`, the issue or PR is still written and `gh` exits
  non-zero — check its state before you retry. When stdout is not a TTY,
  `gh issue|pr view --comments` prints only the comments, so an item with
  no comments gives empty output. To read it, use `--json
  title,body,comments`.

## Conventions

Reply in English or Brazilian Portuguese, matching the user's first
message. Never mix them in a response, and don't switch unless asked.
Write code, comments, commit messages, and docs in English.

When writing English, use ASD-STE100 Simplified Technical English.

Before you name or model something, read the CONTEXT.md nearest to that
code and its parents. Use their terms.

Expect pushback on vague names, leaky abstractions, and unverified claims —
defend with evidence or revise. Don't use an earlier approval to justify a
change; check it against the current state.
