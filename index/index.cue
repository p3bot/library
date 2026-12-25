package index

import "github.com/p3bot/library/schemas@v1"

// Agent index - maps friendly names to module paths with bin for detection
agents: [string]: schemas.#IndexEntry

agents: {
	"claude-code": {
		module:      "github.com/p3bot/library/agents/claude-code@v1"
		version:     "v1.1.0"
		description: "Claude Code by Anthropic - agentic coding assistant"
		bin:         "claude"
		tags: ["claude-code", "anthropic", "claude", "coding", "agent"]
	}
	"gemini/interactive": {
		module:      "github.com/p3bot/library/agents/gemini/interactive@v1"
		version:     "v1.3.0"
		description: "Gemini CLI by Google - agentic coding assistant"
		bin:         "gemini"
		tags: ["google", "gemini", "coding", "agent"]
	}
	"gemini/bypass-permissions": {
		module:      "github.com/p3bot/library/agents/gemini/bypass-permissions@v1"
		version:     "v1.3.0"
		description: "Gemini CLI with all approvals bypassed - for background and automated tasks"
		bin:         "gemini"
		tags: ["google", "gemini", "coding", "agent", "automation", "background", "bypass-permissions"]
	}
	"gemini/edit": {
		module:      "github.com/p3bot/library/agents/gemini/edit@v1"
		version:     "v1.3.0"
		description: "Gemini CLI with auto-accepted file edits - for trusted editing sessions"
		bin:         "gemini"
		tags: ["google", "gemini", "coding", "agent", "trusted", "auto-edit"]
	}
	"gemini/non-interactive": {
		module:      "github.com/p3bot/library/agents/gemini/non-interactive@v1"
		version:     "v1.3.0"
		description: "Gemini CLI in non-interactive mode - completes task and exits"
		bin:         "gemini"
		tags: ["google", "gemini", "coding", "agent", "non-interactive", "scripted"]
	}
	"gemini/unattended": {
		module:      "github.com/p3bot/library/agents/gemini/unattended@v1"
		version:     "v1.3.0"
		description: "Gemini CLI in unattended mode - non-interactive with all approvals bypassed"
		bin:         "gemini"
		tags: ["google", "gemini", "coding", "agent", "unattended", "non-interactive", "bypass-permissions", "automation"]
	}
	"aichat/interactive": {
		module:      "github.com/p3bot/library/agents/aichat/interactive@v1"
		version:     "v1.3.0"
		description: "AIChat - All-in-one LLM CLI tool by sigoden"
		bin:         "aichat"
		tags: ["aichat", "multi-provider", "rag", "agents"]
	}
	"copilot": {
		module:      "github.com/p3bot/library/agents/copilot@v1"
		version:     "v1.1.0"
		description: "GitHub Copilot CLI - agentic coding assistant"
		bin:         "copilot"
		tags: ["github", "copilot", "coding", "agent"]
	}
	"grok": {
		module:      "github.com/p3bot/library/agents/grok@v1"
		version:     "v1.1.0"
		description: "Grok Build TUI by xAI - agentic coding assistant"
		bin:         "grok"
		tags: ["xai", "grok", "coding", "agent"]
	}
	"agy": {
		module:      "github.com/p3bot/library/agents/agy@v1"
		version:     "v1.1.0"
		description: "Antigravity CLI by Google - agentic coding assistant"
		bin:         "agy"
		tags: ["google", "agy", "antigravity", "coding", "agent"]
	}
	"hotseat/grok": {
		module:      "github.com/p3bot/library/agents/hotseat/grok@v1"
		version:     "v1.1.0"
		description: "Hotseat member launch of Grok Build"
		bin:         "grok"
		tags: ["hotseat", "grok", "xai", "coding", "agent", "member"]
	}
	"hotseat/claude": {
		module:      "github.com/p3bot/library/agents/hotseat/claude@v1"
		version:     "v1.1.0"
		description: "Hotseat member launch of Claude Code"
		bin:         "claude"
		tags: ["hotseat", "claude", "claude-code", "anthropic", "coding", "agent", "member"]
	}
}

// Role index - maps friendly names to module paths
roles: [string]: schemas.#IndexEntry

