# Golang CLI Design Guide

## Purpose

This guide defines the p3bot architecture, patterns, and conventions for building command-line tools in Go. It is derived from production CLIs and targets AI agents tasked with scaffolding or building new CLI projects.

This guide is the Go implementation of the p3bot CLI design guide. Load that guide first with `start get contexts:cli/design`; rule numbers cited here refer to it. Where this guide departs from it, it says so and why.

Every p3bot Go CLI builds on the `github.com/p3bot/x` module, at `v0.7.0` or later. x implements the tool-agnostic parts of cli/design: exit codes, error payloads, the envelope, runtime modes, signals, durations, versions, user directories, atomic writes, file locks, and agent skills. Use x for everything it provides and never copy its behaviour into a CLI, so a change to cli/design reaches every CLI through one x release. A gap in x is fixed in x; where this guide shows a workaround, it names the x ticket that removes it. Names here are as x `v0.7.0` exports them. x requires Go 1.27, so the CLI's `go.mod` does too.

Follow this guide when creating a new Go CLI. Deviate only when the domain demands it, and document why.

Sections that open with "Applies when:" apply only when that condition holds; skip them otherwise, including their MUST rules. Every other section applies to every CLI.

Code examples are written to be copied. Their comments are the ones the generated code should keep: none unless the why is non-obvious, one short line, and a godoc summary on every exported type, function, constant group, and variable. Methods that only satisfy a standard interface, such as `Error` and `Unwrap`, need none. Explanations for the reader live in the prose around each example.

## Project Layout

Follow the standard Go project layout. The structure below shows the recommended internal packages for CLI tools.

```none
<project>/
├── cmd/<name>/
│   └── main.go
├── internal/
│   ├── cli/
│   ├── codes/
│   ├── api/
│   ├── config/
│   └── <domain>/
├── testdata/
├── scripts/
├── docs/
├── go.mod
├── go.sum
├── .golangci.yml
├── LICENSE
└── README.md
```

Package purposes:

- cmd/name/main.go — Minimal entry point. Runs the CLI under x's signal handling and exits
- internal/cli/ — Cobra command tree, the per-invocation `app`, the error boundary, result types, the embedded SKILL.md
- internal/codes/ — The CLI's domain error and warning codes (see "Error Codes")
- internal/api/ — HTTP client, authentication, pagination, the coded `APIError`
- internal/config/ — Environment variable loading, config files, fallback chains
- internal/domain/ — Domain-specific packages as needed (e.g. converter, models, jira)

Not every CLI needs every package. A simple CLI might only need `cli/` and `codes/`. Add packages as complexity demands.

Note: `testdata/` at the project root holds test fixtures (JSON responses, sample files). `scripts/` holds manual and integration test scripts.

## Entry Point

cmd/name/main.go is the three lines from the x README:

```go
package main

import (
	"os"

	"github.com/p3bot/x/clikit/fault"
	"github.com/p3bot/x/clikit/interrupt"
	"github.com/p3bot/x/clikit/mode"
	"github.com/p3bot/x/clikit/output"

	"<module>/internal/cli"
)

func main() {
	err := interrupt.Run(cli.Execute)
	err = output.New(os.Stdout, os.Stderr, mode.Modes{}).Err(err)
	os.Exit(fault.ExitCode(err))
}
```

Rules:

- No application logic, flag parsing, or configuration loading in main
- The only responsibilities are: run, print what is still unprinted, exit

`interrupt.Run` gives `Execute` a context cancelled by SIGINT or SIGTERM and pins 128+signum when a signal arrives (see "Signal Handling"). Every error `Execute` returns has already been printed by the error boundary and is marked so; `Output.Err` passes a printed error through unchanged and prints anything else as plain text, so no error is lost. `fault.ExitCode` is the one exit decision.

## CLI Architecture

### Process State

Everything the run reads from the process is captured once, at the edge, in a `system` value. Commands read it through the `app`, never from `os`, so tests supply their own:

```go
package cli

import (
	"context"
	"io"
	"os"

	"github.com/p3bot/x/clikit/mode"
	"github.com/p3bot/x/clikit/version"
	"github.com/p3bot/x/clikit/xdg"
)

const cliName = "<cli>"

// Version is set at build time with -ldflags -X.
var Version = version.Dev

// system is the process state a run sees, captured at the edge so tests supply their own.
type system struct {
	stdin   io.Reader
	stdout  io.Writer
	stderr  io.Writer
	modeEnv mode.Env
	dirEnv  xdg.Env
	version version.Info
}

func osSystem() system {
	return system{
		stdin:   os.Stdin,
		stdout:  os.Stdout,
		stderr:  os.Stderr,
		modeEnv: mode.ProcessEnv(),
		dirEnv:  xdg.ProcessEnv(),
		version: version.Resolve(Version),
	}
}

// Execute runs the CLI with the process arguments under ctx. Every error it returns is printed and carries its exit code.
func Execute(ctx context.Context) error {
	return run(ctx, os.Args[1:], osSystem())
}

func run(ctx context.Context, args []string, sys system) error {
	a := newApp(sys)
	return a.execute(ctx, a.newRoot(), args)
}
```

`mode.Env` and `xdg.Env` read the same variables in production. A test builds both from one map (see "Testing").

### Root Command

The `app` is the state of one invocation: the parsed global flags, the detected modes, and the one `output.Output` built from them. `run` makes a fresh `app` and command tree per invocation, so flag values never leak between runs or tests.

```go
package cli

import (
	"io"
	"strings"

	"github.com/p3bot/x/clikit/mode"
	"github.com/p3bot/x/clikit/output"
	"github.com/spf13/cobra"
)

type globalFlags struct {
	json    bool
	verbose bool
	debug   bool
	quiet   bool
	noInput bool
	color   string
}

func (f globalFlags) modeFlags() mode.Flags {
	return mode.Flags{Color: f.color, NoInput: f.noInput, JSON: f.json, Quiet: f.quiet, Debug: f.debug}
}

// app is the state of one invocation.
type app struct {
	sys   system
	flags globalFlags
	modes mode.Modes
	out   *output.Output
}

func newApp(sys system) *app {
	return &app{sys: sys}
}

func (a *app) newRoot() *cobra.Command {
	root := &cobra.Command{
		Use:               cliName,
		Short:             "One-line description",
		Version:           a.sys.version.Version,
		SilenceUsage:      true,
		SilenceErrors:     true,
		Args:              usageArgs(cobra.NoArgs),
		PersistentPreRunE: a.setup,
		RunE: func(cmd *cobra.Command, args []string) error {
			return cmd.Help()
		},
	}

	pf := root.PersistentFlags()
	pf.BoolVar(&a.flags.json, "json", false, "Emit a JSON envelope on stdout")
	pf.BoolVar(&a.flags.verbose, "verbose", false, "Add detail to stdout output")
	pf.BoolVar(&a.flags.debug, "debug", false, "Diagnostic logging to stderr")
	pf.BoolVar(&a.flags.quiet, "quiet", false, "Suppress non-essential output")
	pf.BoolVar(&a.flags.noInput, "no-input", false, "Never prompt; fail fast on missing required input")
	pf.StringVar(&a.flags.color, "color", mode.ColorAuto, "Colour output: auto, always, never")
	root.SetFlagErrorFunc(func(cmd *cobra.Command, err error) error {
		return &usageError{cmd: cmd.CommandPath(), err: err}
	})

	defaultHelp := root.HelpFunc()
	root.SetHelpFunc(func(c *cobra.Command, args []string) {
		var b strings.Builder
		prev := c.OutOrStdout()
		c.SetOut(&b)
		defaultHelp(c, args)
		c.SetOut(prev)
		_ = a.output().Data(helpResult{Help: b.String()})
	})
	// execute writes --version through the Output once Cobra returns.
	root.SetVersionTemplate(`{{"{{"}}""}}`)

	root.AddCommand(a.newItemCmd(), a.newSkillCmd())
	return root
}

// helpResult is the help text, under "help" in the envelope.
type helpResult struct {
	Help string `json:"help"`
}

func (h helpResult) RenderText(w io.Writer) error {
	_, err := io.WriteString(w, h.Help)
	return err
}

// versionResult is the --version answer, under "version" in the envelope.
type versionResult struct {
	Version string `json:"version"`
}

func (v versionResult) RenderText(w io.Writer) error {
	_, err := io.WriteString(w, cliName+" version "+v.Version+"\n")
	return err
}
```

`SilenceUsage` and `SilenceErrors` stop Cobra from printing usage and errors itself; the error boundary prints them instead.

`RunE: cmd.Help()` makes root runnable so cobra renders the full help template (Usage + Flags), not just `Long`. `Args: usageArgs(cobra.NoArgs)` rejects stray positionals and unknown subcommands as usage errors (see "Error Boundary").

Help and `--version` go through the `Output`, so under `--json` they are the envelope of cli/design Rule 3 and in text mode they print as usual. Cobra prints the version before any run hook, so the template prints nothing and `execute` writes `versionResult` (see "Error Boundary").

### Runtime Modes

Interactive, decoration, animation, and debug modes (cli/design, "TTY detection and environment signals") are detected by `mode.Detect` from the global flags and `mode.Env`. `configure` runs it and builds the one `Output` from the result:

