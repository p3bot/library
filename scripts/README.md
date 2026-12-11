# library Scripts

Scripts in `./scripts/` for managing CUE modules in the p3bot/library repository.
All scripts are designed to be run from the repository root.
Scripts automatically locate the repository root via their own path.

## validate-module

Validate a CUE module by running cue vet and cue export, then checking the template
start would render for a role, task, or context module: it must parse and use only
known placeholders.
The module type file (role.cue, task.cue, context.cue, agent.cue, skill.cue, index.cue)
is detected automatically.

Usage: validate-module <module-dir>

Arguments:

  module-dir    Path to the module directory relative to the repository root

Examples:

  validate-module roles/git/agent
  validate-module tasks/golang/debug
  validate-module index

Notes:

- Does not run cue mod tidy - run that manually when first creating a module
- Exits non-zero on any validation failure
- Requires Go for the template check (render-template.go --check)

## validate-index

Validate the index module by running cue vet and asserting the non-TTY
default-resolution contract: every bin appearing in two or more agent index
entries must have at least one entry whose key ends `/interactive` or has no
slash. It also asserts that every agent entry's `bin` equals the `bin` its
recipe module exports; a recipe that sets no `bin` fails. Recipes are read
from the repository root whatever the index-dir. The checks are computed in
CUE so the script has no dependencies beyond the CUE CLI.

Usage: validate-index [<index-dir>]

Arguments:

  index-dir    Path to the index module (default: index/)

Examples:

  validate-index
  validate-index path/to/fixture-index

Notes:

- Exits non-zero on cue vet failure, any contract violation, or any bin mismatch
- Violations print as JSON listing each offending bin and the keys involved
- See docs/agent-patterns.md for the contract rationale

## validate-schemas

Vet the schemas package, then check each field that has fixtures. A checked
field has a legal example `docs/examples/legal/<field>.cue` and a reject
directory `docs/examples/reject/<field>/`. The legal example must unify, and
each reject fixture must fail with an error whose value path names the field.

Usage: validate-schemas

Examples:

  validate-schemas

Notes:

- Run from anywhere; the script finds the repository root
- Exits non-zero when a legal example is rejected, a fixture is accepted, a fixture fails for a reason other than its field, or a field has a legal example without a reject directory or the reverse
- A syntax error does not count: the fixture path also names the field, so the script matches the CUE value path, not a substring
- Adding a checked field adds fixtures and does not edit the script
- The fixtures stay outside `schemas/` so `cue vet ./...` does not load them

## publish-module

Create a git tag and publish a single CUE module to the CUE registry.
Does not push to the git remote - use git-push after publishing all modules.

Usage: publish-module <module-path> <version>

Arguments:

  module-path    Path to the module directory relative to the repository root
  version        Semantic version to publish (e.g., v1.0.0, v1.2.3)

Examples:

  publish-module roles/git/agent v1.0.0
  publish-module tasks/golang/debug v1.0.0
  publish-module roles/golang/assistant v1.0.0

Notes:

- Validates version format (must match vX.Y.Z)
- Checks that the git tag does not already exist locally before tagging
- Does not validate the module - run validate-module first if needed
- Does not push to origin - run git-push after all modules are published
- Order is tag locally then publish, matching docs/publishing.md. Push is
  deferred to git-push so a failed publish requires only a local
  `git tag --delete`, with no remote cleanup. This script is a helper; the
  procedure lives in docs/publishing.md.

## publish-index

Detect the next index patch version, create a git tag, publish the index
module to the CUE registry, then push main and the index tag to origin.

Assumes index/index.cue has already been committed before running.

Usage: publish-index

Arguments: none

Example:

  publish-index

Notes:

- On first publish (no remote `index/*` tag), seeds `v1.0.0`
- On subsequent runs, reads the latest remote index tag via git ls-remote and
  bumps the patch version. That auto-patch is not the version source for a
  publish; derive the index version from docs/publishing.md
- Warns if index/index.cue has uncommitted changes and exits without publishing
- Order is tag locally → publish to registry → push main and the index tag,
  matching docs/publishing.md
- Does not push module tags - those are pushed separately via git-push
- This script is a helper; the procedure lives in docs/publishing.md

## git-push

Push the main branch and all local tags to origin.

Usage: git-push

Arguments: none

Example:

  git-push

Notes:

- Run after publish-module to push module git tags to origin
- Safe to run multiple times (git push is idempotent for existing refs)
- Does not publish to the CUE registry - use publish-module or publish-index

## render-template

Render a context, task, or role template with real system values.
Accepts a module directory path, runs cue export to read the module, and executes
the template start would use (prompt, else file, else command output) with live
environment data populated.

Usage: go run scripts/render-template.go [--check] <module-dir>

Arguments:

  module-dir    Path to the module directory

Optional arguments:

  --check       Parse the template and reject unknown placeholders, without rendering.
                Runs no module commands

Examples:

  go run scripts/render-template.go contexts/home/dotagents/environment
  go run scripts/render-template.go tasks/golang/debug
  go run scripts/render-template.go --check roles/git/agent

Notes:

- Requires Go to be installed (stdlib only, no go.mod needed)
- Populates all standard template variables from the live system
- file_contents is read eagerly if a file field is set; @module/ resolves against module-dir
- command_output is executed eagerly, once, if a command field is set
- instructions is always empty (not applicable outside the CLI)
- --check skips a file outside the module bundle and command output, which only exist at runtime
- Agent modules have no template, so nothing is rendered for them