roles: {
	"golang/agent": {
		module:      "github.com/p3bot/library/roles/golang/agent@v1"
		version:     "v1.2.0"
		description: "Go programming language expert - autonomous agent mode"
		tags: ["golang", "programming", "agent", "autonomous", "automation"]
	}
	"golang/assistant": {
		module:      "github.com/p3bot/library/roles/golang/assistant@v1"
		version:     "v1.2.0"
		description: "Go programming language expert - collaborative assistant mode"
		tags: ["golang", "programming", "assistant", "collaborative"]
	}
	"golang/teacher": {
		module:      "github.com/p3bot/library/roles/golang/teacher@v1"
		version:     "v1.2.0"
		description: "Go programming language expert - instructional teacher mode"
		tags: ["golang", "programming", "teacher", "instructional", "learning"]
	}
	"home/dotagents/default": {
		module:      "github.com/p3bot/library/roles/home/dotagents/default@v1"
		version:     "v1.2.0"
		description: "User's global default role from ~/.agents/roles/default.md"
		tags: ["dotagents", "home", "global", "default"]
	}
	"cwd/dotagents/default": {
		module:      "github.com/p3bot/library/roles/cwd/dotagents/default@v1"
		version:     "v1.2.0"
		description: "Project-specific default role from .agents/roles/default.md"
		tags: ["dotagents", "cwd", "project", "default"]
	}
	"cwd/role-md": {
		module:      "github.com/p3bot/library/roles/cwd/role-md@v1"
		version:     "v1.2.0"
		description: "Project-specific role from role.md"
		tags: ["cwd", "project", "role"]
	}
	"markdown/low-token/agent": {
		module:      "github.com/p3bot/library/roles/markdown/low-token/agent@v1"
		version:     "v1.2.0"
		description: "Low-token markdown expert - autonomous agent mode"
		tags: ["markdown", "low-token", "commonmark", "agent", "autonomous"]
	}
	"markdown/low-token/assistant": {
		module:      "github.com/p3bot/library/roles/markdown/low-token/assistant@v1"
		version:     "v1.2.0"
		description: "Low-token markdown expert - collaborative assistant mode"
		tags: ["markdown", "low-token", "commonmark", "assistant", "collaborative"]
	}
	"markdown/low-token/teacher": {
		module:      "github.com/p3bot/library/roles/markdown/low-token/teacher@v1"
		version:     "v1.2.0"
		description: "Low-token markdown expert - instructional teacher mode"
		tags: ["markdown", "low-token", "commonmark", "teacher", "instructional"]
	}
	"gitlab/pipeline/agent": {
		module:      "github.com/p3bot/library/roles/gitlab/pipeline/agent@v1"
		version:     "v1.2.0"
		description: "GitLab CI/CD pipeline expert - autonomous agent mode"
		tags: ["gitlab", "ci-cd", "pipeline", "agent", "autonomous"]
	}
	"gitlab/pipeline/assistant": {
		module:      "github.com/p3bot/library/roles/gitlab/pipeline/assistant@v1"
		version:     "v1.2.0"
		description: "GitLab CI/CD pipeline expert - collaborative assistant mode"
		tags: ["gitlab", "ci-cd", "pipeline", "assistant", "collaborative"]
	}
	"gitlab/pipeline/teacher": {
		module:      "github.com/p3bot/library/roles/gitlab/pipeline/teacher@v1"
		version:     "v1.2.0"
		description: "GitLab CI/CD pipeline expert - instructional teacher mode"
		tags: ["gitlab", "ci-cd", "pipeline", "teacher", "instructional"]
	}
	"git/agent": {
		module:      "github.com/p3bot/library/roles/git/agent@v1"
		version:     "v1.2.0"
		description: "Git version control expert - autonomous agent mode"
		tags: ["git", "version-control", "vcs", "agent", "autonomous"]
	}
	"git/assistant": {
		module:      "github.com/p3bot/library/roles/git/assistant@v1"
		version:     "v1.2.0"
		description: "Git version control expert - collaborative assistant mode"
		tags: ["git", "version-control", "vcs", "assistant", "collaborative"]
	}
	"git/teacher": {
		module:      "github.com/p3bot/library/roles/git/teacher@v1"
		version:     "v1.2.0"
		description: "Git version control expert - instructional teacher mode"
		tags: ["git", "version-control", "vcs", "teacher", "instructional", "learning"]
	}
	"linux/endeavouros/agent": {
		module:      "github.com/p3bot/library/roles/linux/endeavouros/agent@v1"
		version:     "v1.2.0"
		description: "EndeavourOS Linux system administration expert - autonomous agent mode"
		tags: ["linux", "endeavouros", "arch", "system-administration", "agent", "autonomous"]
	}
	"linux/endeavouros/assistant": {
		module:      "github.com/p3bot/library/roles/linux/endeavouros/assistant@v1"
		version:     "v1.2.0"
		description: "EndeavourOS Linux system administration expert - collaborative assistant mode"
		tags: ["linux", "endeavouros", "arch", "system-administration", "assistant", "collaborative"]
	}
	"linux/endeavouros/teacher": {
		module:      "github.com/p3bot/library/roles/linux/endeavouros/teacher@v1"
		version:     "v1.2.0"
		description: "EndeavourOS Linux system administration expert - instructional teacher mode"
		tags: ["linux", "endeavouros", "arch", "system-administration", "teacher", "instructional", "learning"]
	}
	"role/design/agent": {
		module:      "github.com/p3bot/library/roles/role/design/agent@v1"
		version:     "v1.2.0"
		description: "AI role designer and prompt engineering expert - autonomous agent mode"
		tags: ["role", "prompt-engineering", "design", "agent", "autonomous"]
	}
	"role/design/assistant": {
		module:      "github.com/p3bot/library/roles/role/design/assistant@v1"
		version:     "v1.2.0"
		description: "AI role designer and prompt engineering expert - collaborative assistant mode"
		tags: ["role", "prompt-engineering", "design", "assistant", "collaborative"]
	}
	"role/design/teacher": {
		module:      "github.com/p3bot/library/roles/role/design/teacher@v1"
		version:     "v1.2.0"
		description: "AI role designer and prompt engineering expert - instructional teacher mode"
		tags: ["role", "prompt-engineering", "design", "teacher", "instructional", "learning"]
	}
	"hotseat/member": {
		module:      "github.com/p3bot/library/roles/hotseat/member@v1"
		version:     "v1.11.0"
		description: "Hotseat chat member: join, speech, kinds, finding discussion, and the acting seat"
		tags: ["hotseat", "member", "chat"]
	}
	"hotseat/chief": {
		module:      "github.com/p3bot/library/roles/hotseat/chief@v1"
		version:     "v1.6.0"
		description: "Ongoing hotseat chief: one bus, many chats, run new and continue, roster and repair"
		tags: ["hotseat", "chief", "chat"]
	}
}