```go
// configure detects the modes from f and builds the run's Output from them.
// On a detection error the modes still carry the decoration decision, so the error renders as it should.
func (a *app) configure(f globalFlags) error {
	m, err := mode.Detect(cliName, f.modeFlags(), a.sys.modeEnv)
	a.modes = m
	a.out = output.New(a.sys.stdout, a.sys.stderr, m)
	return err
}

// output returns the run's Output, configuring it from the parsed flags on paths Cobra takes before setup.
func (a *app) output() *output.Output {
	if a.out == nil {
		_ = a.configure(a.flags)
	}
	return a.out
}

func (a *app) setup(cmd *cobra.Command, args []string) error {
	return a.configure(a.flags)
}

func init() {
	cobra.EnableTraverseRunHooks = true
}
```

`mode.Detect` reads `<CLI>_NO_INPUT` and `<CLI>_DEBUG` strictly and returns `INVALID_COLOR` or `CONFIG_INVALID` for a bad `--color` or a malformed variable. Returned from `setup`, either reaches the error boundary as a coded error.

By default cobra runs only the nearest persistent hook, so a subcommand's own `PersistentPreRunE` would silently skip root's. `EnableTraverseRunHooks` (cobra 1.8 or later) runs every ancestor's hook, root first, so subcommands may add their own setup.

The modes are orthogonal: a piped invocation may still be interactive, and stderr may be decorated while stdout is not. Commands read them from `a.modes`: `Interactive()` before prompting, `StdoutDecorated()` or `StderrDecorated()` before emitting ANSI, `Animated()` before animating, `Debug()` before diagnostic logging, `JSON()` and `Quiet()` where output differs. A CLI-owned boolean variable other than those two is read with `a.sys.modeEnv.Bool(name)`, which fails a malformed value with `CONFIG_INVALID`.

### One File Per Command

Each command lives in its own file. Name files after the command hierarchy: `noun.go` for parent commands, `noun_verb.go` for subcommands.

```none
internal/cli/
├── cli.go               # system, Execute, run, the error boundary
├── root.go              # app, newRoot, global flags, modes
├── skill.go
├── SKILL.md
├── completion.go
├── item.go              # Parent: defines "item" command
├── item_list.go         # Subcommand: item list
├── item_create.go       # Subcommand: item create
├── item_get.go          # Subcommand: item get  (alias: view)
├── page.go              # Parent: defines "page" command
├── page_list.go
├── page_create.go
└── page_get.go          # Subcommand: page get  (alias: view)
```

Each file holds one constructor, a method on `app` that declares the command's flag variables, builds the `cobra.Command`, and registers its flags:

```go
package cli

import "github.com/spf13/cobra"

func (a *app) newItemListCmd() *cobra.Command {
	var (
		limit  int
		status string
	)
	cmd := &cobra.Command{
		Use:     "list <project>",
		Aliases: []string{"ls"},
		Short:   "List items",
		Args:    usageArgs(cobra.ExactArgs(1)),
		RunE: func(cmd *cobra.Command, args []string) error {
			// Implementation
			return nil
		},
	}
	cmd.Flags().IntVarP(&limit, "limit", "l", 25, "Maximum results")
	cmd.Flags().StringVar(&status, "status", "", "Filter by status")
	return cmd
}
```

The parent command carries the plural alias, adds its subcommands, and renders help when run bare:

```go
func (a *app) newItemCmd() *cobra.Command {
	cmd := &cobra.Command{
		Use:     "item",
		Aliases: []string{"items"},
		Short:   "Manage items",
		Args:    usageArgs(cobra.NoArgs),
		RunE: func(cmd *cobra.Command, args []string) error {
			return cmd.Help()
		},
	}
	cmd.AddCommand(a.newItemListCmd(), a.newItemCreateCmd(), a.newItemDeleteCmd(), a.newItemGetCmd())
	return cmd
}
```

Rules:

- Always use `RunE`, never `Run` — commands return errors, never print them or call `os.Exit`
- Validate positionals with `usageArgs(cobra.ExactArgs(N))` or `usageArgs(cobra.NoArgs)`, so a wrong count is a usage error; `cobra.ArbitraryArgs` never fails and needs no wrapper
- Give parent commands `Args: usageArgs(cobra.NoArgs)` and `RunE: cmd.Help()` like root; without them, `tool item bogus` prints help and exits 0
- Declare flag variables inside the constructor; no package-level mutable state
- Build the tree in constructors, called from `newRoot`, never in `init()`

### Command Groups

Organise commands into logical groups using Cobra's `AddGroup` in `newRoot` for better help output.

```go
root.AddGroup(
	&cobra.Group{ID: "commands", Title: "Commands:"},
	&cobra.Group{ID: "utilities", Title: "Utilities:"},
)
```

Assign commands to groups via `GroupID` in the command definition.

## Command Design

### Hierarchy

Commands take the `noun verb` shape of cli/design Rule 9:

```none
tool item list --status "Open"
tool item create --subject "Summary" --type Bug
tool page get 12345 --json
```

### Self-Describing Commands

Every command must have `Short` and `Long` descriptions. Include `Example` blocks for non-trivial commands.

```go
cmd := &cobra.Command{
	Use:   "create",
	Short: "Create a new item",
	Long:  "Create a new item in the specified project with the given summary, type, and priority.",
	Example: `  tool item create --subject "Fix login bug"
  tool item create --subject "Add feature" --type Story --description "Description"
  echo "Description" | tool item create --subject "From stdin" --file -`,
}
```

Required, not decoration: `--help` is the flag reference for agents and humans (cli/design Rule 10).

### Aliases

Register each name in Rule 9's "Never as canonical" verb column as a Cobra `Aliases` entry on its canonical command, and the other noun form on each parent command (see the `item` example). Cobra lists aliases in `--help`; the skill lists canonicals only.

### Input Methods

Applies when: the command accepts content (text, a file, or piped data).

Content arrives only through an explicit channel:

- Positional arguments for short values
- `--file <file>` for file input
- `--file -` for stdin

`readInput` reads stdin only for `--file -` (cli/design Rule 1), and reads it from the `system`:

```go
func (a *app) readInput(cmdPath string, args []string, file string) ([]byte, error) {
	switch {
	case file == "-":
		return io.ReadAll(a.sys.stdin)
	case file != "":
		return os.ReadFile(file)
	case len(args) > 0:
		return []byte(strings.Join(args, " ")), nil
	default:
		return nil, fault.CodeInputRequired.New("content required", cmdPath+" <text> | --file <file> | --file -")
	}
}
```

When `a.modes.Interactive()` holds, a command may prompt for the content instead of failing (cli/design Rule 1).

### Mutation Safety

Applies when: the command creates, updates, or deletes state.

Mutations follow cli/design Rule 8. A create returns the item's record, so an agent reads an existing match exactly as it reads a fresh create, plus `existing: true`:

```go
// itemCreateFields are the item fields plus create's response flags (Rule 8).
var itemCreateFields = append(slices.Clone(itemFields), "existing", "dry_run")

func createValues(existing, dryRun bool) func(*api.Item) map[string]any {
	return func(it *api.Item) map[string]any {
		v := itemValues(it)
		v["existing"], v["dry_run"] = existing, dryRun
		return v
	}
}

func (a *app) runItemCreate(ctx context.Context, req api.CreateRequest, sel output.Selection) error {
	c, err := a.client()
	if err != nil {
		return err
	}
	existing, err := c.GetItemByKey(ctx, req.Key)
	switch {
	case err == nil && matchesRequest(existing, req):
		return a.out.Data(output.NewRecord(sel, existing, createValues(true, false)))
	case err == nil:
		return fault.CodeConflict.New(
			fmt.Sprintf("item %s exists with different fields", req.Key),
			fmt.Sprintf("<cli> item update %s ...", req.Key))
	case fault.Payload(err).Code != fault.CodeNotFound.String():
		return err
	}
	created, err := c.CreateItem(ctx, req)
	if err != nil {
		return err
	}
	return a.out.Data(output.NewRecord(sel, created, createValues(false, false)))
}
```

`matchesRequest` skips request fields left nil, so only the fields the caller supplied are compared. `sel` comes from `output.SelectFields(fields, itemCreateFields)` in the command's `RunE` (see "Field Selection"). An error is classified by its payload code, so a `NOT_FOUND` from any coded source reads the same.

`existing` and `dry_run` are in the create command's field set because `output.Record` writes only selected fields, so every create response carries both. x ticket x-fvcq adds response flags outside the selection; when x ships it, drop them from `itemCreateFields`.

A multi-item delete continues past a failed item and reports every item's result (see "Per-Item Results"). A delete of a deleted resource is a success with an `ALREADY_DELETED` warning; `--yes` reaches `--force` through the flag aliases (see "Aliases" under Global Flags).

### Dry Run

Applies when: the command makes a consequential mutation.

`--dry-run` follows cli/design Rule 8. The response has the applied change's shape plus `dry_run: true`, and the branch returns before any call that changes state:

```go
cmd.Flags().BoolVar(&dryRun, "dry-run", false, "Validate and describe the change without applying it")
```

```go
if dryRun {
	return a.out.Data(output.NewRecord(sel, req.Preview(), createValues(false, true)))
}
```

`req.Preview` returns the item the request would create, so the dry run maps through the same fields as the applied change.

## Global Flags

### Standard Set

Persistent root flags: `--json`, `--verbose`, `--debug`, `--quiet`, `--no-input`, `--color`.

Register every other Rule 9 flag on the commands whose capability needs it; `--timeout` uses `duration.Value` (see "Duration Flags").

`--json`, `--no-input`, `--color`, and `--quiet` belong on every CLI; `--verbose` and `--debug` when the CLI has detail or diagnostics to add.

Optional persistent flags. Add one only when the CLI has the capability:

| Flag | When |
| --- | --- |
| `--profile <name>` | The CLI supports profiles (see "Profiles") |
| `--config <path>` | The CLI reads a config file (see "User Config") |

