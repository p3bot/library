# Go CLI Agent Skill

The Go implementation of an agent skill for a CLI built to `golang/design/cli`. Load that guide and `cli/design` first with `start get contexts:golang/design/cli` and `start get contexts:cli/design`. The command surface, agent resolution, install and uninstall safety, and `SKILL.md` content rules are cli/design Rule 10.

Write `SKILL.md` with the skill writing guide (`start get contexts:skill/writing`). A section named here that is not in this guide is in `golang/design/cli`.

`github.com/p3bot/x/skill` implements Rule 10's agent resolution, install, list, and uninstall, with agents from `skill/catalog`. Names here are as x `v0.7.0` exports them. The CLI keeps only its embedded `SKILL.md`, four thin commands, and the drift tests. It never resolves roots, checks ownership, parses frontmatter, or maps `skill`'s errors itself.

## Package Layout

```none
internal/cli/
├── SKILL.md
├── skill.go
├── skill_install.go
├── skill_list.go
├── skill_uninstall.go
└── skill_test.go
```

- SKILL.md — the skill source, frontmatter included
- skill.go — the embed, the `skill.Skill`, and the `skill` parent command
- skill_install.go, skill_list.go, skill_uninstall.go — one file per subcommand (see "One File Per Command")
- skill_test.go — the drift tests

## Embedded Contract

```go
//go:embed SKILL.md
var skillText string

// agentSkill is the CLI's agent skill.
// A bad id or frontmatter name panics at package init, so every run and test fails.
var agentSkill = mustSkill(skill.New(cliName, skillText))

func mustSkill(s skill.Skill, err error) skill.Skill {
	if err != nil {
		panic(err)
	}
	return s
}
```

`skill.New` checks `cliName` against the Agent Skills name rules and the frontmatter `name` against `cliName`, and adds the final newline. Its failure is a programming error, never a user-facing code, so it panics as `fault.MustDomain` does.

## Agent Environment

The catalog's view of the process is a `catalog.Env`, captured at the edge like the rest of the `system`:

```go
type system struct {
	// ...
	agentEnv catalog.Env
}

func osSystem() system {
	return system{
		// ...
		agentEnv: catalog.ProcessEnv(),
	}
}
```

The zero `catalog.Env` finds no agents and no directories, so `testSystem` needs no change. A skill command test sets `agentEnv` with a temporary `Home`, a `WorkingDir`, and `BinPaths` for the agents it installs. A missing home directory under global roots, or working directory under `--local`, is `NO_SKILLS_ROOT` from `skill`.

## Commands

`skill.go` holds the parent. It prints the skill, and its hook refuses `--json` for itself and every subcommand. Root's hook runs first through `EnableTraverseRunHooks` (see "Runtime Modes"), so `a.modes` is set:

```go
func (a *app) newSkillCmd() *cobra.Command {
	cmd := &cobra.Command{
		Use:     "skill",
		Aliases: []string{"skills"},
		Short:   "Print the agent skill or manage installed copies",
		Args:    usageArgs(cobra.NoArgs),
		PersistentPreRunE: func(cmd *cobra.Command, args []string) error {
			if !a.modes.JSON() {
				return nil
			}
			return fault.CodeInvalidArgument.New("skill commands have no JSON mode", cmd.CommandPath()+" without --json")
		},
		RunE: func(cmd *cobra.Command, args []string) error {
			return a.out.Data(rawText(agentSkill.Text()))
		},
	}
	cmd.AddCommand(a.newSkillInstallCmd(), a.newSkillListCmd(), a.newSkillUninstallCmd())
	return cmd
}

// rawText is output written as it is.
type rawText string

func (t rawText) RenderText(w io.Writer) error {
	_, err := io.WriteString(w, string(t))
	return err
}

func location(local bool) skill.Location {
	if local {
		return skill.Local
	}
	return skill.Global
}
```

A bad flag fails before either hook, so it still reaches the error envelope.