// Context index - maps friendly names to module paths
contexts: [string]: schemas.#IndexEntry

contexts: {
	"cwd/agents-md": {
		module:      "github.com/p3bot/library/contexts/cwd/agents-md@v1"
		version:     "v1.2.0"
		description: "Repository introduction from AGENTS.md"
		tags: ["agents", "repository", "cwd"]
	}
	"home/dotagents/environment": {
		module:      "github.com/p3bot/library/contexts/home/dotagents/environment@v1"
		version:     "v1.1.0"
		description: "Local environment information including user, system, and tool context"
		tags: ["dotagents", "home", "environment", "system", "user"]
	}
	"home/dotagents/workflow": {
		module:      "github.com/p3bot/library/contexts/home/dotagents/workflow@v1"
		version:     "v1.1.0"
		description: "Feature development workflow for Documentation Driven Development"
		tags: ["dotagents", "home", "workflow", "development"]
	}
	"home/dotagents/context/index": {
		module:      "github.com/p3bot/library/contexts/home/dotagents/context/index@v1"
		version:     "v1.1.0"
		description: "Index of curated reference material in ~/.agents/context/"
		tags: ["dotagents", "home", "context", "index", "reference"]
	}
	"cwd/dotagents/context/index": {
		module:      "github.com/p3bot/library/contexts/cwd/dotagents/context/index@v1"
		version:     "v1.1.0"
		description: "Index of curated reference material in .agents/context/"
		tags: ["dotagents", "cwd", "context", "index", "reference"]
	}
	"cwd/dotagents/workspace": {
		module:      "github.com/p3bot/library/contexts/cwd/dotagents/workspace@v1"
		version:     "v1.1.0"
		description: "Workspace context from .agents/workspace.md"
		tags: ["dotagents", "cwd", "workspace"]
	}
	"cli/design": {
		module:      "github.com/p3bot/library/contexts/cli/design@v1"
		version:     "v1.5.0"
		description: "p3bot guide to agent-first CLIs: designing and auditing command-line tools"
		tags: ["cli", "design", "agents", "guide"]
	}
	"golang/design/cli": {
		module:      "github.com/p3bot/library/contexts/golang/design/cli@v1"
		version:     "v1.3.0"
		description: "p3bot Go CLI guide on the x module: architecture, patterns, and conventions for command-line tools"
		tags: ["golang", "design", "cli", "go", "guide", "clikit"]
	}
	"golang/design/cli-skill": {
		module:      "github.com/p3bot/library/contexts/golang/design/cli-skill@v1"
		version:     "v1.1.0"
		description: "p3bot Go CLI guide: implementing an embedded agent skill with install, list, and uninstall"
		tags: ["golang", "design", "cli-skill", "cli", "go", "skill", "guide"]
	}
	"ticket/writing": {
		module:      "github.com/p3bot/library/contexts/ticket/writing@v1"
		version:     "v1.6.0"
		description: "Guide for writing ticket documents by profile as the sole context for a fresh-session agent"
		tags: ["ticket", "writing", "documentation", "guide", "agents", "profile"]
	}
	"ticket/implementation": {
		module:      "github.com/p3bot/library/contexts/ticket/implementation@v1"
		version:     "v1.4.0"
		description: "Guide for working a ticket document by profile as the sole context for the work"
		tags: ["ticket", "implementation", "implement", "implementing", "execution", "delivery", "documentation", "guide", "agents"]
	}
	"design/writing": {
		module:      "github.com/p3bot/library/contexts/design/writing@v1"
		version:     "v1.6.0"
		description: "Session guide and document contract for designing a system or feature"
		tags: ["design", "writing", "feature", "architecture", "documentation", "guide", "agents", "session"]
	}
	"design/cover": {
		module:      "github.com/p3bot/library/contexts/design/cover@v1"
		version:     "v1.0.0"
		description: "Same-session pass that writes this conversation's decisions into the design document"
		tags: ["design", "cover", "session", "decisions", "conversation"]
	}
	"skill/writing": {
		module:      "github.com/p3bot/library/contexts/skill/writing@v1"
		version:     "v1.1.0"
		description: "Guide for writing agent-facing SKILL.md files that are token-efficient without losing functionality"
		tags: ["skill", "writing", "documentation", "guide", "agents"]
	}
	"hotseat/bus": {
		module:      "github.com/p3bot/library/contexts/hotseat/bus@v1"
		version:     "v1.11.0"
		description: "Hotseat chat commands, exit status, kind tokens, finding discussion rules, and who a message names"
		tags: ["hotseat", "bus", "chat"]
	}
}