### Aliases

Non-canonical flag names MAY alias their canonical for muscle memory or backward compatibility, when both perform the same operation. pflag's only mechanism is name normalisation, applied to every command from root in `newRoot`:

```go
var flagAliases = map[string]string{
	"yes":             "force",
	"non-interactive": "no-input",
	"plan":            "dry-run",
	"simulate":        "dry-run",
	"max-results":     "limit",
	"out":             "output",
	"block":           "wait",
}

root.SetGlobalNormalizationFunc(func(f *pflag.FlagSet, name string) pflag.NormalizedName {
	if canonical, ok := flagAliases[name]; ok {
		name = canonical
	}
	return pflag.NormalizedName(name)
})
```

Normalised names never appear in `--help`, so name each alias in its canonical flag's usage text (`"Bypass confirmation (alias: --yes)"`). The skill lists canonicals only.

Not every Never-column name can alias. `--page` takes a page number, not a cursor, so it cannot alias `--next`. `--no-color` takes no value, so it cannot alias `--color=never`; the enum flag replaces it.

### Duration Flags

Every user-facing duration (`--timeout`, `--older-than`, `--since` and `--until` in relative form) uses the duration grammar of cli/design "Duration values" through `duration.Value`:

```go
timeout := duration.Value(10 * time.Minute)
cmd.Flags().Var(&timeout, "timeout", "Maximum wait, e.g. 30s, 1h30m; exit 75 on expiry")
```

Read the bound variable as `time.Duration(timeout)`. Never register a duration with `DurationVar`, whose `time.ParseDuration` accepts `1.5h` and `30m1h` and rejects `7d`, and never read one with `GetDuration`, which `duration.Value` deliberately fails. A bad value fails inside pflag, so it reaches the error boundary as `INVALID_ARGUMENT` (exit 2). Parse a duration from any other source with `duration.Parse` and render one with `duration.Format`.

## Output Design

### Modes

Text by default; the JSON envelope under `--json` (cli/design Rules 2 and 3). The run's `output.Output` decides which from its modes, so commands never branch on `--json` to write.

### Output

Every byte of a reply goes through `a.out`:

| Call | Writes |
| --- | --- |
| `a.out.Data(v, warnings...)` | A success: `v` rendered on stdout, each warning on stderr; under `--json` one envelope with `data` and `warnings` |
| return an error | A failure, written once by the error boundary through `a.out.Err` (see "Error Boundary") |
| `a.out.Warning(w)` | A warning that belongs to no result, on stderr unless `--quiet` |
| `a.out.Notice(msg)`, `a.out.Hint(msg)` | One line for the human at a terminal; dropped under `--json` or `--quiet` |
| `a.out.Progress()` | A progress line on stderr, silent unless animated (see "Progress") |

A warning an agent can act on (a deprecated flag, an item that needed no action) rides with its result: pass it to `Data`, or carry it on a failure with `fault.WithResult`, so it reaches the envelope. `Notice` and `Hint` carry nothing an agent needs, because `--json` drops them. Canonical warning codes are `fault.WarningAlreadyDeleted`, `fault.WarningFlagDeprecated`, and `fault.WarningDeprecatedField`; a domain warning code is a constant in `internal/codes`. `ErrorPayload.Warning` reports an error as a warning when the condition does not fail the run: `fault.Payload(err).Warning()`.

`Data` returns rendering and write failures, so a lost result never exits 0; a command ends with `return a.out.Data(...)`.

Code that runs below `internal/cli` and must report a warning takes a `warn func(fault.WarningPayload)`, and the CLI passes `a.out.Warning`, so `--quiet` and test capture hold everywhere.

### JSON Output

`--json` output is the envelope of cli/design Rule 3, written by `output.Output`. The CLI declares no envelope type of its own. Field deprecations ride in `warnings` as `fault.WarningDeprecatedField` (Rule 12).

### Text Output

`Data` renders an `output.Page`, an `output.TextRenderer`, a `[]string` (one value per line), or nil (no output). Anything else is a programming error that `Data` returns.

Most results are a list or a single resource, and x covers both: `output.Table` and `output.Record`, built with `output.NewTable` and `output.NewRecord` from a `Selection` (see "Field Selection"). Text output is an aligned table under capitalised headers, or aligned `label: value` lines for a record. When the caller named the fields it is headerless TSV. JSON output keeps only the selected keys. Values render on one line with control characters escaped, and an empty value renders empty. Width is a rune count, so multi-line prose or wide characters belong in a `TextRenderer` of the CLI's own.

Each resource defines its field names once, with a mapper from the API type to those names. List, get, create, and dry-run responses all share them:

```go
var itemFields = []string{"key", "summary", "status", "assignee", "priority", "created", "updated"}

func itemValues(it *api.Item) map[string]any {
	return map[string]any{
		"key":      it.Key,
		"summary":  it.Summary,
		"status":   it.Status,
		"assignee": it.Assignee,
		"priority": it.Priority,
		"created":  timeValue(it.Created),
		"updated":  timeValue(it.Updated),
	}
}

// A zero time is unset, so it renders empty rather than as year 1.
func timeValue(t time.Time) any {
	if t.IsZero() {
		return nil
	}
	return t.Format(time.RFC3339)
}
```

Mappers return plain values. A nil pointer would print as `<nil>`, so a mapper resolves it to the zero value or omits the key.

A result that is neither a list nor a resource, such as a report, is a small type with JSON tags and its own `RenderText`, as `helpResult` is (see "Root Command").

### Field Selection

Applies when: the command returns data records.

`--fields` follows cli/design Rule 6. Each command exposes a known field set, and `output.SelectFields` validates the request against it, returning `INVALID_FIELDS` with the set as valid values:

```go
func (a *app) newItemListCmd() *cobra.Command {
	var (
		limit  int
		status string
		fields []string
		next   string
	)
	cmd := &cobra.Command{
		Use:     "list <project>",
		Aliases: []string{"ls"},
		Short:   "List items",
		Args:    usageArgs(cobra.ExactArgs(1)),
		RunE: func(cmd *cobra.Command, args []string) error {
			sel, err := output.SelectFields(fields, itemFields)
			if err != nil {
				return err
			}
			c, err := a.client()
			if err != nil {
				return err
			}
			res, err := c.ListItems(cmd.Context(), args[0], status, limit, next)
			if err != nil {
				return err
			}
			return a.out.Data(output.Page{
				Table: output.NewTable(sel, res.Items, itemValues),
				Start: res.Start,
				Total: res.Total,
				Next:  res.Next,
			})
		},
	}
	cmd.Flags().IntVarP(&limit, "limit", "l", 25, "Maximum results")
	cmd.Flags().StringVar(&status, "status", "", "Filter by status")
	cmd.Flags().StringSliceVar(&fields, "fields", nil, "Fields to return: "+strings.Join(itemFields, ","))
	cmd.Flags().StringVar(&next, "next", "", "Cursor from the previous page")
	return cmd
}
```

Validate the selection before any call that does work, so a bad `--fields` fails fast. The per-resource pieces are the `<resource>Fields` slice and its `<resource>Values` mapper (see "Text Output"). The `--fields` help names the accepted fields so agents discover the set without trial and error.

### Pagination Indicators

Applies when: the command lists results that can exceed one page.

List output follows cli/design Rule 6: the range, the total when cheap, and the cursor to advance.

```none
Showing 1-25 of 3352 results  (--next eyJvZmZzZXQiOjI1fQ)
Showing 1-12 of 12 results
```

A list result that can span pages is an `output.Page` (see "Field Selection"). `Start` is the 1-based position of the first row and is required when there are rows. `Total` is 0 when counting is too expensive, which drops it from the indicator. `Next` is the cursor, empty on the last page. `Data` writes the table, then the indicator, which goes to stderr when the fields were named so the TSV stays pure. Under `--json` the cursor rides at the envelope root as `next`.

### Progress

Applies when: the CLI runs operations long enough to need progress feedback.

```go
p := a.out.Progress()
defer p.Done()
for i, it := range items {
	p.Update(fmt.Sprintf("syncing %d/%d", i+1, len(items)))
	sync(it)
}
```

The indicator rewrites one stderr line, and is silent unless the modes are animated, which honours `--quiet`, `--color`, and `TERM=dumb` as well as the terminal check.

### Styles

`Output` styles its own diagnostics. A CLI that colours anything else builds its `fatih/color` styles per invocation, stamps stderr styles with `a.modes.StampStyles(styles...)`, and writes ANSI to stdout only when `a.modes.StdoutDecorated()` holds. Never set fatih/color's package-wide switch: it is process state that tests running many invocations would share.

## Agent Skill

Applies when: the CLI ships an agent skill. cli/design Rule 10 poses the question and sets the requirements.

The skill commands are thin calls into `github.com/p3bot/x/skill`, with agents from `skill/catalog`: `skill.New(cliName, skillText)` on the embedded SKILL.md, then `Install`, `List`, and `Uninstall` with `catalog.ProcessEnv()`. Their errors carry canonical codes and fixes, so the commands return them unchanged.

The Go implementation of the skill commands and the embedded contract is a separate guide: `start get contexts:golang/design/cli-skill`.

## Exit Codes

### Standard Codes

The taxonomy is cli/design Rule 4, and x defines it: `fault.ExitSuccess`, `fault.ExitFailure`, `fault.ExitUsage`, `fault.ExitNotFound`, `fault.ExitPermission`, `fault.ExitConflict`, `fault.ExitTransient`, and `fault.ExitConfig`. A CLI declares no exit code constants of its own. Document the codes a CLI uses in the skill's contract.