Each subcommand declares its own `--local`. Agent arguments pass to `skill` as given: with none, the targets are the installed agents with a skills concept. `install` prints each written path:

```go
func (a *app) newSkillInstallCmd() *cobra.Command {
	var local bool
	cmd := &cobra.Command{
		Use:   "install [agents...]",
		Short: "Install the skill into agent skills directories",
		Args:  cobra.ArbitraryArgs,
		RunE: func(cmd *cobra.Command, args []string) error {
			written, err := agentSkill.Install(a.sys.agentEnv, location(local), args)
			if err != nil {
				if len(written) > 0 {
					err = fault.WithResult(err, written)
				}
				return err
			}
			return a.out.Data(written)
		},
	}
	cmd.Flags().BoolVar(&local, "local", false, "Use project-local skills roots")
	return cmd
}
```

`skill list` (`ls` alias, `usageArgs(cobra.NoArgs)`) calls `agentSkill.List(a.sys.agentEnv, location(local))`. It passes `a.out.Data` one `c.Path + "\t" + strings.Join(c.Agents, ",")` line per `skill.Copy`. With no copies it calls `a.out.Notice` naming the location and `<cli> skill install`, and `Data` prints nothing.

`skill uninstall [agents...]` calls `agentSkill.Uninstall(a.sys.agentEnv, location(local), args)`. It renders one line per `skill.Removal`: `string(r.Outcome) + "\t" + r.Dir`, then `"\t" + r.Reason` when the reason is set. An error that comes with removals is returned through `fault.WithResult`, as in `install`.

`Install` and `Uninstall` return what they did before an I/O error. `fault.WithResult` carries it on the error, so `Output.Err` prints the paths on stdout before the error (see "Per-Item Results"). Every error from `skill` is coded, so the commands return it unchanged.

## Drift Tests

These are the Go form of the skill drift check in cli/design. They walk the tree with `walkCommands` (see "CLI Contract Tests").

Every canonical command starts a line of the skill, and no alias does. Matching whole words at line start stops `<cli> item get-all` from counting as `<cli> item get`:

```go
func TestSkillMatchesCommandTree(t *testing.T) {
	listed := func(path string) bool {
		return regexp.MustCompile(`(?m)^` + regexp.QuoteMeta(path) + `(\s|$)`).MatchString(agentSkill.Text())
	}
	walkCommands(func(c *cobra.Command) {
		if !c.HasParent() || c.Hidden || c.Name() == "help" || c.Name() == "completion" {
			return
		}
		if !listed(c.CommandPath()) {
			t.Errorf("SKILL.md does not list %q", c.CommandPath())
		}
		for _, alias := range c.Aliases {
			if path := c.Parent().CommandPath() + " " + alias; listed(path) {
				t.Errorf("SKILL.md lists alias %q; use %q", path, c.CommandPath())
			}
		}
	})
}
```

Missing flags are fine, since `--help` covers them. A flag the skill names must exist and be canonical. `flagAliases` is the map from "Aliases" under Global Flags; a CLI with no flag aliases drops that branch:

```go
func TestSkillFlagsExist(t *testing.T) {
	// cobra adds help and version only when the command runs.
	known := map[string]bool{"help": true, "version": true}
	walkCommands(func(c *cobra.Command) {
		mark := func(f *pflag.Flag) { known[f.Name] = true }
		c.Flags().VisitAll(mark)
		c.PersistentFlags().VisitAll(mark)
	})
	for _, m := range regexp.MustCompile(`--([a-z][a-z0-9-]*)`).FindAllStringSubmatch(agentSkill.Text(), -1) {
		name := m[1]
		if canonical, ok := flagAliases[name]; ok {
			t.Errorf("SKILL.md uses alias --%s; use --%s", name, canonical)
		} else if !known[name] {
			t.Errorf("SKILL.md names --%s, which no command defines", name)
		}
	}
}
```