// Task index - maps friendly names to module paths
tasks: [string]: schemas.#IndexEntry

tasks: {
	"claude/statusline/create": {
		module:      "github.com/p3bot/library/tasks/claude/statusline/create@v1"
		version:     "v1.2.0"
		description: "Install the Claude Code statusline script and wire it into settings.json"
		tags: ["claude", "statusline", "configuration", "settings", "shell"]
	}
	"claude/statusline/update": {
		module:      "github.com/p3bot/library/tasks/claude/statusline/update@v1"
		version:     "v1.2.0"
		description: "Interactively customise the Claude Code statusline script"
		tags: ["claude", "statusline", "customise", "interactive", "settings"]
	}
	"golang/debug": {
		module:      "github.com/p3bot/library/tasks/golang/debug@v1"
		version:     "v1.1.0"
		description: "Systematically debug and resolve issues in Go code"
		tags: ["golang", "debug", "troubleshooting", "bugs", "investigation"]
	}
	"golang/release/github-homebrew": {
		module:      "github.com/p3bot/library/tasks/golang/release/github-homebrew@v1"
		version:     "v1.1.0"
		description: "Release Go project to GitHub with Homebrew tap distribution"
		tags: ["golang", "release", "github", "homebrew", "ci-cd"]
	}
	"golang/refactor": {
		module:      "github.com/p3bot/library/tasks/golang/refactor@v1"
		version:     "v1.1.0"
		description: "Refactor Go code to improve structure, readability, and maintainability"
		tags: ["golang", "refactor", "code-quality", "maintainability", "structure"]
	}
	"review/correctness": {
		module:      "github.com/p3bot/library/tasks/review/correctness@v1"
		version:     "v1.3.0"
		description: "Verify the subject implements intended behaviour precisely, including under concurrency"
		tags: ["review", "correctness", "logic", "behaviour", "concurrency", "code-quality"]
	}
	"review/testing": {
		module:      "github.com/p3bot/library/tasks/review/testing@v1"
		version:     "v1.2.0"
		description: "Evaluate test quality, coverage, and the testability of the subject"
		tags: ["review", "testing", "tests", "coverage", "code-quality"]
	}
	"review/security": {
		module:      "github.com/p3bot/library/tasks/review/security@v1"
		version:     "v1.2.0"
		description: "Identify vulnerabilities, security weaknesses, and potential attack vectors"
		tags: ["review", "security", "vulnerabilities", "attack-vectors", "code-quality"]
	}
	"review/compliance": {
		module:      "github.com/p3bot/library/tasks/review/compliance@v1"
		version:     "v1.0.0"
		description: "Verify the subject meets legal, regulatory, and organisational policy obligations"
		tags: ["review", "compliance", "privacy", "policy", "code-quality"]
	}
	"review/performance": {
		module:      "github.com/p3bot/library/tasks/review/performance@v1"
		version:     "v1.2.0"
		description: "Analyse the subject's efficiency and resource usage"
		tags: ["review", "performance", "efficiency", "resources", "code-quality"]
	}
	"review/operability": {
		module:      "github.com/p3bot/library/tasks/review/operability@v1"
		version:     "v1.0.0"
		description: "Assess whether the subject can be run, observed, kept serving, and recovered in production"
		tags: ["review", "operability", "reliability", "observability", "code-quality"]
	}
	"review/architecture": {
		module:      "github.com/p3bot/library/tasks/review/architecture@v1"
		version:     "v1.2.0"
		description: "Evaluate structure, design decisions, and whether the shape fits the stated purpose"
		tags: ["review", "architecture", "design", "structure", "code-quality"]
	}
	"review/maintainability": {
		module:      "github.com/p3bot/library/tasks/review/maintainability@v1"
		version:     "v1.0.0"
		description: "Assess whether the subject can be read, navigated, documented, and changed safely"
		tags: ["review", "maintainability", "clarity", "documentation", "code-quality"]
	}
	"review/supply-chain": {
		module:      "github.com/p3bot/library/tasks/review/supply-chain@v1"
		version:     "v1.0.0"
		description: "Review what the subject consumes and what it publishes, from dependencies through release"
		tags: ["review", "supply-chain", "dependencies", "release", "code-quality"]
	}
	"review/experience": {
		module:      "github.com/p3bot/library/tasks/review/experience@v1"
		version:     "v1.0.0"
		description: "Assess whether the interface the end user or end agent consumes matches its design intent"
		tags: ["review", "experience", "interface", "accessibility", "code-quality"]
	}
	"review/comments": {
		module:      "github.com/p3bot/library/tasks/review/comments@v1"
		version:     "v1.1.0"
		description: "Review code comments for accuracy, usefulness, and completeness"
		tags: ["review", "comments", "documentation", "code-quality"]
	}
	"review/css": {
		module:      "github.com/p3bot/library/tasks/review/css@v1"
		version:     "v1.1.0"
		description: "Review CSS stylesheets for consistency, maintainability, and correctness"
		tags: ["review", "css", "stylesheets", "front-end", "code-quality"]
	}
	"review/random-file": {
		module:      "github.com/p3bot/library/tasks/review/random-file@v1"
		version:     "v1.1.0"
		description: "Select a random file from the repository and perform a thorough review"
		tags: ["review", "random", "spot-check", "code-quality"]
	}
	"review/test-coverage": {
		module:      "github.com/p3bot/library/tasks/review/test-coverage@v1"
		version:     "v1.1.0"
		description: "Identify test coverage gaps in the codebase and optionally create tests to fill them"
		tags: ["review", "testing", "coverage", "test-gaps", "code-quality"]
	}
	"review/pre-commit": {
		module:      "github.com/p3bot/library/tasks/review/pre-commit@v2"
		version:     "v2.6.0"
		description: "Interactive pre-commit review that finds issues in git changes and walks through fixing them"
		tags: ["review", "pre-commit", "fix", "code-changes", "code-quality"]
	}
	"review/multi-agent/orchestrator": {
		module:      "github.com/p3bot/library/tasks/review/multi-agent/orchestrator@v2"
		version:     "v2.5.0"
		description: "Orchestrate parallel review agents, consolidate findings, and walk through fixing them"
		tags: ["review", "orchestration", "multi-agent", "parallel", "fix"]
	}
	"gitlab/pipeline/review": {
		module:      "github.com/p3bot/library/tasks/gitlab/pipeline/review@v1"
		version:     "v1.1.0"
		description: "Review and investigate a GitLab pipeline or job to diagnose failures and recommend fixes"
		tags: ["gitlab", "ci-cd", "pipeline", "review", "debugging", "investigation"]
	}
	"github/issue/triage": {
		module:      "github.com/p3bot/library/tasks/github/issue/triage@v1"
		version:     "v1.1.0"
		description: "Investigate the next GitHub issue, analyse code, and assess effort"
		tags: ["github", "issue", "triage", "investigation", "planning"]
	}
	"git/conflict/resolve": {
		module:      "github.com/p3bot/library/tasks/git/conflict/resolve@v1"
		version:     "v1.1.0"
		description: "Resolve git conflicts from merge, rebase, cherry-pick, revert, stash, and patch operations"
		tags: ["git", "merge", "rebase", "conflict", "resolve"]
	}
	"git/ignore/generate": {
		module:      "github.com/p3bot/library/tasks/git/ignore/generate@v1"
		version:     "v1.1.0"
		description: "Analyse the repository and generate a precise .gitignore file"
		tags: ["git", "ignore", "gitignore", "generate"]
	}
	"cwd/readme/create": {
		module:      "github.com/p3bot/library/tasks/cwd/readme/create@v1"
		version:     "v1.1.0"
		description: "Create a README.md for the current working directory"
		tags: ["readme", "cwd", "documentation", "markdown"]
	}
	"cwd/readme/update": {
		module:      "github.com/p3bot/library/tasks/cwd/readme/update@v1"
		version:     "v1.1.0"
		description: "Update an existing README.md for the current working directory"
		tags: ["readme", "cwd", "documentation", "markdown"]
	}
	"cwd/agents-md/create": {
		module:      "github.com/p3bot/library/tasks/cwd/agents-md/create@v1"
		version:     "v1.1.0"
		description: "Create a repository AGENTS.md file for AI coding agents"
		tags: ["agents-md", "cwd", "documentation", "markdown", "agents"]
	}
	"cwd/agents-md/update": {
		module:      "github.com/p3bot/library/tasks/cwd/agents-md/update@v1"
		version:     "v1.1.0"
		description: "Update a repository AGENTS.md file for AI coding agents"
		tags: ["agents-md", "cwd", "documentation", "markdown", "agents"]
	}
	"cwd/dotagents/role/create": {
		module:      "github.com/p3bot/library/tasks/cwd/dotagents/role/create@v1"
		version:     "v1.3.0"
		description: "Create a new system prompt (role) for AI agent use"
		tags: ["dotagents", "cwd", "role", "system-prompt", "ai"]
	}
	"ticket/create": {
		module:      "github.com/p3bot/library/tasks/ticket/create@v1"
		version:     "v1.4.0"
		description: "Create a ticket document by profile"
		tags: ["ticket", "create", "planning", "active", "current"]
	}
	"ticket/review": {
		module:      "github.com/p3bot/library/tasks/ticket/review@v1"
		version:     "v1.6.0"
		description: "Review a ticket document against its matched profile"
		tags: ["ticket", "review", "preparation", "analysis", "tk", "active", "current"]
	}
	"hotseat/ticket/triage": {
		module:      "github.com/p3bot/library/tasks/hotseat/ticket/triage@v1"
		version:     "v1.2.0"
		description: "Parallel triage of one ticket: pass, stub, reject, or split"
		tags: ["hotseat", "ticket", "triage"]
	}
	"hotseat/ticket/review": {
		module:      "github.com/p3bot/library/tasks/hotseat/ticket/review@v1"
		version:     "v1.11.0"
		description: "Parallel review of one ticket document, each finding discussed and fixed by agreement, then one satisfaction pass over the fixes"
		tags: ["hotseat", "ticket", "review"]
	}
	"hotseat/ticket/implement": {
		module:      "github.com/p3bot/library/tasks/hotseat/ticket/implement@v1"
		version:     "v1.2.0"
		description: "Single-seat implementation of one ticket, closed at review status"
		tags: ["hotseat", "ticket", "implement"]
	}
	"hotseat/pre-commit/review": {
		module:      "github.com/p3bot/library/tasks/hotseat/pre-commit/review@v1"
		version:     "v1.10.0"
		description: "Parallel pre-commit diff review, each finding discussed and fixed by agreement, then one satisfaction pass over the fixes"
		tags: ["hotseat", "pre-commit", "review"]
	}
	"hotseat/workflow/implement": {
		module:      "github.com/p3bot/library/tasks/hotseat/workflow/implement@v1"
		version:     "v1.4.0"
		description: "Run triage, ticket review, implementation, and pre-commit review as four hotseat chats"
		tags: ["hotseat", "workflow", "implement"]
	}
	"ticket/build": {
		module:      "github.com/p3bot/library/tasks/ticket/build@v1"
		version:     "v1.0.0"
		description: "Build a ticket by its matched profile, from a tk id or a path"
		tags: ["ticket", "build", "implementation", "tk", "active", "current"]
	}
	"ticket/continue": {
		module:      "github.com/p3bot/library/tasks/ticket/continue@v1"
		version:     "v1.0.0"
		description: "Continue a ticket by its matched profile, reopening it in tk"
		tags: ["ticket", "continue", "implementation", "tk", "reopen"]
	}
	"ticket/discuss": {
		module:      "github.com/p3bot/library/tasks/ticket/discuss@v1"
		version:     "v1.0.0"
		description: "Brief a ticket against its matched profile, then discuss it"
		tags: ["ticket", "discuss", "brief", "tk"]
	}
	"ticket/expand": {
		module:      "github.com/p3bot/library/tasks/ticket/expand@v1"
		version:     "v1.0.0"
		description: "Expand a ticket to a matching writing-guide profile"
		tags: ["ticket", "expand", "writing", "stub", "tk"]
	}
	"design/decompose": {
		module:      "github.com/p3bot/library/tasks/design/decompose@v1"
		version:     "v1.2.0"
		description: "Decompose an accepted design into a right-sized set of tickets by profile"
		tags: ["ticket", "decompose", "design", "planning", "breakdown", "seams", "active", "current"]
	}
	"design/discuss": {
		module:      "github.com/p3bot/library/tasks/design/discuss@v1"
		version:     "v1.0.0"
		description: "Brief a design document against the design writing guide, then discuss it"
		tags: ["design", "discuss", "brief", "architecture", "tk"]
	}
	"design/review": {
		module:      "github.com/p3bot/library/tasks/design/review@v1"
		version:     "v1.12.0"
		description: "Review a design document before decompose"
		tags: ["design", "review", "feature", "analysis", "architecture", "critique"]
	}
	"design/trace": {
		module:      "github.com/p3bot/library/tasks/design/trace@v1"
		version:     "v1.0.0"
		description: "Check that a design's content is present in the tickets it produced"
		tags: ["design", "trace", "tickets", "coverage", "produces"]
	}
	"confluence/doc/read": {
		module:      "github.com/p3bot/library/tasks/confluence/doc/read@v1"
		version:     "v1.1.0"
		description: "Read and summarize a Confluence document"
		tags: ["confluence", "document", "read", "summary"]
	}
	"confluence/doc/tree": {
		module:      "github.com/p3bot/library/tasks/confluence/doc/tree@v1"
		version:     "v1.1.0"
		description: "Read a Confluence document and its child pages"
		tags: ["confluence", "document", "tree", "hierarchy", "read"]
	}
	"jira/item/read": {
		module:      "github.com/p3bot/library/tasks/jira/item/read@v1"
		version:     "v1.1.0"
		description: "Read and summarise a Jira work item with its status"
		tags: ["jira", "item", "read", "summary"]
	}
	"jira/item/research": {
		module:      "github.com/p3bot/library/tasks/jira/item/research@v1"
		version:     "v1.1.0"
		description: "Deep cross-system research on a Jira work item"
		tags: ["jira", "item", "research", "investigation"]
	}
	"jira/item/review": {
		module:      "github.com/p3bot/library/tasks/jira/item/review@v1"
		version:     "v1.1.0"
		description: "Comprehensive content review of a Jira work item"
		tags: ["jira", "item", "review", "quality"]
	}
	"jira/item/backlog/review": {
		module:      "github.com/p3bot/library/tasks/jira/item/backlog/review@v1"
		version:     "v1.1.0"
		description: "Review my backlog items for status accuracy"
		tags: ["jira", "item", "backlog", "review", "triage"]
	}
	"jira/item/blocked/review": {
		module:      "github.com/p3bot/library/tasks/jira/item/blocked/review@v1"
		version:     "v1.1.0"
		description: "Review my blocked items for resolution paths"
		tags: ["jira", "item", "blocked", "review", "resolution"]
	}
	"jira/item/comment/git-commit": {
		module:      "github.com/p3bot/library/tasks/jira/item/comment/git-commit@v1"
		version:     "v1.1.0"
		description: "Summarise git commits for a period and post as a human-readable Jira item comment"
		tags: ["jira", "item", "comment", "git", "commits", "summary"]
	}
	"chore/comment/prune": {
		module:      "github.com/p3bot/library/tasks/chore/comment/prune@v2"
		version:     "v2.3.0"
		description: "Prune comment bloat from source files, compressing real WHY and harvesting markers"
		tags: ["chore", "comment", "prune", "code-quality", "cleanup"]
	}
	"tk/next/build": {
		module:      "github.com/p3bot/library/tasks/tk/next/build@v1"
		version:     "v1.4.0"
		description: "Using tk, build the next available ticket"
		tags: ["tk", "next", "build", "implementation", "ticket"]
	}
	"tk/board/reorder": {
		module:      "github.com/p3bot/library/tasks/tk/board/reorder@v1"
		version:     "v1.2.0"
		description: "Using tk, fix the sequence of the board"
		tags: ["tk", "board", "reorder", "order", "depends"]
	}
	"tk/board/groom": {
		module:      "github.com/p3bot/library/tasks/tk/board/groom@v1"
		version:     "v1.6.0"
		description: "Using tk, groom the board"
		tags: ["tk", "board", "groom", "status", "hygiene"]
	}
	"tk/scope/orchestrate": {
		module:      "github.com/p3bot/library/tasks/tk/scope/orchestrate@v1"
		version:     "v1.5.0"
		description: "Using tk, orchestrate work across scopes"
		tags: ["tk", "scope", "orchestrate", "ticket"]
	}
}