Signal exits sit outside this set (see "Signal Handling").

### Exit Decision

`fault.ExitCode(err)` in `main` is the only exit decision. An exit code pinned earlier stands: 128+signum from `interrupt.Run`, or the code `Output.Err` fixed when it printed the error. Otherwise the code comes from the error's payload: the table's code for a canonical error code, the declared exit code for a domain code, else 1. A code outside the taxonomy reads as 1.

Cobra's own parse errors are untyped. `usageArgs` and the flag error function mark them as usage errors before they leave cobra, so an unknown command or flag exits 2 with `INVALID_ARGUMENT` (see "Error Boundary").

## Error Handling

### Error Codes

Every error code follows cli/design Rule 5: UPPER_SNAKE_CASE, domain-bare, and a canonical code where one fits.

Canonical codes are the `fault.Code*` variables, each bound to its exit code: `fault.CodeNotFound.New(message, fix)`. A domain code is declared once, with `fault.MustDomain`, by the package that raises it. A CLI's own domain codes live in `internal/codes`, so `cli`, `api`, and `config` share them without an import cycle:

```go
// Package codes declares <cli>'s domain error and warning codes.
package codes

import "github.com/p3bot/x/clikit/fault"

var declared []fault.Code

func declare(name string, exit int) fault.Code {
	c := fault.MustDomain(name, exit)
	declared = append(declared, c)
	return c
}

// Domain error codes.
var (
	SpaceRequired     = declare("SPACE_REQUIRED", fault.ExitUsage)
	InvalidVisibility = declare("INVALID_VISIBILITY", fault.ExitUsage)
	ItemLocked        = declare("ITEM_LOCKED", fault.ExitConflict)
)

// Domain warning codes. A warning never changes the exit code of its run.
const (
	ConfigUnreadable  = "CONFIG_UNREADABLE"
	LedgerLineInvalid = "LEDGER_LINE_INVALID"
)
```

`fault.MustDomain` panics on a name that is not UPPER_SNAKE_CASE, a canonical name, or an exit code outside the taxonomy. Calling it in package-level declarations makes that fail every run and test at start. It does not detect a name declared twice, so `declared` feeds a package test:

```go
func TestDeclaredOnce(t *testing.T) {
	seen := make(map[string]bool)
	for _, c := range declared {
		if seen[c.String()] {
			t.Errorf("%s declared twice", c)
		}
		seen[c.String()] = true
	}
}
```

A `fault.Error` is built only by `New` on a `fault.Code`, so a misspelled or undeclared code does not compile. A CLI returns a shared module's coded errors, such as `x/skill`'s, unchanged and never declares their codes again.

An error type of the CLI's own becomes a payload by implementing `Code() string`, and any of `Fix() string`, `ValidValues() []string`, `RetryAfter() string`, `ExitCode() int`, and `Details() [][2]string`, as `APIError` does (see "APIError"). Use one only when the code is not fixed at the call site; otherwise build a `fault.Error`.

### Wrapping

Always wrap errors with context using `%w` for internal Go error chains:

```go
if err := client.GetPage(ctx, pageID); err != nil {
	return fmt.Errorf("getting page %s: %w", pageID, err)
}
```

The payload's message is the whole chain's text, so `%w` context (`getting page 123: ...`) survives into it. The code, fix, valid values, retry hint, details, and domain exit code all come from the first coded error in the chain, so wrapping never loses them.

### Error Boundary

Commands `return err` freely and never print an error. `execute` is the boundary: every failure is printed there, once, through `Output.Err`:

```go
package cli

import (
	"context"
	"errors"
	"strconv"
	"strings"

	"github.com/p3bot/x/clikit/fault"
	"github.com/p3bot/x/clikit/interrupt"
	"github.com/spf13/cobra"
)

func (a *app) execute(ctx context.Context, root *cobra.Command, args []string) error {
	root.SetArgs(args)
	root.SetOut(a.sys.stdout)
	root.SetErr(a.sys.stderr)
	cmd, err := root.ExecuteContextC(ctx)
	if err == nil && versionRequested(cmd) {
		err = a.output().Data(versionResult{Version: cmd.Version})
	}
	if err == nil {
		return nil
	}
	var coded fault.Coder
	if u, ok := errors.AsType[*usageError](err); ok {
		// Parsing stopped early, so the raw arguments decide the modes, and a usage error outranks a mode error.
		_ = a.configure(a.rawFlags(args))
		err = fault.CodeInvalidArgument.New(u.Error(), u.cmd+" --help").WithCause(u)
	} else if !errors.As(err, &coded) {
		err = fault.CodeUnknown.New(err.Error(), "rerun with --debug for details").WithCause(err)
	}
	return a.output().Err(interrupt.Outcome(ctx, err))
}

// versionRequested reports whether Cobra handled --version for cmd; help outranks it, as in Cobra.
func versionRequested(cmd *cobra.Command) bool {
	if cmd == nil || cmd.Flags().Lookup("version") == nil {
		return false
	}
	help, _ := cmd.Flags().GetBool("help")
	v, _ := cmd.Flags().GetBool("version")
	return v && !help
}

// usageError is a parser-level failure: unknown command or flag, bad flag value, wrong argument count.
type usageError struct {
	cmd string
	err error
}

func (e *usageError) Error() string { return e.err.Error() }
func (e *usageError) Unwrap() error { return e.err }

// usageArgs marks a positional-argument validator's failure as a usage error.
func usageArgs(v cobra.PositionalArgs) cobra.PositionalArgs {
	return func(cmd *cobra.Command, args []string) error {
		if err := v(cmd, args); err != nil {
			return &usageError{cmd: cmd.CommandPath(), err: err}
		}
		return nil
	}
}

// rawFlags is the parsed flags with --json, --quiet, and --debug read from the raw arguments.
func (a *app) rawFlags(args []string) globalFlags {
	f := a.flags
	f.json = flagRequested(args, "json")
	f.quiet = flagRequested(args, "quiet")
	f.debug = flagRequested(args, "debug")
	return f
}

// flagRequested reports whether the boolean flag --name is set in raw arguments; the last occurrence wins, as in pflag.
func flagRequested(args []string, name string) bool {
	found := false
	for _, arg := range args {
		if arg == "--" {
			break
		}
		switch {
		case arg == "--"+name:
			found = true
		case strings.HasPrefix(arg, "--"+name+"="):
			v, err := strconv.ParseBool(strings.TrimPrefix(arg, "--"+name+"="))
			found = err == nil && v
		}
	}
	return found
}
```

The boundary does three things:

- A usage error becomes `INVALID_ARGUMENT` with a `--help` fix. It can fire before `--json` is parsed, because pflag stops at the first bad flag and `Args` validation runs before `PersistentPreRunE`, so the modes are detected again from the raw arguments
- A coded error keeps its own code, fix, details, and exit code. An unclassified error is wrapped in `UNKNOWN`, exit 1. A recurring `UNKNOWN` is a sign that the error's source should return a coded error
- `interrupt.Outcome` turns an error that only reports a signal's cancellation into the `INTERRUPTED` error, so an interrupted run never reports an `UNKNOWN` cancellation (see "Signal Handling")

`Output.Err` writes the payload once, as the error block on stderr or the error envelope on stdout, and returns the error marked printed with its exit code pinned. In text mode the block is `Error: <message>`, then `Code`, `Accepted`, `Retry after`, one line per detail, and `Fix` last.

A new error type that crosses package boundaries implements the coded-error methods itself. The boundary never grows a case per type.

### Details

The facts an agent needs to act on an error, beyond its message, are its details (cli/design Rule 5): ordered snake_case keys with one-line values, formatted as the CLI formats the same values elsewhere.

```go
return codes.ItemLocked.New(
	"item "+key+" is locked by another session",
	"wait until "+expires+", or <cli> item unlock "+key+" --force",
).WithDetails(
	[2]string{"holder", lock.Holder},
	[2]string{"expires", expires},
)
```

`expires` is the lock's expiry in RFC 3339. Text output renders each pair as a labelled line before `Fix` (`Holder:`, `Expires:`), and JSON as an object under `details`. A pair with an invalid key, an empty value, a repeated key, or a key whose label is a built-in line (`code`, `accepted`, `retry_after`, `fix`) is dropped wherever details are read, so a test asserts a producer's pairs through `fault.Payload(err).Details`. An error type of the CLI's own provides details with a `Details() [][2]string` method.

### Ambiguous Input

Applies when: a command resolves a name, prefix, or fragment to one item.

An input that matches more than one item fails with `fault.Ambiguous` and never guesses (cli/design Rule 5):

```go
// resolveItem returns the one item whose key is or starts with prefix.
func resolveItem(ctx context.Context, c *api.Client, prefix string) (*api.Item, error) {
	items, err := c.FindItems(ctx, prefix)
	if err != nil {
		return nil, err
	}
	if i := slices.IndexFunc(items, func(it *api.Item) bool { return it.Key == prefix }); i >= 0 {
		return items[i], nil
	}
	switch len(items) {
	case 0:
		return nil, fault.CodeNotFound.New("no item matches "+strconv.Quote(prefix), "<cli> item list")
	case 1:
		return items[0], nil
	}
	keys := make([]string, len(items))
	for i, it := range items {
		keys[i] = it.Key
	}
	return nil, fault.Ambiguous("item", prefix, keys,
		"<cli> item get <one of the accepted values>",
		"<cli> item get <a longer prefix or the full key>")
}
```

Pass candidates best first, each in a form the command accepts that resolves to exactly that item. `fault.Ambiguous` lists up to `fault.MaxCandidates` as valid values with the first fix. More are reported only as a `matches` detail with the second fix, because valid values are always the complete set. Either way the code is `AMBIGUOUS`, exit 2.

### Per-Item Results

Applies when: a command acts on several items.

The command continues past a failed item and reports every item's result (cli/design Rule 3). `fault.Rollup` decides the one error from the failures, and `fault.WithResult` carries the results and warnings on it, so `Output.Err` writes one reply: under `--json` an envelope with `status`, `error`, `data`, and `warnings`; in text mode the results on stdout, then the warnings and the error on stderr.

```go
// itemResult is one item's outcome in a multi-item command.
type itemResult struct {
	Key     string              `json:"key"`
	Deleted bool                `json:"deleted"`
	Error   *fault.ErrorPayload `json:"error,omitempty"`
}

type itemResults []itemResult

func (r itemResults) RenderText(w io.Writer) error {
	for _, it := range r {
		state := "deleted"
		switch {
		case it.Error != nil:
			state = "failed\t" + it.Error.Code
		case !it.Deleted:
			state = "absent"
		}
		if _, err := fmt.Fprintf(w, "%s\t%s\n", it.Key, state); err != nil {
			return err
		}
	}
	return nil
}

func (a *app) runItemDelete(ctx context.Context, c *api.Client, keys []string) error {
	results := make(itemResults, len(keys))
	var (
		warnings []fault.WarningPayload
		failures []fault.ItemFailure
	)
	for i, key := range keys {
		if err := ctx.Err(); err != nil {
			return fault.WithResult(err, results[:i], warnings...)
		}
		results[i].Key = key
		err := c.DeleteItem(ctx, key)
		switch {
		case err == nil:
			results[i].Deleted = true
		case fault.Payload(err).Code == fault.CodeNotFound.String():
			warnings = append(warnings, fault.WarningPayload{
				Code:    fault.WarningAlreadyDeleted,
				Message: "item " + key + " is already deleted",
			})
		default:
			results[i].Error = fault.Payload(err)
			failures = append(failures, fault.ItemFailure{Item: key, Err: err})
		}
	}
	rollup := fault.Rollup{
		Summary: "items not deleted",
		Retry: func(items []string) string {
			return "<cli> item delete " + strings.Join(items, " ")
		},
	}
	if err := rollup.Err(len(keys), failures); err != nil {
		return fault.WithResult(err, results, warnings...)
	}
	return a.out.Data(results, warnings...)
}
```

A failed item's result carries its own payload, which has the envelope `error` shape. `Rollup.Err` returns nil when no item failed. With one item requested, the error is that item's own. Otherwise it applies the first that fits:

- The code every failure shares, when all are transient (exit 75)
- `UPSTREAM_ERROR`, when all are transient
- The caller's `Rules`, in order
- `PARTIAL_FAILURE`, exit 1

Its message counts the failures and labels each item with its code. A transient result's fix is `Retry` over the failed items, with the longest `retry_after` among them.

A `fault.RollupRule` keeps a code every failure shares when one action fixes them all. An interrupted loop returns the results so far on the cancellation; `interrupt.Outcome` keeps them on the `INTERRUPTED` error.

### Actionable Messages

Rule 5 sets what every payload carries. The boundary and the API mapping supply generic fixes; a command that knows the specific next step returns its own coded error:

```go
// Good — a declared code with its fix and the accepted values
return codes.SpaceRequired.New("space key required",
	"<cli> page list --space <KEY>  (or set CONFLUENCE_SPACE_KEY)")

return codes.InvalidVisibility.New("--visibility must be one of: public, private, unlisted",
	"<cli> post create --visibility=public --content=...",
).WithValidValues("public", "private", "unlisted")

// Bad — no code, no fix, no machine-readable shape; the boundary reports UNKNOWN
return fmt.Errorf("missing space key")
```

### Rate Limiting

Applies when: the CLI calls a service that rate-limits.

`RATE_LIMITED` follows cli/design Rule 5. The upstream `Retry-After` header becomes the error's retry hint in the duration grammar. `APIError` carries it (see "APIError"); a rate limit detected another way sets it directly:

```go
return fault.CodeRateLimited.New("API rate limit exceeded", "wait and retry").WithRetryAfter("30s")
```

## Configuration

Configuration is layered. Environment variables, profiles, and the user and system config files each occupy a tier in a precedence chain. Resolve every setting through the same chain at startup.

### Precedence

The chain is cli/design's "Configuration precedence": flag, env, `--profile`, active profile, user config file (or `--config <path>`), system config file, built-in default. There is no project tier.

The config format is CUE, so the user file is `config.cue` in the config directory (see "User Directories") and the system file is the first `<cli>/config.cue` across `$XDG_CONFIG_DIRS` (see "System Config"). `--config <path>` loads its file with `loadCUEFile` (see "User Config").

### User Directories

The four tiers, their platform defaults, and the rules are cli/design's "User directories". `xdg.Dirs` resolves them from the `system`'s `xdg.Env`:

```go
func (a *app) dirs() (xdg.Dirs, error) {
	return xdg.New(cliName, a.sys.dirEnv)
}
```

`Config`, `Data`, `State`, and `Cache` return each tier's directory and create nothing. Call `xdg.Ensure(dir)` before writing into one: it creates the directory with mode 0700 and leaves an existing directory's mode alone.

### System Config

Applies when: the CLI reads a config file.

Administrators and container images set machine-wide defaults through `$XDG_CONFIG_DIRS`. The rules are cli/design "Configuration precedence", and `Dirs.SystemConfigFile` implements them:

```go
func systemConfigFile(dirs xdg.Dirs, warn func(fault.WarningPayload)) (string, error) {
	return dirs.SystemConfigFile("config.cue", func(err error) {
		warn(fault.WarningPayload{Code: codes.ConfigUnreadable, Message: "skipping unreadable config: " + err.Error()})
	})
}
```

It returns `""` when no directory holds the file. A candidate that exists but cannot be read is skipped and reported to the callback.

`$XDG_DATA_DIRS` (default `/usr/local/share:/usr/share`) applies only when the CLI reads data files installed alongside it. Single-binary CLIs embed such data with `go:embed` and do not consult it.

### Environment Variables

Env vars carry secrets and per-invocation overrides. They sit at tier 2 in the precedence chain. `Load` takes the lookup function from the `system`, so tests control every variable:

```go
// Config holds the settings read from environment variables.
type Config struct {
	BaseURL  string
	APIToken string
}

// Load reads Config through lookupEnv, reporting every missing variable at once.
func Load(lookupEnv func(string) (string, bool)) (Config, error) {
	first := func(names ...string) string {
		for _, n := range names {
			if v, _ := lookupEnv(n); v != "" {
				return v
			}
		}
		return ""
	}
	cfg := Config{
		BaseURL:  first("TOOL_BASE_URL", "ATLASSIAN_BASE_URL"),
		APIToken: first("TOOL_API_TOKEN", "ATLASSIAN_API_TOKEN"),
	}
	var missing []string
	if cfg.BaseURL == "" {
		missing = append(missing, "TOOL_BASE_URL")
	}
	if cfg.APIToken == "" {
		missing = append(missing, "TOOL_API_TOKEN")
	}
	if len(missing) > 0 {
		return Config{}, fault.CodeEnvRequired.New(
			"required environment variables not set: "+strings.Join(missing, ", "),
			"export "+strings.Join(missing, "=<value> ")+"=<value>")
	}
	return cfg, nil
}
```

The CLI calls it as `config.Load(a.sys.modeEnv.LookupEnv)`. The error is coded, so commands return it unchanged.

### Naming and Vendor Fallbacks

Names and vendor fallbacks follow cli/design "Environment variables". `Load` shows a fallback with `first`; error messages name only the canonical variable. Parse CLI-owned booleans with `mode.Env.Bool` (see "Runtime Modes").

### User Config

Applies when: the CLI reads a config file.

User config lives at `config.cue` in the config directory (see "User Directories") and holds non-secret defaults the user wants to apply across all invocations. The system config file (see "System Config") uses the same format.

CUE is the standard config format. Keep the schema and the data apart:

- The schema ships inside the binary as `internal/config/schema.cue`, embedded with `go:embed`. It holds constraints only: every field optional, no `*` defaults. A default in the schema would make every field look set, and the precedence chain could no longer tell which tier supplied a value
- The user's file holds plain values. Users cannot weaken validation by editing it, because the rules are not in it
- Built-in defaults (tier 7) are Go values, applied only to fields every other tier left unset

```cue
// internal/config/schema.cue
#Config: {
	default_project?: string & !=""
	default_board?:   int & >0
	output?: {
		color?: "auto" | "always" | "never"
		limit?: int & >0 & <=100
	}
}
```

```cue
// config.cue in the config directory
default_project: "GCP"
output: limit: 50
```

Compile the file, unify it with the embedded definition, require concrete values, and decode into a struct whose fields are pointers so an unset field stays `nil`:

```go
//go:embed schema.cue
var schemaSrc []byte

// FileConfig is a decoded config file; a nil field was not set in the file.
type FileConfig struct {
	DefaultProject *string       `json:"default_project"`
	DefaultBoard   *int          `json:"default_board"`
	Output         *OutputConfig `json:"output"`
}

// OutputConfig is the output block of FileConfig.
type OutputConfig struct {
	Color *string `json:"color"`
	Limit *int    `json:"limit"`
}

// loadCUEFile reports found=false for a missing or unreadable file at a default location.
func loadCUEFile(path, definition string, explicit bool, warn func(fault.WarningPayload), out any) (found bool, err error) {
	src, err := os.ReadFile(path)
	if err != nil {
		switch {
		case explicit:
			return false, invalidConfig(path, err)
		case errors.Is(err, fs.ErrNotExist):
			return false, nil
		case errors.Is(err, fs.ErrPermission):
			warn(fault.WarningPayload{Code: codes.ConfigUnreadable, Message: "skipping unreadable config: " + err.Error()})
			return false, nil
		default:
			return false, invalidConfig(path, err)
		}
	}
	ctx := cuecontext.New()
	schema := ctx.CompileBytes(schemaSrc).LookupPath(cue.ParsePath(definition))
	v := schema.Unify(ctx.CompileBytes(src, cue.Filename(path)))
	if err := v.Validate(cue.Concrete(true)); err != nil {
		return false, invalidConfig(path, err)
	}
	if err := v.Decode(out); err != nil {
		return false, invalidConfig(path, err)
	}
	return true, nil
}

func invalidConfig(path string, err error) error {
	return fault.CodeConfigInvalid.New("config "+path+": "+err.Error(), "correct or remove "+path).
		WithCause(err).
		WithDetails([2]string{"path", path})
}

func firstSet[T any](tiers ...*T) *T {
	for _, v := range tiers {
		if v != nil {
			return v
		}
	}
	return nil
}
```

Resolve each setting by passing the tiers in precedence order, with the built-in default last: `firstSet(flagLimit, envLimit, profileLimit, userLimit, systemLimit, &defaultLimit)`. Unification rejects values out of range (`limit: 500`), unknown fields (`colour:`), and incomplete values (`limit: int`). Each is `CONFIG_INVALID` (exit 78), which commands return unchanged. Use `cuecontext` rather than `cue/load` — `cue/load` resolves CUE packages and modules, which a single user file does not have.

### Profiles

Applies when: users routinely switch between identities or environments.

The surface and rules are cli/design Rule 13. Register `--profile` in `newRoot` with the profile feature, as a field of `globalFlags`:

```go
pf.StringVar(&a.flags.profile, "profile", "", "Use a saved profile for this invocation")
```

Storage: `profiles.cue` in the config directory, same CUE format and validation as `config.cue`. Resolve it with `Dirs.Config` and call `xdg.Ensure` before writing (see "User Directories"). A missing file means no profiles are saved.

```cue
// internal/config/schema.cue, alongside #Config
#Profiles: {
	active?: string
	profiles?: [string]: {
		flags: [string]: string
	}
}
```

```cue
// profiles.cue in the config directory, written by the CLI
active: "work"
profiles: {
	work: flags: "base-url":     "https://work.example.com"
	personal: flags: "base-url": "https://example.com"
}
```

```go
// Profile is a saved bundle of flag values.
type Profile struct {
	Flags map[string]string `json:"flags"`
}

// ProfileStore is the decoded profiles.cue, keyed by profile name.
type ProfileStore struct {
	Active   string             `json:"active,omitempty"`
	Profiles map[string]Profile `json:"profiles"`
}
```

Read with `loadCUEFile(path, "#Profiles", false, warn, &store)` exactly as `config.cue` is loaded; the map key is the profile name. Write by encoding the struct with `cuelang.org/go/encoding/gocode/gocodec`, serialising with `cuelang.org/go/cue/format`, and replacing the file with `atomicfile.Write(path, data, 0o600)`, so a reader never sees a partial file. The struct tags above are reused — gocodec honours `json` tags. The CLI is the only writer; re-parse the existing file before re-emitting if you want to preserve user comments.

`profile save` skips every flag `IsSecretFlag` reports (see "Secrets"). `profile use` records the active profile in the same file's `Active` field, so reading it needs no separate lookup.

### Secrets

Applies when: the CLI handles credentials.

The rules are cli/design "Secrets handling".

Mark secret-bearing flags with a small registry so `profile save` can skip them:

```go
// Lower-case to match Cobra's flag-name normalisation.
var secretFlags = map[string]struct{}{
	"token-file":         {},
	"client-secret-file": {},
	"private-key-file":   {},
}

// IsSecretFlag reports whether the named flag carries a path to a secret.
func IsSecretFlag(name string) bool {
	_, ok := secretFlags[name]
	return ok
}
```

List every `*-file` flag variant the CLI accepts.

Debug logging redacts by header, a separate list:

```go
var redactedHeaders = map[string]struct{}{
	"authorization": {},
	"x-api-key":     {},
	"x-auth-token":  {},
	"cookie":        {},
	"set-cookie":    {},
}

func logRequest(w io.Writer, req *http.Request) {
	fmt.Fprintf(w, "> %s %s\n", req.Method, req.URL.Path)
	for k, vs := range req.Header {
		if _, redact := redactedHeaders[strings.ToLower(k)]; redact {
			fmt.Fprintf(w, "> %s: [REDACTED]\n", k)
			continue
		}
		for _, v := range vs {
			fmt.Fprintf(w, "> %s: %s\n", k, v)
		}
	}
}
```

Add any custom header the CLI documents as carrying credentials to `redactedHeaders`.

### Validation

CUE validates config files (see "User Config"); `Load` reports every missing variable at once (see "Environment Variables"). Both return coded errors, so the boundary needs no case for them.

## Async Jobs

Applies when: the CLI submits work that completes after the command returns.

Submission, `--wait`, `--timeout`, the ledger, and the `jobs` commands follow cli/design Rule 11.

### Submission and Waiting

Register the flags on the submitting command:

```go
var wait bool
timeout := duration.Value(10 * time.Minute)
cmd.Flags().BoolVar(&wait, "wait", false, "Block until the job completes")
cmd.Flags().Var(&timeout, "timeout", "Maximum wait, e.g. 30s, 1h30m; exit 75 on expiry")
```

A wait that reaches the timeout returns `fault.CodeWaitTimeout.New(...)` with the job ID as a `job_id` detail, so the agent can resume polling.

### Jobs Ledger

The ledger record (cli/design Rule 11):

```go
// JobStatus is the lifecycle state of an async job.
type JobStatus string

// Job lifecycle states, in order.
const (
	JobSubmitted JobStatus = "submitted"
	JobRunning   JobStatus = "running"
	JobComplete  JobStatus = "complete"
	JobFailed    JobStatus = "failed"
	JobCancelled JobStatus = "cancelled"
)

// JobRecord is one line of the jobs ledger.
type JobRecord struct {
	JobID       string         `json:"job_id"`
	Kind        string         `json:"kind"`
	Status      JobStatus      `json:"status"`
	SubmittedAt time.Time      `json:"submitted_at"`
	StartedAt   *time.Time     `json:"started_at,omitempty"`
	CompletedAt *time.Time     `json:"completed_at,omitempty"`
	DurationS   int            `json:"duration_s,omitempty"`
	Result      map[string]any `json:"result,omitempty"`
	Error       *JobError      `json:"error,omitempty"`
}

// JobError is a job failure as stored in the ledger, where the exit code must survive a read.
// It is a coded error, so a stored failure reports with its original code, fix, and exit code.
type JobError struct {
	Name    string `json:"code"`
	Message string `json:"message"`
	Next    string `json:"fix"`
	Exit    int    `json:"exit_code"`
}

func newJobError(err error) *JobError {
	p := fault.Payload(err)
	return &JobError{Name: p.Code, Message: p.Message, Next: p.Fix, Exit: p.Exit()}
}

func (e *JobError) Error() string { return e.Message }
func (e *JobError) Code() string  { return e.Name }
func (e *JobError) Fix() string   { return e.Next }
func (e *JobError) ExitCode() int { return e.Exit }
```

`JobError`'s fields cannot share the names of the coded-error methods, so they are named for their JSON role. A command reporting a failed job returns the stored `*JobError`.

The ledger is JSON Lines, not CUE: it is runtime history in the state tier, not user-edited config.

### Concurrent Append

Every writer takes an exclusive lock on `jobs.lock` in the state directory with `filelock.Acquire`, then opens `jobs.jsonl` while holding it. The lock lives in its own file because `prune` and `repair` replace `jobs.jsonl`: a lock on the ledger itself would be held on the replaced file, and a waiting appender would write into it after the swap. The lock file is a lock only and is never read or written.

```go
func withLedgerLock(ctx context.Context, dirs xdg.Dirs, fn func(dir string) error) (err error) {
	dir, err := dirs.State()
	if err != nil {
		return err
	}
	if err := xdg.Ensure(dir); err != nil {
		return err
	}
	lock, err := filelock.Acquire(ctx, filepath.Join(dir, "jobs.lock"))
	if err != nil {
		return err
	}
	defer func() { err = errors.Join(err, lock.Release()) }()
	return fn(dir)
}

func appendJob(ctx context.Context, dirs xdg.Dirs, rec JobRecord) error {
	return withLedgerLock(ctx, dirs, func(dir string) error {
		f, err := os.OpenFile(filepath.Join(dir, "jobs.jsonl"), os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o600)
		if err != nil {
			return err
		}
		if err := json.NewEncoder(f).Encode(rec); err != nil {
			return errors.Join(err, f.Close())
		}
		return f.Close()
	})
}

// replaceLedger swaps jobs.jsonl for records; call it inside withLedgerLock.
func replaceLedger(dir string, records []JobRecord) error {
	var b bytes.Buffer
	enc := json.NewEncoder(&b)
	for _, r := range records {
		if err := enc.Encode(r); err != nil {
			return err
		}
	}
	return atomicfile.Write(filepath.Join(dir, "jobs.jsonl"), b.Bytes(), 0o600)
}
```