// Skill index - maps friendly names to module paths
skills: [string]: schemas.#IndexEntry

skills: {
	"finding/one-by-one": {
		module:      "github.com/p3bot/library/skills/finding/one-by-one@v1"
		version:     "v1.5.0"
		description: "Walk a list of findings one at a time and resolve each with a principled fix"
		tags: ["finding", "one-by-one", "workflow", "remediation", "review"]
	}
	"finding/satisfaction-check": {
		module:      "github.com/p3bot/library/skills/finding/satisfaction-check@v1"
		version:     "v1.2.0"
		description: "Critical fresh-eyes self-review of the work just produced, surfacing what is wrong rather than reassuring"
		tags: ["finding", "satisfaction-check", "review", "critic", "sat"]
	}
	"finding/double-check": {
		module:      "github.com/p3bot/library/skills/finding/double-check@v1"
		version:     "v1.2.0"
		description: "Re-evaluate a live recommendation against the principled long-term solution"
		tags: ["finding", "double-check", "recommendation", "principled", "dc"]
	}
	"design/web-frontend": {
		module:      "github.com/p3bot/library/skills/design/web-frontend@v1"
		version:     "v1.0.0"
		description: "Design and build polished, accessible websites and web apps, verified in a browser with webctl"
		tags: ["design", "web-frontend", "web", "frontend", "ui", "css", "accessibility", "webctl"]
	}
}