`prune` and `repair` read the ledger and call `replaceLedger` inside one `withLedgerLock`, so no append lands between the read and the swap. Readers take no lock: `atomicfile.Write` renames into place, so a reader sees the old file or the new one, and reader tolerance skips a last line that is still being appended.

### Reader Tolerance

Readers skip malformed lines, each with a warning naming the line (cli/design Rule 11). The warnings ride with the command's result, so they reach stderr in text mode and the envelope under `--json`:

```go
func readLedger(path string) ([]JobRecord, []fault.WarningPayload, error) {
	f, err := os.Open(path)
	if errors.Is(err, fs.ErrNotExist) {
		return nil, nil, nil
	}
	if err != nil {
		return nil, nil, err
	}
	defer f.Close()

	var (
		records  []JobRecord
		warnings []fault.WarningPayload
	)
	scanner := bufio.NewScanner(f)
	scanner.Buffer(make([]byte, 64<<10), 16<<20) // bufio's 64 KB default rejects long result lines
	for line := 1; scanner.Scan(); line++ {
		var rec JobRecord
		if err := json.Unmarshal(scanner.Bytes(), &rec); err != nil {
			warnings = append(warnings, fault.WarningPayload{
				Code:    codes.LedgerLineInvalid,
				Message: fmt.Sprintf("skipping malformed ledger line %d", line),
				Fix:     "<cli> jobs repair --force",
			})
			continue
		}
		records = append(records, rec)
	}
	return records, warnings, scanner.Err()
}

// currentJobs keeps the last valid record per job, in first-submitted order.
func currentJobs(records []JobRecord) []JobRecord {
	index := make(map[string]int, len(records))
	var out []JobRecord
	for _, r := range records {
		if i, ok := index[r.JobID]; ok {
			out[i] = r
			continue
		}
		index[r.JobID] = len(out)
		out = append(out, r)
	}
	return out
}
```

`jobs list` and `jobs get` read through `currentJobs`. `jobs prune` decides per job from its current record and removes all of that job's lines.

### Signal Handling During --wait

The poll loop selects on `ctx.Done()`. On cancellation it writes the job ID to stderr, as Rule 11 requires, and returns the cancellation error without touching the ledger:

```go
case <-ctx.Done():
	fmt.Fprintf(a.sys.stderr, "job %s continues: <cli> jobs get %s\n", job.JobID, job.JobID)
	return context.Cause(ctx)
```

The boundary's `interrupt.Outcome` reports it as `INTERRUPTED`, and `main` exits with the signal code (see "Signal Handling").

## API Client

Applies when: the CLI calls an HTTP API.

### Structure

```go
// Client is the HTTP client for the upstream API.
type Client struct {
	baseURL    string
	httpClient *http.Client
	auth       string
	debug      io.Writer
}

// NewClient returns a Client authenticated from cfg.
func NewClient(cfg config.Config) *Client {
	return &Client{
		baseURL: cfg.BaseURL,
		httpClient: &http.Client{
			Timeout: 30 * time.Second,
		},
		auth: cfg.APIToken,
	}
}
```

Commands get the client through the `app`, which loads its configuration and wires debug logging from the modes:

```go
func (a *app) client() (*api.Client, error) {
	cfg, err := config.Load(a.sys.modeEnv.LookupEnv)
	if err != nil {
		return nil, err
	}
	c := api.NewClient(cfg)
	if a.modes.Debug() {
		c.SetDebugOutput(a.sys.stderr)
	}
	return c, nil
}
```

### Standard Methods

Implement `Get`, `Post`, `Put`, `Delete` methods that handle:

- Authentication headers (Basic or Bearer)
- Content-Type setting
- Response body reading and closing (`defer resp.Body.Close()`)
- Status code validation (2xx range)
- A non-2xx response as an `*APIError`
- A transport failure as `UPSTREAM_ERROR`, unless the context was cancelled

```go
resp, err := c.httpClient.Do(req)
if err != nil {
	if ctx.Err() != nil {
		return nil, err
	}
	return nil, fault.CodeUpstreamError.New(err.Error(), "retry with backoff").WithCause(err)
}
```

A cancelled request stays a cancellation, so the boundary reports `INTERRUPTED` rather than a retryable failure.

### APIError

`APIError` is a coded error that implements cli/design Rule 5's upstream HTTP status mapping, so commands and the boundary return it unchanged:

```go
// APIError is a non-2xx response from the upstream API.
type APIError struct {
	StatusCode   int
	Status       string
	UpstreamCode string // the upstream's own code when UPPER_SNAKE_CASE, else ""
	Messages     []string
	Method       string
	Path         string
	Retry        string // retryAfter(resp.Header.Get("Retry-After"), time.Now())
}

func (e *APIError) Error() string {
	if len(e.Messages) > 0 {
		return fmt.Sprintf("%s %s: %s (%d)", e.Method, e.Path, strings.Join(e.Messages, "; "), e.StatusCode)
	}
	return fmt.Sprintf("%s %s: %s", e.Method, e.Path, e.Status)
}

// Code is the status's canonical code, or the upstream code where Rule 5 lets it replace that code.
func (e *APIError) Code() string {
	c, _ := e.class()
	if e.UpstreamCode != "" && replaceable(c) {
		return e.UpstreamCode
	}
	return c.String()
}

// ExitCode keeps an upstream code on the exit code of the canonical code it replaces.
func (e *APIError) ExitCode() int {
	c, _ := e.class()
	return c.Exit()
}

// Fix names the next action for the status.
func (e *APIError) Fix() string {
	_, fix := e.class()
	return fix
}

// RetryAfter is the upstream Retry-After in the duration grammar, or "".
func (e *APIError) RetryAfter() string { return e.Retry }

func (e *APIError) class() (fault.Code, string) {
	switch s := e.StatusCode; {
	case s == 400:
		return fault.CodeBadRequest, "correct the arguments named in the message"
	case s == 401:
		return fault.CodeAuthExpired, "<cli> auth refresh"
	case s == 403:
		return fault.CodePermissionDenied, "check the credential's permissions"
	case s == 404:
		return fault.CodeNotFound, "check the identifier"
	case s == 409:
		return fault.CodeConflict, "re-fetch the resource and retry deliberately"
	case s == 429:
		return fault.CodeRateLimited, "wait and retry"
	case s == 408, s == 425, s >= 500 && s <= 599:
		return fault.CodeUpstreamError, "retry with backoff"
	default:
		return fault.CodeUpstreamRejected, "do not retry; act on the message"
	}
}

func replaceable(c fault.Code) bool {
	return c == fault.CodeBadRequest || c == fault.CodeAuthExpired ||
		c == fault.CodeUpstreamError || c == fault.CodeUpstreamRejected
}
```

`class` is the one status mapping. An upstream code is a domain code that no `fault.MustDomain` can declare, because it arrives at runtime, so `ExitCode` gives it the exit code of the canonical code it replaces. `fault.Payload` reads a code that is not UPPER_SNAKE_CASE as `UNKNOWN`, so the client sets `UpstreamCode` only to a code in that form.

`retryAfter` converts the header as Rule 5 requires:

```go
// retryAfter converts a Retry-After header to the duration grammar, or "" when absent or malformed.
func retryAfter(header string, now time.Time) string {
	if secs, err := strconv.Atoi(header); err == nil && secs >= 0 {
		return duration.Format(time.Duration(secs) * time.Second)
	}
	if t, err := http.ParseTime(header); err == nil {
		return duration.Format(t.Sub(now))
	}
	return ""
}
```

### Pagination

Pagination follows cli/design Rules 3 and 6. Encoding the cursor as base64 JSON lets the CLI control its format whatever the upstream uses, and the query hash binds it to its query:

```go
type cursor struct {
	Offset    int    `json:"o,omitempty"`
	Token     string `json:"t,omitempty"`
	QueryHash string `json:"q,omitempty"`
}

func encodeCursor(c cursor) string {
	b, _ := json.Marshal(c)
	return base64.RawURLEncoding.EncodeToString(b)
}

func decodeCursor(s string) (cursor, error) {
	b, err := base64.RawURLEncoding.DecodeString(s)
	if err != nil {
		return cursor{}, err
	}
	var c cursor
	if err := json.Unmarshal(b, &c); err != nil {
		return cursor{}, err
	}
	return c, nil
}
```

When decoding fails, or the embedded query hash does not match the current invocation's filter/sort/fields, return:

```go
return fault.CodeCursorInvalid.New("pagination cursor is invalid or stale", "restart the traversal without --next")
```

### Debug Logging

HTTP logging belongs to `--debug`. `--verbose` only adds fields to the output and never logs (cli/design Rule 9).

```go
// SetDebugOutput enables request logging to w.
func (c *Client) SetDebugOutput(w io.Writer) {
	c.debug = w
}
```

`a.client` wires it when `a.modes.Debug()` holds (see "Structure"). Log through `logRequest` (see "Secrets"), adding status code and duration.

## Signal Handling

A signal-terminated run exits 128+signum (cli/design Rule 4). `interrupt.Run` in `main` cancels the context on the first SIGINT or SIGTERM and pins the exit code, whatever the run returns. The first signal also restores the default action, so a second signal ends the process even when work ignores cancellation.

Work usually returns the cancellation error it saw. The boundary passes every error through `interrupt.Outcome`, which reports it as the `INTERRUPTED` code that `clikit/interrupt` owns, showing any other failure, such as a failed cleanup, after it. A result carried by `fault.WithResult` survives.

Pass the context through to API calls and long-running operations, and check `ctx.Done()` in loops and pagination. Code that must tell an interrupt from another cancellation reads the cause: `errors.AsType[*interrupt.Error](context.Cause(ctx))`.

## Testing

### Design for Testability

Declare interfaces at the consumer so tests can substitute without mocking the full API surface:

```go
// PageGetter is the part of the API client this package uses.
type PageGetter interface {
	GetPage(ctx context.Context, pageID string) (*api.Page, error)
}
```

Everything a run reads from the process comes from its `system` (see "Process State"), and x's `mode.Env`, `xdg.Env`, and `catalog.Env` are hermetic when zero, so a test states exactly the environment it needs.

### HTTP Testing

Use `httptest.NewServer` to exercise real HTTP behaviour without mocks:

```go
func TestGetPage(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		fmt.Fprint(w, `{"id": "123", "title": "Test"}`)
	}))
	defer server.Close()

	client := api.NewClient(config.Config{BaseURL: server.URL})
	page, err := client.GetPage(t.Context(), "123")
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if page.Title != "Test" {
		t.Errorf("got title %q, want %q", page.Title, "Test")
	}
}
```

### Table-Driven Tests

Use table-driven tests for functions with multiple input/output scenarios:

```go
func TestValidateSpaceKey(t *testing.T) {
	tests := []struct {
		name    string
		input   string
		wantErr bool
	}{
		{"valid", "MYSPACE", false},
		{"with numbers", "SPACE123", false},
		{"empty", "", true},
		{"special chars", "MY SPACE!", true},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := validateSpaceKey(tt.input)
			if (err != nil) != tt.wantErr {
				t.Errorf("validateSpaceKey(%q) error = %v, wantErr %v", tt.input, err, tt.wantErr)
			}
		})
	}
}
```

Assert a coded error through its payload, never its text: `fault.Payload(err).Code`, `.Details`, and `fault.ExitCode(err)`.

### Test Utilities

- `t.TempDir()` for temporary file and directory tests
- `t.Context()` for a context cancelled when the test ends
- `testSystem` and `runCLI` (see "CLI Contract Tests") when testing commands; every run builds a fresh tree, so tests need no flag reset and may run in parallel
- `testdata/` directory for JSON fixtures and sample files

### CLI Contract Tests

These are the Go form of the vocabulary and envelope lints in cli/design, "Schema-first generation". They live in `internal/cli` and drive commands through `run` with a test `system`:

```go
// testSystem is a non-terminal run whose variables are env, with HOME as the home directory.
func testSystem(env map[string]string, stdout, stderr io.Writer) system {
	lookup := func(k string) (string, bool) {
		v, ok := env[k]
		return v, ok
	}
	return system{
		stdin:   strings.NewReader(""),
		stdout:  stdout,
		stderr:  stderr,
		modeEnv: mode.Env{LookupEnv: lookup},
		dirEnv: xdg.Env{
			Getenv:  func(k string) string { return env[k] },
			HomeDir: func() (string, error) { return env["HOME"], nil },
		},
		version: version.Info{Version: "v1.2.3"},
	}
}

func runCLI(t *testing.T, args ...string) (stdout string, exit int) {
	t.Helper()
	var out bytes.Buffer
	sys := testSystem(map[string]string{"HOME": t.TempDir()}, &out, io.Discard)
	err := run(t.Context(), args, sys)
	return out.String(), fault.ExitCode(err)
}

func walkCommands(fn func(c *cobra.Command)) {
	var walk func(c *cobra.Command)
	walk = func(c *cobra.Command) {
		fn(c)
		for _, sub := range c.Commands() {
			walk(sub)
		}
	}
	walk(newApp(testSystem(nil, io.Discard, io.Discard)).newRoot())
}

func commandPaths() [][]string {
	var paths [][]string
	walkCommands(func(c *cobra.Command) {
		if !c.Hidden && c.Name() != "help" {
			paths = append(paths, strings.Fields(c.CommandPath())[1:])
		}
	})
	return paths
}
```

Every command, at every flag position, answers a bad flag with the error envelope and exit 2. The test decodes the envelope into a struct of its own, because x keeps its envelope type unexported:

```go
func TestErrorEnvelope(t *testing.T) {
	for _, path := range commandPaths() {
		for _, args := range [][]string{
			append(slices.Clone(path), "--bogus", "--json"),
			append(slices.Clone(path), "--json", "--bogus"),
		} {
			out, exit := runCLI(t, args...)
			var env struct {
				Status string              `json:"status"`
				Error  *fault.ErrorPayload `json:"error"`
			}
			if err := json.Unmarshal([]byte(out), &env); err != nil {
				t.Errorf("%v: stdout is not an envelope: %q", args, out)
				continue
			}
			if env.Status != "error" || env.Error == nil ||
				env.Error.Code != fault.CodeInvalidArgument.String() || exit != fault.ExitUsage {
				t.Errorf("%v: got %+v exit %d, want an INVALID_ARGUMENT error exiting 2", args, env, exit)
			}
		}
	}
}
```

No command or flag takes a name from the "Never as canonical" columns of cli/design Rule 9. Aliases pass, because they are never registered as names. When a domain flag only shares a spelling (`--target` for a build target), drop that name from the set with a comment saying why:

```go
var (
	bannedCommands = wordSet("view info show describe ls all find add new make edit modify rm remove destroy exec do health state")
	bannedFlags    = wordSet("skip-confirmations no-confirm yes-to-all yes non-interactive plan preview simulate silent " +
		"max-results count max page offset cursor columns select where query from start-time after to end-time before " +
		"config-file conf trace diagnostics colour ansi recurse tree tail observe subscribe " +
		"out destination write-to save-to target config-name env-name block sync time-limit max-duration deadline")
)

func wordSet(words string) map[string]bool {
	set := make(map[string]bool)
	for _, w := range strings.Fields(words) {
		set[w] = true
	}
	return set
}

func TestCanonicalVocabulary(t *testing.T) {
	walkCommands(func(c *cobra.Command) {
		if bannedCommands[c.Name()] {
			t.Errorf("command %q is not canonical", c.CommandPath())
		}
		check := func(f *pflag.Flag) {
			if bannedFlags[f.Name] {
				t.Errorf("%s: flag --%s is not canonical", c.CommandPath(), f.Name)
			}
		}
		c.Flags().VisitAll(check)
		c.PersistentFlags().VisitAll(check)
	})
}
```

Success shapes are per-command tests against `httptest` fixtures (see "HTTP Testing"), asserting the `--json` output decodes with `status: "ok"`.

## Recommended Dependencies

These packages have been evaluated against alternatives.

### Every CLI

| Package | Purpose |
| --- | --- |
| `github.com/p3bot/x` | Errors, exit codes, output, modes, signals, durations, versions, directories, atomic writes, file locks, and agent skills |
| `github.com/spf13/cobra` | CLI framework: commands, flags, help, completion |

x brings `fatih/color` and `golang.org/x/term` with it; a CLI imports them only for needs x does not cover.

### When the Need Arises

| Package | Purpose | When |
| --- | --- | --- |
| `cuelang.org/go` | Config files: schema, validation, decoding | The CLI reads a config file |
| `github.com/fatih/color` | Terminal colour | The CLI colours output beyond x's diagnostics (see "Styles") |
| `go.uber.org/goleak` | Goroutine leak detection in tests | The CLI runs background goroutines that outlive a command step (daemon, watcher, worker pool) |
| `github.com/yuin/goldmark` | Markdown parsing and rendering, GFM | The CLI converts or validates markdown content |
| `github.com/JohannesKaufmann/html-to-markdown/v2` | HTML to Markdown conversion | The CLI ingests HTML from an upstream |
| `github.com/charmbracelet/glamour` | Terminal markdown rendering | Human display on a decorated terminal only; never default or piped output |
| `golang.org/x/oauth2` | OAuth2, including Google Application Default Credentials | The upstream authenticates with OAuth |
| `github.com/google/uuid` | UUID generation | The CLI mints identifiers |
| `github.com/chzyer/readline` | Interactive line input | An explicit REPL command |
| `github.com/coder/websocket` | WebSocket client | The upstream streams over WebSocket |
| `golang.org/x/mod` | Module and semantic version handling | The CLI compares versions |

### Dependency Philosophy

Keep dependencies minimal and purposeful. Every dependency is a maintenance burden. Before adding a package:

- Check if x or the standard library can do it
- Evaluate alternatives for size, maintenance, and API quality
- Prefer packages with no or few transitive dependencies

## Build and Distribution

### Building

```bash
go build -o <name> ./cmd/<name>/
```

### Version Injection

Set the version at build time:

```bash
go build -ldflags "-X <module>/internal/cli.Version=v1.0.0" -o <name> ./cmd/<name>/
```

`version.Resolve(Version)` reports the ldflags value when it is set. `go install <module>@v1.0.0` passes no ldflags, so it falls back to the module version Go embeds in the binary. Either path reports the contract version of cli/design Rule 12; only a local `go build` without ldflags, outside a tagged module, reports `dev`. `version.Info.Revision` and `Time` carry the VCS revision and commit time for diagnostic output.

### Linting

Include a `.golangci.yml` at the project root. golangci-lint v2 rejects a config without a version, so the minimal starting configuration is:

```yaml
version: "2"
```

errcheck already ignores `fmt.Fprint`, `fmt.Fprintf`, and `fmt.Fprintln` by default; do not add exclusions for them. Do not enable the `std-error-handling` exclusion preset — it hides unchecked `Close` and `os.Remove` errors, which must be handled deliberately.

Run before commits: `golangci-lint run`

### Distribution

Publish via Homebrew tap for easy installation:

```bash
brew tap <user>/tap
brew install <name>
```

Also support `go install`:

```bash
go install <module>@latest
```
